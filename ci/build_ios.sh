#!/bin/bash
# Used by .github/workflows/ios.yml. Also works on any Mac: bash ci/build_ios.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
OUT="$PWD/output"
rm -rf "$OUT"
mkdir -p "$OUT/screenshots"
REPORT="$OUT/report.md"

fail() {
  { echo "# iOS build: FAILED"; echo; echo "$1"; } > "$REPORT"
  echo "FAILED: $1"
  exit 1
}

xcodebuild -version || fail "Xcode was not found."

# 1. Find or make the Xcode project
if [ -f project.yml ]; then
  command -v xcodegen >/dev/null || brew install xcodegen || fail "XcodeGen could not be installed."
  xcodegen generate || fail "project.yml could not be turned into an Xcode project."
fi
WORKSPACE=$(find . -maxdepth 3 -name "*.xcworkspace" -not -path "*.xcodeproj/*" | head -1)
PROJECT=$(find . -maxdepth 3 -name "*.xcodeproj" | head -1)
if [ -n "$WORKSPACE" ]; then
  CONTAINER=(-workspace "$WORKSPACE")
elif [ -n "$PROJECT" ]; then
  CONTAINER=(-project "$PROJECT")
else
  fail "No Xcode project was found. Add an .xcodeproj, or a project.yml made for XcodeGen."
fi

# 2. Choose the scheme. Set SCHEME to choose it yourself.
if [ -z "${SCHEME:-}" ]; then
  SCHEME=$(xcodebuild "${CONTAINER[@]}" -list -json 2>/dev/null | python3 ci/pick.py scheme)
fi
[ -n "$SCHEME" ] || fail "No scheme was found. In Xcode, mark the scheme as Shared, or use project.yml."
echo "Scheme: $SCHEME"

# 3. Choose an iPhone simulator
DEVICE=$(xcrun simctl list devices available -j | python3 ci/pick.py device)
[ -n "$DEVICE" ] || fail "No iPhone simulator is available on this Mac."
echo "Simulator: $DEVICE"

# 4. Build
xcodebuild "${CONTAINER[@]}" -scheme "$SCHEME" -configuration Debug \
  -destination "platform=iOS Simulator,id=$DEVICE" \
  -derivedDataPath build CODE_SIGNING_ALLOWED=NO \
  build > "$OUT/build.log" 2>&1
STATUS=$?
python3 ci/pick.py errors "$OUT/build.log" "$PWD" > "$OUT/errors.txt"
if [ "$STATUS" -ne 0 ]; then
  {
    echo "# iOS build: FAILED"
    echo
    echo "Fix these from the top. One mistake often causes several errors."
    echo
    echo '```'
    if [ -s "$OUT/errors.txt" ]; then head -40 "$OUT/errors.txt"; else tail -40 "$OUT/build.log"; fi
    echo '```'
  } > "$REPORT"
  cat "$REPORT"
  exit 1
fi

# 5. Install and run
APP=$(find build/Build/Products -maxdepth 2 -name "*.app" -path "*iphonesimulator*" | head -1)
[ -n "$APP" ] || fail "The build passed, but no iPhone app was made."
BUNDLE=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")
xcrun simctl boot "$DEVICE" 2>/dev/null
xcrun simctl bootstatus "$DEVICE" -b >/dev/null
xcrun simctl install "$DEVICE" "$APP" || fail "The app was built but could not be installed."

# 6. Screenshots. ci/screens.txt has one screen per line: name, then launch arguments.
CRASHED=""
shoot() {
  local name="$1" look="$2"
  shift 2
  xcrun simctl ui "$DEVICE" appearance "$look"
  xcrun simctl terminate "$DEVICE" "$BUNDLE" 2>/dev/null
  if ! xcrun simctl launch "$DEVICE" "$BUNDLE" "$@" >/dev/null; then
    CRASHED="$CRASHED $name-$look"
    return
  fi
  sleep 10
  xcrun simctl io "$DEVICE" screenshot "$OUT/screenshots/$name-$look.png" >/dev/null 2>&1
  # Heavy Canvas screens can still be a blank white/black frame at first
  # shot (11 of 40 in Codemagic build #3, all ~70 KB vs 500 KB+ real
  # screens). If the file is suspiciously small, wait and retake once.
  local size
  size=$(stat -f%z "$OUT/screenshots/$name-$look.png" 2>/dev/null || echo 0)
  if [ "$size" -lt 150000 ]; then
    echo "Retaking $name-$look (first shot only $size bytes)"
    sleep 10
    xcrun simctl io "$DEVICE" screenshot "$OUT/screenshots/$name-$look.png" >/dev/null 2>&1
  fi
  local running
  running=$(xcrun simctl spawn "$DEVICE" launchctl list)
  if ! grep -qF "$BUNDLE" <<< "$running"; then
    CRASHED="$CRASHED $name-$look"
  fi
}

SCREENS="ci/screens.txt"
while read -r NAME ARGS <&3 || [ -n "${NAME:-}" ]; do
  case "${NAME:-}" in ""|\#*) continue ;; esac
  # The arguments are meant to split into words here.
  # shellcheck disable=SC2086
  shoot "$NAME" light $ARGS
  # shellcheck disable=SC2086
  shoot "$NAME" dark $ARGS
done 3< "$SCREENS"

# 7. A 12 second video of the app opening, to check movement
xcrun simctl ui "$DEVICE" appearance light
xcrun simctl terminate "$DEVICE" "$BUNDLE" 2>/dev/null
xcrun simctl io "$DEVICE" recordVideo --codec h264 --force "$OUT/opening.mp4" >/dev/null 2>&1 &
RECORDER=$!
sleep 2
xcrun simctl launch "$DEVICE" "$BUNDLE" >/dev/null
sleep 12
kill -INT "$RECORDER" 2>/dev/null
wait "$RECORDER" 2>/dev/null

# 8. Report
{
  if [ -n "$CRASHED" ]; then echo "# iOS build: BUILT, BUT IT CRASHED"; else echo "# iOS build: PASSED"; fi
  echo
  echo "- Screenshots: $(find "$OUT/screenshots" -name '*.png' | wc -l | tr -d ' ')"
  echo "- Warnings: $(grep -c 'warning:' "$OUT/errors.txt" || true)"
  [ -z "$CRASHED" ] || echo "- Crashed or did not open:$CRASHED"
  echo
  echo "Download **ios-result** at the bottom of this page to see the screenshots and video."
  echo "Not checked here: touch, haptics, sound and real speed. Try those on an iPhone."
} > "$REPORT"
cat "$REPORT"
[ -z "$CRASHED" ]

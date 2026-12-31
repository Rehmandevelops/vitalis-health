"""Small helpers for build_ios.sh: choose a scheme, choose a simulator, list errors."""
import json
import re
import sys


def scheme(data):
    info = data.get("workspace") or data.get("project") or {}
    names = info.get("schemes") or []
    app = [n for n in names if not re.search(r"(tests?|widget|extension|watch|intents)", n, re.I)]
    wanted = info.get("name")
    if wanted in app:
        return wanted
    return (app or names or [""])[0]


def device(data):
    found = []
    for runtime, devices in data.get("devices", {}).items():
        m = re.search(r"iOS-(\d+)-(\d+)", runtime)
        if not m:
            continue
        for d in devices:
            if d.get("isAvailable") and d["name"].startswith("iPhone"):
                n = re.search(r"iPhone (\d+)", d["name"])
                plain_pro = d["name"].endswith(" Pro")
                found.append(((int(m[1]), int(m[2]), int(n[1]) if n else 0, plain_pro), d["udid"]))
    return max(found)[1] if found else ""


def errors(path, root):
    seen, bad, warn = set(), [], []
    with open(path, errors="replace") as f:
        for line in f:
            line = line.strip().replace(root + "/", "")
            if line in seen:
                continue
            if re.search(r"(^|\s)(fatal )?error:", line):
                seen.add(line)
                bad.append(line)
            elif "warning:" in line and ".swift" in line:
                seen.add(line)
                warn.append(line)
    return "\n".join(bad + warn)


if __name__ == "__main__":
    job = sys.argv[1]
    if job == "errors":
        print(errors(sys.argv[2], sys.argv[3]))
    else:
        try:
            data = json.load(sys.stdin)
        except ValueError:
            data = {}
        print({"scheme": scheme, "device": device}[job](data))

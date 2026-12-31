# Vitalis — Health & Fitness (native iOS)

Native SwiftUI source for mani's health & fitness app. **"Vitalis" is an
invented placeholder name**; branding, sample data, food values and
demo barcodes are placeholders/estimates, flagged in the app.

## What it is

One calm, private app combining food diary, workout player and
progress — no account, no ads, no paywall. Structure informed by the
competitor study (`../../competitor-study.md`: Imperial Health Fitness,
MyFitnessPal, Strava, Fitbod, Lose It!); no art, text or branding copied.

Tabs: **Today / Food / Workouts / Progress / More**

- Today: living body atlas (muscle nodes light from logged sessions),
  calorie/protein/water rings, 8 quick actions, and widget cards —
  streak flame + calendar mini, tappable water glasses with
  hydration-pace state, sleep, body signals, weekly activity chart,
  suggested next workout (from your history, with reason),
  achievements row, today's meals + macros. Smooth transitions
  throughout (tab crossfade/slide, staggered cards, animated
  rings/bars/glasses, press feedback, polished sheets), all honouring
  Reduce Motion.
- Food: diary by meal slot, macro bars, searchable 30-food database
  with drawn plate art (no copied photos), servings, favorites,
  custom food, barcode entry state (manual code against the local
  catalogue; camera scanning not active in this build).
- Workouts: 6-workout library with focus filter, detail, player with
  elapsed timer, per-set checklist and rest timer, session logging,
  custom workout builder.
- Progress: achievements + weekly widgets, weight line chart, 7-day
  calorie bars, streak/workout stats, BMI/BMR/TDEE/daily goal, recent
  sessions, health log
  (weight, water, steps, sleep, energy, resting HR, note + history).
- More: profile & goals (incl. custom calorie goal, water goal),
  reminders (local notifications, permission on first enable),
  settings (Auto/Day/Night theme, metric/imperial units), export
  JSON via share sheet, import by pasting JSON, delete-all with
  confirmation, privacy, health disclaimer, flagged sample data.

All data is stored on-device as JSON (Application Support, atomic
writes; corrupt files are renamed aside, never overwritten).

## Build

Needs a Mac with Xcode, or the cloud route:

```sh
brew install xcodegen
xcodegen generate
open HealthFitnessApp.xcodeproj
```

Deployment target iOS 17.0, Swift 5.9, no third-party libraries.
Unit tests: `HealthFitnessAppTests` — 45 tests (BMI/TDEE/macros/
streak/search/barcode/units/sample-flag, plus best streak, streak
calendar, week activity, water glasses, hydration pace, sleep
summary, next-workout suggestion and achievements logic).

## Cloud build (no Mac)

`codemagic.yaml` at this folder's root + `ci/build_ios.sh` +
`ci/screens.txt` build the app on a Codemagic Mac mini M2, run the
unit tests, and screenshot every screen in light and dark via the
DEBUG-only `-screen <name>` launch argument with flagged sample data
in a throwaway folder. Put this folder's contents at the root of a
**new** GitHub repo and add it in Codemagic (see comments in
`codemagic.yaml`). Do not push to the Flow repo.

## Status

Written and static-checked only — **NOT compiled** (no Mac/Xcode in
the authoring environment). First cloud build may surface small
compile fixes; see DESIGN.md for the design system.

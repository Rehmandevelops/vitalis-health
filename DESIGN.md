# Vitalis design — living body atlas at dawn

One idea for every screen: your body as a living atlas plate at dawn.
Deep ink-green ground, lime pulse, amber first light. Plain task tab
names (Today / Food / Workouts / Progress / More); the art carries the
world, labels stay literal.

## Palette

- Ink `#0A211A` / pine / moss greens — night ground and primary actions
- Lime — pulse line, progress, lit muscle nodes
- Amber / dawn cream — sunrise, protein, streaks, warnings
- Coral — fat macro, heart, destructive accents; sky — water

Auto theme follows the local clock (day 06:00–18:59 cream/dawn,
night ink-green); Day/Night pin it. Settings live in More.

## Signature elements

- **Body atlas** (Today, onboarding): drawn abstract figure (Canvas
  paths, no images) over a dawn sun; muscle nodes glow lime when that
  muscle was trained in the last 7 days, from real logged sessions.
  Gentle breathing scale, disabled with Reduce Motion. Pulse line
  amplitude grows with the day's calorie progress.
- **Pulse line**: ECG-style drawn shape reused as divider on Today,
  Food, Workouts, Progress metrics, More, Privacy/Disclaimer, and as
  the barcode scanner beam and workout-player heartbeat.
- **Food art**: drawn plates in each food's hue with a category symbol
  — original in-app art, no copied food photography.
- **Cards**: frosted rounded rectangles over the dawn gradient on
  every screen, including settings-adjacent screens, so secondary
  screens are designed, not plain lists. Form screens (custom food/
  workout, health log, profile) keep native Form behaviour for
  keyboard/VoiceOver correctness.
- **Home widgets** (Today, reused on Progress): reusable widget-style
  cards in `Views/Widgets.swift`, all computed from logged data —
  streak flame + 7-day calendar mini, tappable water glasses with
  hydration-pace state and one-tap reminder enable, sleep widget
  (latest/average vs 8-hour guide), body-signals grid (steps, energy,
  resting HR, weight), weekly activity mini chart (calorie bars +
  workout markers), suggested next workout with its reason, and an
  achievements row. Thirteen badges (first meal/workout, streaks,
  workout counts/minutes, protein/balanced/water/sleep/steps days)
  unlock only from real logs; full grid on the Achievements screen
  (Today, Progress, More). Quick actions: add meal, barcode, water,
  workout, health log, sleep, badges, food-diary tab jump. Widget
  columns collapse to one at accessibility Dynamic Type sizes.
- **Motion**: tab content crossfade/slide on every tab switch,
  staggered card entrances, spring-animated rings/macro bars/water
  glasses/weekly bars, numeric-text value transitions, animatable
  pulse-line amplitude, exercise-to-exercise slide in the player,
  rest-card transition, button press scale (`PressableButtonStyle`),
  and sheet polish (detents, drag indicator, 28pt corners) on every
  sheet. Every animation checks `accessibilityReduceMotion` and
  becomes instant/static when it is on.

## UX rules applied

- Main daily actions within a few taps: quick log on Today, Add meal
  and Barcode at the top of Food, Start on workout detail.
- Detail optional later: servings/macros default sensibly; health log
  fields all optional.
- Empty states explain the next action; sample data always flagged
  with a badge; estimates labelled; disclaimer on Today/Food/
  Workouts/Progress and in More.
- No account, no ads, no paywall; export/import/delete-all in More.
- Accessibility: VoiceOver labels on rings/atlas/widgets/badges/delete/favorite,
  Dynamic Type-friendly fonts, minimum scale on ring values,
  Reduce Motion respected, light + dark screenshots in CI.

## Honest gaps

- Canvas-drawn atlas/plates are stylised, not photographic or
  shader-level art.
- Barcode is manual-entry state against the local catalogue; camera
  scanning needs a device build + camera permission string.
- App icon asset catalog is declared but icon artwork is not included
  yet (placeholder); add a 1024px icon before any store submission.
- Not compiled yet: cloud build (Codemagic) is the compile/screenshot
  check; touch, haptics and real-device speed remain untested until
  run on an iPhone.

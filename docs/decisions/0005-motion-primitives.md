# 0005 Motion primitives: durations, press feedback, screen transitions, reduced motion

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-04 |
| Register ID | none (part of P2-T6; no new open question) |
| Phase | 2 (task P2-T6) |
| Approval | Your messages of 2026-12-04: the plan approved in direction with ten conditions (the token file is the only source of durations and curves, no repeated fixed values in Dart; only approved durations; right to left and left to right both tested; `MediaQuery.disableAnimations` honoured; press feedback as a reusable element with no new interface; no dependency, no Android or `pubspec.yaml` change; no signature animation or new Settings screens; no commit), and your answer on the one conflict below |

## Context

P2-T3 put the motion tokens in Dart, P2-T5 made them reachable through the theme (`DoxoraMotionTheme`, with the six durations collapsing to zero under reduced motion). This task builds the primitives that use them: a screen transition that follows the reading direction, press feedback, and the rule for reduced motion.

The approved motion board (`design-preview/motion.html`, `assets/motion.js`) specifies them:

- **Screen transition**, 280 ms: the old screen leaves first, 12 dp toward the start of the reading direction, fading, with the `exit` curve; then the new screen enters from the end of the reading direction, 24 dp away, fading in, with the `enter` curve. Back reverses it. Every slide mirrors in right-to-left. Reduced motion: an instant swap.
- **Press**: a scale of 0.97 in 120 ms (`standard`), a 12% state layer, a ripple, and on release a settle over 200 ms (`settle`). Reduced motion: the state layer only.
- **Theme change**: "Animated theme at 400 ms", instant under reduced motion.

Facts checked on 2026-12-04:

- Every duration, curve and distance above is in the token file: `moderate` 280, `fast` 120, `base` 200, `slow` 400 (its stated use includes "theme change"), the curves `enter`, `exit`, `standard`, `settle`, `sharedAxisIn` 24, `sharedAxisOut` 12, `pressScale` 0.97, and the pressed state layer 0.12.
- **One number is not in the token file:** the board splits the screen transition at 35% (the old screen leaves in 98 ms, the new one enters in the other 182 ms), written in the board's own script as `DUR.moderate * .35`.
- In Flutter's source, an `AnimationController` shortens its duration to 5% when "Remove animations" is on, so route transitions, implicit animations and the animated theme already become near-instant.
- The default page transition on Android in `material_ui` 1.12.0 is the predictive-back builder. The manifest does not opt in to predictive back, so the in-app gesture is off today.
- `MaterialPageRoute` takes its duration from the builder in the theme, so a transition can be changed without touching a screen.

## The conflict, and the decision

Your condition 1 makes the token file the only source of durations. The 35% split is not in it. You were asked on 2026-12-04 and chose to derive it from tokens that exist.

| Option | Verdict |
|---|---|
| **A.** The old screen leaves during `fast` (120 ms) and the new one enters in the rest of `moderate` (160 ms). No new number and no edit of an approved file; the old screen still leaves faster than the new one enters | **Chosen**; 22 ms away from the board (120/160 against 98/182) |
| B. Add `motion.timing.axisOutShare = 0.35` to the token file and regenerate | Not chosen; a change of an approved source |
| C. Both screens move over the whole 280 ms | Not chosen; they overlap for a long time and "the old screen leaves first" is lost |

## Decision

- **Motion API.** `DoxoraMotion` (through `DoxoraMotionTheme.of(context)`) also gives the distances and scales of the token file. No duration, curve or motion number is written in the new Dart; a test reads the sources and fails if one appears.
- **Screen transition.** `DoxoraPageTransitionsBuilder` is registered in `ThemeData.pageTransitionsTheme` for every platform, 280 ms each way. Its split is `fast` over `moderate`. The sign of the slide comes from the `Directionality` of the screen, so left to right enters from the right and right to left from the left. While another screen is above it, a screen keeps the canvas colour behind its fading content so the window never shows through. Going back plays the same timeline in reverse.
- **Press feedback.** `DoxoraPressFeedback`, a reusable wrapper: scale to `pressScale` in `fast` with `standard`, back in `base` with `settle`. It listens to raw pointer events, so the child's taps, long presses and drags work exactly as before; it lets go when the finger moves past the touch slop; it only transforms, so layout never changes. The state layer and the ripple stay with the child's Material ink. It is not applied to any current screen; the components of P2-T8 will use it.
- **Reduced motion.** Follows the system only, through `MediaQuery.disableAnimations`: the new primitives resolve their durations to zero and, for press and transitions, do not move at all (the state layer remains). Flutter's own animations shorten themselves. There is no setting in the app.
- **Theme change.** `MaterialApp.themeAnimationDuration` is `slow` and the curve `standard`, both tokens; Flutter shortens it under reduced motion. This replaces Flutter's default of 200 ms.
- **Dependencies:** none. Android, `pubspec.yaml`, the colours, the fonts and the other parts of `ThemeData` are not changed.

## Consequences

- Every screen that uses `MaterialPageRoute` (Home to Settings, Settings to Language and to Theme) now slides along the reading direction; no screen file was edited.
- A light and dark switch fades over 400 ms instead of 200 ms.
- Not included, on purpose: the ripple keeps Material's own timing (matching 280 ms would need a custom splash); haptics; predictive back (it needs an Android manifest change, which was not asked for); dialog, sheet and snackbar transitions, thumbnail flight and the signature animation, which belong to later tasks.
- If you later want the board's exact 98/182 split, it is one token and one line (option B).
- `tool/motion_check.dart` runs the real app with animations eight times slower, to look at the transitions on a phone; it is a developer tool, not part of the app.

## Execution results (2026-12-04)

- Added: two primitives in `lib/core/design/motion/`, three test files (42 tests) and `tool/motion_check.dart`. Changed: `doxora_motion.dart` (the distances), `theme.dart` (the transitions registered, nothing else) and `app.dart` (the two theme-change lines). No screen, controller, `pubspec.yaml`, Android file, colour, font or token was changed.
- `dart format` (check only): 0 changes. `flutter analyze`: no issues. `flutter test`: **165 of 165** (the 123 earlier tests and 42 new ones). `tools/check.ps1`: 5 passed, 0 failed, 3 skipped (the backend has no code), RESULT: OK. `flutter build apk --debug`: exit 0.
- The screen transition is tested in English, Turkish and Arabic: the position and opacity of both screens at five moments of the push and five of the way back, against the timeline computed from the tokens and against the values typed by hand from the identity (24 dp and 12 dp, from the end of the reading direction), the 280 ms in each direction, the canvas kept behind the leaving screen, and, in the real app, Home to Settings in English and Arabic.
- Reduced motion is tested for the transition (nothing slides or fades at any frame, in both directions of writing, and when the setting changes while the app runs), for press feedback (no scale at any frame, the child still works) and for the theme change.
- Eight deliberate faults, each run on a throwaway copy of the project outside the repository, were all caught: the slide ignoring right to left, the transition ignoring reduced motion, a press scale or a duration or the split written by hand, press feedback ignoring reduced motion, no canvas behind the leaving screen, and the theme change set to 200 ms by hand.
- Installed on the TECNO CM5 with `adb install -r`; the stored language and appearance of the app and the old app were kept. What was and was not seen on the phone is in the P2-T6 verification record in the Phase 2 section of [the roadmap](../DOXORA_DEVELOPMENT_ROADMAP.md#phase-2-brand-identity-and-design-system-implementation).

## Follow-up in the roadmap

- The conflict with the token file and its resolution are recorded in the P2-T6 record.
- Dependencies: none added or removed.

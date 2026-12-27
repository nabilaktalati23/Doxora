# 0016 — One motion system for the whole app

Status: accepted (2026-12-17)

## Context

Doxora already had motion tokens (durations, curves, the stagger of 30 ms with at
most 4 steps, the shake), a shared-axis page transition, press feedback and
animated primitives (dialog, sheet, snackbar, chip, switch, skeleton). The
screens themselves had little: lists and grids popped in, the loading mark was the
stock Material spinner in thirteen places, states (empty, error, a tool's phases)
replaced one another with a cut, and the document assistant carried its own copies
of the entrance, the loop and the route.

## Decision

The motion of the app is made of a few central pieces in `core/design/`, built on
the existing tokens. Screens use them; they do not write animation code of their
own.

| Piece | What it is for |
|---|---|
| `DoxoraAppear` | A thing coming in (fade, a short rise, a settle). `index` staggers a row with the `stagger` token; past `staggerMaxItems` they come in together. Decided once, at first build. |
| `DoxoraEntranceLedger` | Remembers which items of a list have come in, so a list plays its entrance once, never at a scroll; items that leave the list are forgotten and come in again when they return (an undo). |
| `DoxoraStateSwitcher` | Changes between the states of one place (loading, empty, content, a phase) with a cross-fade, a small rise and a smooth height. |
| `DoxoraReveal` | A bar or a line that is only sometimes there (selection bar, progress line) opens and closes to its height. |
| `DoxoraArrival` | An icon tile arriving: a pop (good) or one shake (a failure, the `shake` tokens). |
| `DoxoraSuccessMark` | The one success mark (pop with overshoot, one ring of Amber). |
| `DoxoraSpinner`, `DoxoraProgress` | The one loading mark and the one progress bar (a known share fills with a shine; an unknown one has a running piece). |
| `DoxoraTick` | The tick of a chosen row. |
| `DoxoraLoop`, `DoxoraAmbient` | The one way to make endless motion, and its off switch. |
| `DoxoraRoutes.rise` | The route of a place of its own (the assistant, the camera): it comes up. Everything else keeps the theme's shared-axis transition. |

One shared element: the robot flies from its card on Home into the assistant
(`assistantRobotHeroTag`).

## Rules

- Every piece reads `DoxoraMotionTheme`; with reduced motion the durations are
  zero, nothing moves and nothing is left half done (the endless pieces rest in a
  pose that still tells their state).
- Endless motion runs only through `DoxoraLoop`, on a ticker of its own `State`,
  so Flutter mutes it when its screen is covered or the app is in the background.
  The tests of whole screens switch it off (`DoxoraAmbient.enabled = false`, in
  `flutter_test_config.dart`) so that `pumpAndSettle` can finish.
- An `AnimatedSize` is never used with a duration of zero (it would finish inside
  its own layout); `DoxoraStateSwitcher` skips it when motion is reduced.
- Values come from the token file. The folders `components/` and `extensions/`
  are guarded by tests that forbid a colour, duration or curve written by hand.
- Nothing animates the logic: no controller, database, API or backend code was
  touched, and no dependency was added.

## Not done

- Splash and onboarding: there is no onboarding screen in the app and building one
  is a new feature; the splash is the native launch background, and Home's
  staggered entrance is the hand-off from it.
- Animated removal of a list item (a delete): a removed row leaves at once, and
  its Undo brings it back with the entrance. A true exit needs an animated list
  fed by the controller, which would change how the lists are built.
- Before/after compare and undo/redo buttons in the editor do not exist as
  features; their motion is not invented.

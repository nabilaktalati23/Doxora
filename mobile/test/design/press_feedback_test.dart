// Press feedback (P2-T6): the scale of the identity, from the token file, that
// never gets in the way of the child, and does nothing with reduced motion.
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _target = ValueKey('target');

int _taps = 0;
int _longPresses = 0;

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  bool reduced = false,
  bool enabled = true,
  Widget? child,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('tr'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: DoxoraTheme.light(locale),
      home: Scaffold(
        body: Center(
          child: DoxoraPressFeedback(
            enabled: enabled,
            child:
                child ??
                GestureDetector(
                  key: _target,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _taps++,
                  onLongPress: () => _longPresses++,
                  child: const SizedBox(width: 200, height: 100),
                ),
          ),
        ),
      ),
    ),
  );
}

double _scale(WidgetTester tester) => tester
    .widget<ScaleTransition>(
      find.descendant(
        of: find.byType(DoxoraPressFeedback),
        matching: find.byType(ScaleTransition),
      ),
    )
    .scale
    .value;

/// Puts a finger down and runs the first frame, in which the animation starts;
/// the clock has not moved yet.
Future<TestGesture> _press(WidgetTester tester) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.byKey(_target)),
  );
  await tester.pump();
  return gesture;
}

/// After a change of state: the first frame starts the animation, then [time]
/// passes.
Future<void> _after(WidgetTester tester, Duration time) async {
  await tester.pump();
  await tester.pump(time);
}

void main() {
  setUp(() {
    _taps = 0;
    _longPresses = 0;
  });

  group('the press', () {
    testWidgets(
      'scales to the token value, over the token time, with the token curve',
      (tester) async {
        await _pump(tester);
        expect(_scale(tester), 1);
        final gesture = await _press(tester);
        await tester.pump();

        // Halfway through `fast`: the standard curve at one half.
        await tester.pump(DoxoraDurations.fast ~/ 2);
        final halfway =
            1 -
            (1 - DoxoraMotionDistance.pressScale) *
                DoxoraEasing.standard.transform(0.5);
        expect(_scale(tester), closeTo(halfway, 1e-6));
        expect(_scale(tester), lessThan(1));

        await tester.pump(DoxoraDurations.fast ~/ 2);
        expect(_scale(tester), closeTo(DoxoraMotionDistance.pressScale, 1e-6));
        // Typed by hand from the approved identity: 0.97 in 120 ms.
        expect(_scale(tester), closeTo(0.97, 1e-6));
        expect(DoxoraDurations.fast, const Duration(milliseconds: 120));
        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'settles back on release, over the token time, with the settle curve',
      (tester) async {
        await _pump(tester);
        final gesture = await _press(tester);
        await tester.pump();
        await tester.pump(DoxoraDurations.fast);
        expect(_scale(tester), closeTo(0.97, 1e-6));

        await gesture.up();
        await tester.pump();
        await tester.pump(DoxoraDurations.base ~/ 2);
        final halfway =
            DoxoraMotionDistance.pressScale +
            (1 - DoxoraMotionDistance.pressScale) *
                DoxoraEasing.settle.transform(0.5);
        expect(_scale(tester), closeTo(halfway, 1e-6));

        await tester.pump(DoxoraDurations.base ~/ 2);
        expect(_scale(tester), closeTo(1, 1e-6));
        expect(DoxoraDurations.base, const Duration(milliseconds: 200));
      },
    );

    testWidgets('the layout does not move: only the picture scales', (
      tester,
    ) async {
      await _pump(tester);
      final before = tester.getSize(find.byKey(_target));
      final gesture = await _press(tester);
      await tester.pump(DoxoraDurations.fast);
      expect(tester.getSize(find.byKey(_target)), before);
      expect(
        tester.getCenter(find.byKey(_target)),
        tester.getCenter(find.byType(Scaffold)),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('the same in right to left', (tester) async {
      await _pump(tester, locale: const Locale('ar'));
      final gesture = await _press(tester);
      await tester.pump(DoxoraDurations.fast);
      expect(_scale(tester), closeTo(0.97, 1e-6));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_scale(tester), closeTo(1, 1e-6));
    });
  });

  group('it never gets in the way', () {
    testWidgets('a tap and a long press reach the child', (tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(_target));
      await tester.pumpAndSettle();
      expect(_taps, 1);
      await tester.longPress(find.byKey(_target));
      await tester.pumpAndSettle();
      expect(_longPresses, 1);
    });

    testWidgets(
      'a finger that moves past the touch slop lets go, as a scroll would',
      (tester) async {
        await _pump(tester);
        final gesture = await _press(tester);
        await tester.pump(DoxoraDurations.fast);
        expect(_scale(tester), closeTo(0.97, 1e-6));

        await gesture.moveBy(const Offset(8, 0)); // inside the slop
        await tester.pump(DoxoraDurations.fast);
        expect(_scale(tester), closeTo(0.97, 1e-6));

        await gesture.moveBy(const Offset(40, 0)); // past it
        await _after(tester, DoxoraDurations.base);
        expect(_scale(tester), closeTo(1, 1e-6));
        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets('a cancelled press lets go', (tester) async {
      await _pump(tester);
      final gesture = await _press(tester);
      await tester.pump(DoxoraDurations.fast);
      await gesture.cancel();
      await _after(tester, DoxoraDurations.base);
      expect(_scale(tester), closeTo(1, 1e-6));
    });

    testWidgets('only the first finger counts', (tester) async {
      await _pump(tester);
      final first = await _press(tester);
      await tester.pump(DoxoraDurations.fast);
      final second = await tester.startGesture(
        tester.getCenter(find.byKey(_target)) + const Offset(20, 0),
      );
      await second.up();
      await _after(tester, DoxoraDurations.base);
      expect(
        _scale(tester),
        closeTo(0.97, 1e-6),
        reason: 'the first finger is still down',
      );
      await first.up();
      await _after(tester, DoxoraDurations.base);
      expect(_scale(tester), closeTo(1, 1e-6));
    });

    testWidgets('a disabled one does not react, and its child still works', (
      tester,
    ) async {
      await _pump(tester, enabled: false);
      final gesture = await _press(tester);
      await tester.pump(DoxoraDurations.fast);
      expect(_scale(tester), 1);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_taps, 1);
    });

    testWidgets('changing enabled never rebuilds the child', (tester) async {
      var created = 0;
      var enabled = true;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          theme: DoxoraTheme.light(const Locale('en')),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return DoxoraPressFeedback(
                  enabled: enabled,
                  child: _Counter(onCreate: () => created++),
                );
              },
            ),
          ),
        ),
      );
      expect(created, 1);
      update(() => enabled = false);
      await tester.pump();
      update(() => enabled = true);
      await tester.pump();
      expect(created, 1, reason: 'the child kept its state');
    });

    testWidgets(
      'changing the reduced-motion setting never rebuilds the child',
      (tester) async {
        var created = 0;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures();
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: DoxoraTheme.light(const Locale('en')),
            home: Scaffold(
              body: DoxoraPressFeedback(
                child: _Counter(onCreate: () => created++),
              ),
            ),
          ),
        );
        expect(created, 1);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pump();
        expect(created, 1, reason: 'the child kept its state');
      },
    );
  });

  group('reduced motion', () {
    testWidgets('there is no scale, at any moment, and the child still works', (
      tester,
    ) async {
      await _pump(tester, reduced: true);
      final gesture = await _press(tester);
      for (var milliseconds = 0; milliseconds <= 200; milliseconds += 20) {
        expect(_scale(tester), 1, reason: '$milliseconds ms');
        await tester.pump(const Duration(milliseconds: 20));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_taps, 1);
    });

    testWidgets('the setting is followed when it changes', (tester) async {
      await _pump(tester);
      var gesture = await _press(tester);
      await tester.pump(DoxoraDurations.fast);
      expect(_scale(tester), closeTo(0.97, 1e-6));
      await gesture.up();
      await tester.pumpAndSettle();

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      gesture = await _press(tester);
      await tester.pump(DoxoraDurations.fast);
      expect(_scale(tester), 1);
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('the values', () {
    testWidgets('come from the token file through the motion theme', (
      tester,
    ) async {
      late DoxoraMotion motion;
      await tester.pumpWidget(
        MaterialApp(
          theme: DoxoraTheme.light(const Locale('en')),
          home: Builder(
            builder: (context) {
              motion = DoxoraMotionTheme.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(motion.pressScale, DoxoraMotionDistance.pressScale);
      expect(motion.sharedAxisIn, DoxoraMotionDistance.sharedAxisIn);
      expect(motion.sharedAxisOut, DoxoraMotionDistance.sharedAxisOut);
      expect(motion.liftScale, DoxoraMotionDistance.liftScale);
      expect(motion.dialogScaleFrom, DoxoraMotionDistance.dialogScaleFrom);
      expect(motion.thumbFlightScale, DoxoraMotionDistance.thumbFlightScale);
      expect(motion.lockInset, DoxoraMotionDistance.lockInset);
      expect(motion.shakeAmplitude, DoxoraMotionDistance.shakeAmplitude);
      expect(motion.shakeCycles, DoxoraMotionDistance.shakeCycles);
    });
  });
}

/// A child with state, to see whether it is rebuilt from scratch.
class _Counter extends StatefulWidget {
  const _Counter({required this.onCreate});

  final VoidCallback onCreate;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => const SizedBox(width: 200, height: 100);
}

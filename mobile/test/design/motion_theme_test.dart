// Motion in the theme (P2-AC5): the token durations, and zero for every
// animation when the system asks for animations to be disabled.
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<DoxoraMotion> _motionIn(
  WidgetTester tester, {
  required bool disableAnimations,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: disableAnimations);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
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
  return motion;
}

void main() {
  testWidgets('animations on: the six durations are the tokens', (
    tester,
  ) async {
    final motion = await _motionIn(tester, disableAnimations: false);
    expect(motion.reduced, isFalse);
    expect(motion.instant, DoxoraDurations.instant);
    expect(motion.fast, DoxoraDurations.fast);
    expect(motion.base, DoxoraDurations.base);
    expect(motion.moderate, DoxoraDurations.moderate);
    expect(motion.slow, DoxoraDurations.slow);
    expect(motion.signature, DoxoraDurations.signature);
    expect(motion.fast, const Duration(milliseconds: 120));
    expect(motion.signature, const Duration(milliseconds: 520));
  });

  testWidgets('animations disabled: every animation duration is zero', (
    tester,
  ) async {
    final motion = await _motionIn(tester, disableAnimations: true);
    expect(motion.reduced, isTrue);
    for (final duration in [
      motion.instant,
      motion.fast,
      motion.base,
      motion.moderate,
      motion.slow,
      motion.signature,
    ]) {
      expect(duration, Duration.zero);
    }
  });

  testWidgets('animations disabled: curves and waits are not changed', (
    tester,
  ) async {
    final motion = await _motionIn(tester, disableAnimations: true);
    expect(motion.standard, DoxoraEasing.standard);
    expect(motion.enter, DoxoraEasing.enter);
    expect(motion.exit, DoxoraEasing.exit);
    expect(motion.settle, DoxoraEasing.settle);
    expect(motion.lock, DoxoraEasing.lock);
    expect(motion.linear, DoxoraEasing.linear);
    // A snackbar still stays for its time; these are not animations.
    expect(motion.captureHold, DoxoraTiming.captureHold);
    expect(motion.loaderDelay, DoxoraTiming.loaderDelay);
    expect(motion.pulsePeriod, DoxoraTiming.pulsePeriod);
    expect(motion.snackbar, DoxoraTiming.snackbar);
    expect(motion.stagger, DoxoraTiming.stagger);
    expect(motion.staggerMaxItems, DoxoraTiming.staggerMaxItems);
    expect(motion.skeletonPulses, DoxoraTiming.skeletonPulses);
    expect(motion.bannerSlide, DoxoraMotionDistance.bannerSlide);
    expect(motion.bannerIconFrom, DoxoraMotionDistance.bannerIconFrom);
  });

  testWidgets('the setting is followed when it changes', (tester) async {
    var motion = await _motionIn(tester, disableAnimations: false);
    expect(motion.fast, isNot(Duration.zero));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    late DoxoraMotion after;
    await tester.pumpWidget(
      MaterialApp(
        theme: DoxoraTheme.light(const Locale('en')),
        home: Builder(
          builder: (context) {
            after = DoxoraMotionTheme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    motion = after;
    expect(motion.fast, Duration.zero);
  });
}

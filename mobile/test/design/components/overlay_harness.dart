// Helpers for the tests of what appears over a screen: the snackbar, the
// dialog, the bottom sheet. They run on a phone-sized screen and photograph
// the whole screen, because an overlay lives outside the widget that opened it.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// A 360 by 800 dp screen, as the TECNO CM5 reports.
void phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// A button that runs [show] with a context under the app, to open an overlay.
Widget launcher(void Function(BuildContext context) show) => Builder(
  builder: (context) =>
      TextButton(onPressed: () => show(context), child: const Text('open')),
);

/// Pumps [child] as the whole screen of a themed app inside a photograph
/// boundary, and returns the key of the boundary for [screenshot].
Future<GlobalKey> pumpScreen(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  bool reduced = false,
  bool screenReader = false,
}) async {
  phone(tester);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(
        disableAnimations: reduced,
        accessibleNavigation: screenReader,
      );
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: themed(child, locale: locale, mode: mode),
    ),
  );
  return key;
}

/// The pixels of the whole screen now.
Future<Shot> screenshot(WidgetTester tester, GlobalKey key) =>
    capture(tester, key);

/// Taps the launcher and lets the opening animation finish.
Future<void> open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// The contrast ratio of two colours, from 1 to 21 (the WCAG formula).
double contrast(Color a, Color b) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color c) =>
      0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  final la = luminance(a), lb = luminance(b);
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

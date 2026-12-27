// The motion primitives as a whole (P2-T6): every duration, curve and distance
// comes from the token file, nothing is written twice in Dart, and a change of
// theme takes the token time.
import 'dart:io';

import 'package:document_app/app/app.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Dart of the motion primitives, with its comments taken out.
String _code(String path) =>
    File(path)
        .readAsLinesSync()
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');

const _motionFiles = [
  'lib/core/design/motion/doxora_page_transitions.dart',
  'lib/core/design/motion/doxora_press_feedback.dart',
  'lib/core/design/extensions/doxora_motion.dart',
];

/// Files that use the primitives but must not write a duration or a curve.
const _usersOfMotion = ['lib/core/design/theme.dart', 'lib/app/app.dart'];

Future<({ThemeModeController theme, Color Function() canvas})> _launch(
  WidgetTester tester, {
  bool reduced = false,
}) async {
  SharedPreferences.setMockInitialValues({LocaleController.storageKey: 'en'});
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  final preferences = await SharedPreferences.getInstance();
  final theme = await ThemeModeController.load(preferences);
  await tester.pumpWidget(
    DoxoraApp(
      localeController: await LocaleController.load(preferences, const [
        Locale('en'),
      ]),
      themeModeController: theme,
    ),
  );
  await tester.pumpAndSettle();
  return (
    theme: theme,
    canvas: () =>
        Theme.of(tester.element(find.byType(Scaffold).last))
            .scaffoldBackgroundColor,
  );
}

void main() {
  group('nothing is written twice in Dart', () {
    test('the motion code has no duration, curve or motion number of its own', () {
      for (final path in _motionFiles) {
        final code = _code(path);
        expect(
          code,
          isNot(contains('Duration(')),
          reason: '$path writes a duration',
        );
        expect(code, isNot(contains('Cubic(')), reason: '$path writes a curve');
        expect(
          code,
          isNot(contains('Curves.')),
          reason: '$path uses a stock curve',
        );
        expect(
          code,
          isNot(contains('milliseconds')),
          reason: '$path counts milliseconds',
        );
        // A number with a decimal point, or with two digits or more, would be a
        // distance, a scale or a time that belongs in the token file.
        final numbers = RegExp(r'\b\d+\.\d+\b|\b\d{2,}\b')
            .allMatches(code)
            .map((m) => m.group(0))
            .toList();
        expect(numbers, isEmpty, reason: '$path has the numbers $numbers');
      }
    });

    test('the theme and the app write no duration or curve either', () {
      for (final path in _usersOfMotion) {
        final code = _code(path);
        expect(code, isNot(contains('Duration(')), reason: path);
        expect(code, isNot(contains('Cubic(')), reason: path);
        expect(code, isNot(contains('Curves.')), reason: path);
        expect(code, isNot(contains('milliseconds')), reason: path);
      }
    });

    test('the only place with the numbers is the generated token file', () {
      final tokens = File('lib/core/design/tokens.g.dart').readAsStringSync();
      expect(tokens, contains('Duration(milliseconds: 280)'));
      expect(tokens, contains('static const double sharedAxisIn = 24.0;'));
      expect(tokens, contains('static const double pressScale = 0.97;'));
    });
  });

  group('a change of theme', () {
    testWidgets('takes the token time, slow, with the standard curve', (
      tester,
    ) async {
      final app = await _launch(tester);
      final app2 = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app2.themeAnimationDuration, DoxoraDurations.slow);
      expect(app2.themeAnimationCurve, DoxoraEasing.standard);
      // Typed by hand: the file says `slow` is for the theme change, 400 ms.
      expect(DoxoraDurations.slow, const Duration(milliseconds: 400));

      final light = app.canvas();
      await app.theme.setMode(ThemeMode.dark);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final partway = app.canvas();
      expect(partway, isNot(light), reason: 'it has started');

      // Flutter's default time for this is 200 ms; at 250 ms ours is still going.
      await tester.pump(const Duration(milliseconds: 150));
      final dark = DoxoraTokenColors.darkCanvas;
      expect(app.canvas(), isNot(dark), reason: 'still fading at 250 ms');
      await tester.pump(const Duration(milliseconds: 200));
      expect(app.canvas(), dark, reason: 'finished by 450 ms');
    });

    testWidgets('with animations removed it is a blink (Flutter shortens it)', (
      tester,
    ) async {
      final app = await _launch(tester, reduced: true);
      await app.theme.setMode(ThemeMode.dark);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(app.canvas(), DoxoraTokenColors.darkCanvas);
    });
  });
}

/// The two canvas colours, read from the generated tokens.
abstract final class DoxoraTokenColors {
  static Color get darkCanvas => DoxoraColors.dark.bgCanvas;
}

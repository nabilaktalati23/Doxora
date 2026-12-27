// The assistant's robot: the same character in every mood, in both themes and
// both directions, resting with reduced motion, and pressable.
import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  RobotMood mood, {
  Locale locale = const Locale('en'),
  bool dark = false,
  bool reduceMotion = false,
  VoidCallback? onTap,
  double size = 220,
}) => tester.pumpWidget(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: dark ? DoxoraTheme.dark(locale) : DoxoraTheme.light(locale),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: Scaffold(
      body: Center(
        child: AssistantRobot(
          mood: mood,
          size: size,
          onTap: onTap,
          semanticLabel: 'Assistant robot',
          semanticHint: 'Opens the chat',
        ),
      ),
    ),
  ),
);

void main() {
  setUp(() => DoxoraAmbient.enabled = true);
  tearDown(() => DoxoraAmbient.enabled = false);

  for (final dark in [false, true]) {
    for (final locale in const [Locale('en'), Locale('ar'), Locale('tr')]) {
      testWidgets(
        'draws every mood in ${dark ? 'dark' : 'light'} ${locale.languageCode}',
        (tester) async {
          for (final mood in RobotMood.values) {
            await _pump(tester, mood, dark: dark, locale: locale);
            // A second of its motion, and the change of mood from the last one.
            await tester.pump(const Duration(milliseconds: 500));
            await tester.pump(const Duration(milliseconds: 500));
            expect(find.byType(AssistantRobot), findsOneWidget);
            expect(tester.takeException(), isNull, reason: mood.name);
          }
        },
      );
    }
  }

  testWidgets('a change of mood is gentle, not a cut', (tester) async {
    await _pump(tester, RobotMood.idle);
    await tester.pump(const Duration(milliseconds: 100));
    await _pump(tester, RobotMood.error);
    await tester.pump(const Duration(milliseconds: 100));
    // Part way through the change nothing is broken.
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with reduced motion nothing keeps animating', (tester) async {
    await _pump(tester, RobotMood.thinking, reduceMotion: true);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('with motion it keeps breathing', (tester) async {
    await _pump(tester, RobotMood.idle);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets(
    'a press calls onTap, and the robot is a button for a screen reader',
    (tester) async {
      var pressed = 0;
      await _pump(tester, RobotMood.idle, onTap: () => pressed++);
      await tester.tap(find.byType(AssistantRobot));
      await tester.pump(const Duration(milliseconds: 300));
      expect(pressed, 1);
      final semantics = tester.getSemantics(find.byType(AssistantRobot));
      expect(semantics.label, 'Assistant robot');
      expect(semantics.hint, 'Opens the chat');
      expect(
        semantics.flagsCollection.isButton,
        isTrue,
        reason: 'a pressable robot is a button',
      );
    },
  );

  testWidgets('without onTap it is only a picture', (tester) async {
    await _pump(tester, RobotMood.thinking);
    final semantics = tester.getSemantics(find.byType(AssistantRobot));
    expect(semantics.flagsCollection.isButton, isFalse);
  });

  testWidgets('it keeps its size from a small to a large stage', (
    tester,
  ) async {
    for (final size in [64.0, 132.0, 260.0]) {
      await _pump(tester, RobotMood.idle, size: size);
      expect(tester.getSize(find.byType(AssistantRobot)).width, size);
    }
  });
}

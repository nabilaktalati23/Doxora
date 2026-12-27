import 'package:document_app/app/app.dart';
import 'package:document_app/core/brand/brand.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:document_app/features/settings/language_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _enHome = 'Your documents stay on this phone';
const _trHome = 'Belgeleriniz bu telefonda kalır';
const _arHome = 'مستنداتك تبقى على هذا الهاتف';

Future<void> _pumpApp(
  WidgetTester tester, {
  List<Locale> deviceLocales = const [Locale('en')],
}) async {
  final preferences = await SharedPreferences.getInstance();
  final controller = await LocaleController.load(preferences, deviceLocales);
  final themeModeController = await ThemeModeController.load(preferences);
  await tester.pumpWidget(
    DoxoraApp(
      localeController: controller,
      themeModeController: themeModeController,
    ),
  );
}

/// Home, then Settings, then the language screen.
Future<void> _openLanguageScreen(WidgetTester tester) async {
  await tester.tap(find.byType(DoxoraIconButton));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.language));
  await tester.pumpAndSettle();
}

Future<void> _chooseLanguage(WidgetTester tester, String nativeName) async {
  await tester.tap(find.text(nativeName));
  await tester.pump();
}

/// Taps the app bar's back button (material_ui's BackButton, which
/// WidgetTester.pageBack does not know about).
Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

TextDirection _directionOf(WidgetTester tester, Finder finder) =>
    Directionality.of(tester.element(finder));

String _backTooltip(WidgetTester tester) =>
    MaterialLocalizations.of(tester.element(find.byType(Scaffold).last))
        .backButtonTooltip;

/// Horizontal position of the selected row's check mark relative to the row's
/// title: positive when it sits to the right of the title, negative to the left.
double _checkOffset(WidgetTester tester, String languageName) {
  // The tick of that row (the one of the row that was chosen before may still
  // be fading out).
  final check = tester
      .getCenter(
        find.descendant(
          of: find.ancestor(
            of: find.text(languageName),
            matching: find.byType(ListTile),
          ),
          matching: find.byType(DoxoraIcon),
        ),
      )
      .dx;
  final title = tester.getCenter(find.text(languageName)).dx;
  return check - title;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('opens directly on the home screen with no language chooser', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text(_enHome), findsOneWidget);
    expect(find.text(kBrandName), findsOneWidget);
    expect(find.byType(DoxoraIconButton), findsOneWidget);
    expect(find.byType(LanguageScreen), findsNothing);
    for (final name in ['English', 'Türkçe', 'العربية']) {
      expect(find.text(name), findsNothing);
    }
    expect(_directionOf(tester, find.text(_enHome)), TextDirection.ltr);
  });

  testWidgets('the language option lives inside Settings', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.byType(DoxoraIconButton));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget, reason: 'current language');

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsOneWidget);
    for (final name in ['English', 'Türkçe', 'العربية']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('choosing Türkçe switches the screen in one pump', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openLanguageScreen(tester);
    expect(find.text('Language'), findsOneWidget);

    await _chooseLanguage(tester, 'Türkçe');

    expect(find.text('Dil'), findsOneWidget);
    expect(find.text('Language'), findsNothing);
    expect(_directionOf(tester, find.text('Dil')), TextDirection.ltr);
  });

  testWidgets('choosing العربية switches in one pump and flips the layout', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openLanguageScreen(tester);
    expect(
      _checkOffset(tester, 'English'),
      greaterThan(0),
      reason: 'trailing check, left to right',
    );

    await _chooseLanguage(tester, 'العربية');

    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('Language'), findsNothing);
    expect(_directionOf(tester, find.text('اللغة')), TextDirection.rtl);
    expect(
      _checkOffset(tester, 'العربية'),
      lessThan(0),
      reason: 'trailing check moves to the left in right-to-left',
    );
  });

  testWidgets('built-in Material text follows the chosen language', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openLanguageScreen(tester);
    final english = _backTooltip(tester);
    expect(english, isNotEmpty);

    await _chooseLanguage(tester, 'Türkçe');
    final turkish = _backTooltip(tester);

    await _chooseLanguage(tester, 'العربية');
    final arabic = _backTooltip(tester);

    expect(turkish, isNot(english));
    expect(arabic, isNot(english));
    expect(arabic, isNot(turkish));
  });

  testWidgets(
    'home follows the chosen language, brand name stays left to right',
    (tester) async {
      await _pumpApp(tester);
      await _openLanguageScreen(tester);

      for (final choice in [
        ('Türkçe', _trHome, TextDirection.ltr),
        ('العربية', _arHome, TextDirection.rtl),
        ('English', _enHome, TextDirection.ltr),
      ]) {
        await _chooseLanguage(tester, choice.$1);
        await _back(tester);
        await _back(tester);
        await tester.pumpAndSettle();

        expect(find.text(choice.$2), findsOneWidget);
        expect(_directionOf(tester, find.text(choice.$2)), choice.$3);
        expect(find.text(kBrandName), findsOneWidget);
        expect(_directionOf(tester, find.text(kBrandName)), TextDirection.ltr);

        await _openLanguageScreen(tester);
      }
    },
  );

  testWidgets('Settings shows the current language in its own script', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openLanguageScreen(tester);
    await _chooseLanguage(tester, 'Türkçe');

    await _back(tester);
    await tester.pumpAndSettle();

    expect(find.text('Ayarlar'), findsOneWidget);
    expect(find.text('Dil'), findsOneWidget);
    expect(find.text('Türkçe'), findsOneWidget);
  });

  testWidgets('the chosen language survives a restart', (tester) async {
    await _pumpApp(tester);
    await _openLanguageScreen(tester);
    await _chooseLanguage(tester, 'العربية');

    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(LocaleController.storageKey);
    expect(stored, 'ar');

    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({
      LocaleController.storageKey: ?stored,
    });
    await _pumpApp(tester);

    expect(find.text(_arHome), findsOneWidget, reason: 'opens on Home');
    expect(find.byType(LanguageScreen), findsNothing);
    expect(_directionOf(tester, find.text(_arHome)), TextDirection.rtl);
  });

  testWidgets('first launch follows a supported device language', (
    tester,
  ) async {
    await _pumpApp(tester, deviceLocales: const [Locale('tr')]);

    expect(find.text(_trHome), findsOneWidget);
  });

  testWidgets(
    'first launch falls back to English for an unsupported language',
    (tester) async {
      await _pumpApp(tester, deviceLocales: const [Locale('fr')]);

      expect(find.text(_enHome), findsOneWidget);
    },
  );
}

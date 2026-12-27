// The themes in the running app (P2-T5): light, dark and the system, in English,
// Turkish and Arabic, on the real screens; the choice is made in Settings and
// survives a restart; language and appearance never disturb each other.
import 'package:document_app/app/app.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_tick.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design/token_json.dart';

class _App {
  _App(this.locale, this.theme);
  final LocaleController locale;
  final ThemeModeController theme;
}

/// Starts the app from what is stored, as a launch does.
Future<_App> _launch(
  WidgetTester tester, {
  Map<String, Object>? stored,
  List<Locale> deviceLocales = const [Locale('en')],
}) async {
  if (stored != null) SharedPreferences.setMockInitialValues(stored);
  final preferences = await SharedPreferences.getInstance();
  final locale = await LocaleController.load(preferences, deviceLocales);
  final theme = await ThemeModeController.load(preferences);
  await tester.pumpWidget(
    DoxoraApp(localeController: locale, themeModeController: theme),
  );
  await tester.pumpAndSettle();
  return _App(locale, theme);
}

BuildContext _screen(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).last);

ThemeData _theme(WidgetTester tester) => Theme.of(_screen(tester));

/// The style the text is drawn with, after Material has applied its own.
TextStyle _drawn(WidgetTester tester, String text) {
  final rich = tester.widget<RichText>(
    find.descendant(of: find.text(text), matching: find.byType(RichText)),
  );
  return (rich.text as TextSpan).style!;
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byType(DoxoraIconButton));
  await tester.pumpAndSettle();
}

Future<void> _openThemeScreen(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.brightness_6));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

void main() {
  late Map<String, dynamic> json;
  setUpAll(() => json = loadTokensJson());
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the real screens in each language and appearance', () {
    for (final language in ['en', 'tr', 'ar']) {
      for (final mode in ['light', 'dark']) {
        testWidgets('$language, $mode', (tester) async {
          await _launch(
            tester,
            stored: {
              LocaleController.storageKey: language,
              ThemeModeController.storageKey: mode,
            },
          );
          final theme = _theme(tester);
          final arabic = language == 'ar';

          expect(
            theme.brightness,
            mode == 'light' ? Brightness.light : Brightness.dark,
          );
          expect(
            theme.colorScheme.primary.toARGB32(),
            tokenArgb(json, 'brand.primary', mode),
          );
          expect(
            theme.scaffoldBackgroundColor.toARGB32(),
            tokenArgb(json, 'bg.canvas', mode),
          );
          expect(
            DoxoraColorsTheme.of(_screen(tester)).accentMarker.toARGB32(),
            tokenArgb(json, 'accent.marker', mode),
          );
          expect(
            Directionality.of(_screen(tester)),
            arabic ? TextDirection.rtl : TextDirection.ltr,
          );

          // The text of the Home screen: Readex Pro, the Arabic scale in Arabic.
          final body = theme.textTheme.bodyMedium!;
          expect(body.fontFamily, 'Readex Pro');
          expect(body.fontSize, arabic ? 16 : 15);
          expect(
            body.height! * body.fontSize!,
            closeTo(arabic ? 22 * 1.15 : 22, 1e-9),
          );
          final title = _drawn(tester, 'Doxora');
          expect(title.fontFamily, 'Readex Pro');
          expect(title.fontSize, arabic ? 21 : 20);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('system, light and dark', () {
    testWidgets('with no choice the app follows the phone, live', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final app = await _launch(tester);
      expect(app.theme.mode, ThemeMode.system);
      expect(_theme(tester).brightness, Brightness.dark);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(_theme(tester).brightness, Brightness.light);
    });

    testWidgets('a chosen appearance ignores the phone', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _launch(tester, stored: {ThemeModeController.storageKey: 'light'});
      expect(_theme(tester).brightness, Brightness.light);
    });
  });

  group('language and appearance are independent', () {
    testWidgets(
      'a new language changes the text scale and keeps the appearance',
      (tester) async {
        final app = await _launch(
          tester,
          stored: {ThemeModeController.storageKey: 'dark'},
        );
        expect(_theme(tester).textTheme.bodyMedium!.fontSize, 15);

        await app.locale.setLocale(const Locale('ar'));
        await tester.pumpAndSettle();
        expect(_theme(tester).textTheme.bodyMedium!.fontSize, 16);
        expect(_theme(tester).brightness, Brightness.dark);
        expect(app.theme.mode, ThemeMode.dark);

        await app.locale.setLocale(const Locale('tr'));
        await tester.pumpAndSettle();
        expect(_theme(tester).textTheme.bodyMedium!.fontSize, 15);
        expect(_theme(tester).brightness, Brightness.dark);
      },
    );

    testWidgets('a new appearance keeps the language', (tester) async {
      final app = await _launch(
        tester,
        stored: {LocaleController.storageKey: 'ar'},
      );
      await app.theme.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(app.locale.locale, const Locale('ar'));
      expect(_theme(tester).brightness, Brightness.dark);
      expect(Directionality.of(_screen(tester)), TextDirection.rtl);
      expect(_theme(tester).textTheme.bodyMedium!.fontSize, 16);
    });
  });

  group('choosing in Settings', () {
    final labels = {
      'en': ('Theme', 'System default', 'Light', 'Dark'),
      'tr': ('Tema', 'Sistem varsayılanı', 'Açık', 'Koyu'),
      'ar': ('المظهر', 'حسب النظام', 'فاتح', 'داكن'),
    };

    for (final language in labels.keys) {
      testWidgets(
        '$language: the row, the three options, and a remembered choice',
        (tester) async {
          final (title, system, light, dark) = labels[language]!;
          await _launch(
            tester,
            stored: {LocaleController.storageKey: language},
          );
          await _openSettings(tester);

          // The row shows the current choice.
          expect(find.text(title), findsOneWidget);
          expect(find.text(system), findsOneWidget);

          await _openThemeScreen(tester);
          expect(find.text(system), findsOneWidget);
          expect(find.text(light), findsOneWidget);
          expect(find.text(dark), findsOneWidget);
          // The current choice carries the check mark.
          expect(find.byType(DoxoraTick), findsNWidgets(3));
          expect(
            find.byWidgetPredicate((w) => w is DoxoraIcon),
            findsOneWidget,
          );

          await tester.tap(find.text(dark));
          await tester.pumpAndSettle();
          expect(_theme(tester).brightness, Brightness.dark);
          expect(
            (await SharedPreferences.getInstance()).getString(
              ThemeModeController.storageKey,
            ),
            'dark',
          );

          await _back(tester);
          expect(
            find.text(dark),
            findsOneWidget,
          ); // the Settings row says Dark now
          expect(find.text(system), findsNothing);

          // A restart: everything is built again from what is stored.
          await tester.pumpWidget(const SizedBox());
          final app = await _launch(tester);
          expect(app.theme.mode, ThemeMode.dark);
          expect(app.locale.locale, Locale(language));
          expect(_theme(tester).brightness, Brightness.dark);
        },
      );
    }

    testWidgets('choosing Light after Dark, then System', (tester) async {
      await _launch(tester, stored: {ThemeModeController.storageKey: 'dark'});
      await _openSettings(tester);
      await _openThemeScreen(tester);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(_theme(tester).brightness, Brightness.light);
      await tester.tap(find.text('System default'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getString(
          ThemeModeController.storageKey,
        ),
        'system',
      );
    });
  });

  group('Material components use Readex Pro', () {
    for (final language in ['en', 'ar']) {
      testWidgets(
        '$language: app bar, list, buttons, field, chip and plain text',
        (tester) async {
          final arabic = language == 'ar';
          await _launch(
            tester,
            stored: {LocaleController.storageKey: language},
          );
          final theme = _theme(tester);
          final colors = DoxoraColorsTheme.of(_screen(tester));
          final step = arabic ? 1.0 : 0.0;

          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(language),
              theme: theme,
              home: Scaffold(
                appBar: AppBar(title: const Text('BarTitle')),
                body: Column(
                  children: [
                    const ListTile(
                      title: Text('RowTitle'),
                      subtitle: Text('RowSubtitle'),
                    ),
                    ElevatedButton(
                      onPressed: () {},
                      child: const Text('Elevated'),
                    ),
                    FilledButton(onPressed: () {}, child: const Text('Filled')),
                    OutlinedButton(
                      onPressed: () {},
                      child: const Text('Outlined'),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Plain button'),
                    ),
                    const Chip(label: Text('ChipLabel')),
                    TextField(controller: TextEditingController(text: 'Typed')),
                    const Text('PlainText'),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          for (final text in [
            'BarTitle',
            'RowTitle',
            'RowSubtitle',
            'Elevated',
            'Filled',
            'Outlined',
            'Plain button',
            'ChipLabel',
            'PlainText',
          ]) {
            expect(_drawn(tester, text).fontFamily, 'Readex Pro', reason: text);
          }
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .style
                .fontFamily,
            'Readex Pro',
          );

          expect(_drawn(tester, 'BarTitle').fontSize, 20 + step); // title
          expect(_drawn(tester, 'RowTitle').fontSize, 15 + step); // body
          expect(
            _drawn(tester, 'RowSubtitle').fontSize,
            13.5 + step,
          ); // bodySmall
          expect(
            _drawn(tester, 'RowTitle').color!.toARGB32(),
            colors.textPrimary.toARGB32(),
          );
          expect(
            _drawn(tester, 'RowSubtitle').color!.toARGB32(),
            colors.textSecondary.toARGB32(),
          );
          expect(_drawn(tester, 'Elevated').fontSize, 15 + step); // labelLarge
          expect(
            _drawn(tester, 'PlainText').fontSize,
            15 + step,
          ); // the default text is body
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .style
                .fontSize,
            15 + step,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}

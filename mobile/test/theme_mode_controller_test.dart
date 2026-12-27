import 'dart:io';

import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:document_app/core/theme/theme_mode_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _preferences([
  Map<String, Object> stored = const {},
]) {
  SharedPreferences.setMockInitialValues(stored);
  return SharedPreferences.getInstance();
}

/// The `import` lines of a source file.
List<String> _imports(String path) =>
    File(path)
        .readAsLinesSync()
        .where((line) => line.trimLeft().startsWith('import '))
        .toList();

void main() {
  group('ThemeModeController', () {
    test('follows the system until the user chooses', () async {
      final controller = await ThemeModeController.load(await _preferences());
      expect(controller.mode, ThemeMode.system);
      expect(ThemeModeController.defaultMode, ThemeMode.system);
    });

    test('restores each stored choice', () async {
      for (final entry in {
        'system': ThemeMode.system,
        'light': ThemeMode.light,
        'dark': ThemeMode.dark,
      }.entries) {
        final controller = await ThemeModeController.load(
          await _preferences({ThemeModeController.storageKey: entry.key}),
        );
        expect(controller.mode, entry.value, reason: entry.key);
      }
    });

    test(
      'a stored value it does not understand means the system, and stays',
      () async {
        final preferences = await _preferences({
          ThemeModeController.storageKey: 'sepia',
        });
        final controller = await ThemeModeController.load(preferences);
        expect(controller.mode, ThemeMode.system);
        expect(preferences.getString(ThemeModeController.storageKey), 'sepia');
      },
    );

    test('a choice applies at once, notifies once and is stored', () async {
      final preferences = await _preferences();
      final controller = await ThemeModeController.load(preferences);
      var notified = 0;
      controller.addListener(() => notified++);

      await controller.setMode(ThemeMode.dark);
      expect(controller.mode, ThemeMode.dark);
      expect(notified, 1);
      expect(preferences.getString(ThemeModeController.storageKey), 'dark');

      await controller.setMode(ThemeMode.light);
      expect(preferences.getString(ThemeModeController.storageKey), 'light');
      await controller.setMode(ThemeMode.system);
      expect(preferences.getString(ThemeModeController.storageKey), 'system');
      expect(notified, 3);
    });

    test('choosing the current mode does nothing', () async {
      final preferences = await _preferences();
      final controller = await ThemeModeController.load(preferences);
      var notified = 0;
      controller.addListener(() => notified++);
      await controller.setMode(ThemeMode.system);
      expect(notified, 0);
      expect(preferences.containsKey(ThemeModeController.storageKey), isFalse);
    });

    test('the choice survives a restart: a new controller reads it', () async {
      final preferences = await _preferences();
      final first = await ThemeModeController.load(preferences);
      await first.setMode(ThemeMode.dark);

      // A restart builds everything again from what is stored.
      final second = await ThemeModeController.load(
        await SharedPreferences.getInstance(),
      );
      expect(second.mode, ThemeMode.dark);
      await second.setMode(ThemeMode.light);
      final third = await ThemeModeController.load(
        await SharedPreferences.getInstance(),
      );
      expect(third.mode, ThemeMode.light);
    });
  });

  group('independent of the language', () {
    test('each keeps its own choice under its own key', () {
      expect(
        ThemeModeController.storageKey,
        isNot(LocaleController.storageKey),
      );
    });

    test('choosing one never changes, notifies or stores the other', () async {
      final preferences = await _preferences({
        LocaleController.storageKey: 'ar',
        ThemeModeController.storageKey: 'light',
      });
      final locale = await LocaleController.load(preferences, const [
        Locale('en'),
      ]);
      final theme = await ThemeModeController.load(preferences);
      expect(locale.locale, const Locale('ar'));
      expect(theme.mode, ThemeMode.light);

      var localeNotified = 0;
      var themeNotified = 0;
      locale.addListener(() => localeNotified++);
      theme.addListener(() => themeNotified++);

      await theme.setMode(ThemeMode.dark);
      expect(locale.locale, const Locale('ar'));
      expect(localeNotified, 0);
      expect(preferences.getString(LocaleController.storageKey), 'ar');

      await locale.setLocale(const Locale('tr'));
      expect(theme.mode, ThemeMode.dark);
      expect(themeNotified, 1);
      expect(preferences.getString(ThemeModeController.storageKey), 'dark');
    });

    test(
      'a language stored first launch does not set the appearance',
      () async {
        final preferences = await _preferences();
        await LocaleController.load(preferences, const [Locale('tr')]);
        expect(
          preferences.containsKey(ThemeModeController.storageKey),
          isFalse,
        );
        final theme = await ThemeModeController.load(preferences);
        expect(theme.mode, ThemeMode.system);
      },
    );

    test('neither controller imports the other', () {
      final themeImports = _imports('lib/core/theme/theme_mode_controller.dart')
          .join('\n');
      final scopeImports = _imports('lib/core/theme/theme_mode_scope.dart')
          .join('\n');
      final localeImports = _imports('lib/core/locale/locale_controller.dart')
          .join('\n');
      expect(themeImports, isNot(contains('locale')));
      expect(scopeImports, isNot(contains('locale')));
      expect(localeImports, isNot(contains('theme')));
    });
  });

  group('ThemeModeScope', () {
    testWidgets('rebuilds what reads it when the choice changes', (
      tester,
    ) async {
      final controller = await ThemeModeController.load(await _preferences());
      var builds = 0;
      ThemeMode? seen;
      await tester.pumpWidget(
        ThemeModeScope(
          controller: controller,
          child: Builder(
            builder: (context) {
              builds++;
              seen = ThemeModeScope.of(context).mode;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(seen, ThemeMode.system);
      final before = builds;
      await controller.setMode(ThemeMode.dark);
      await tester.pump();
      expect(seen, ThemeMode.dark);
      expect(builds, greaterThan(before));
    });
  });
}

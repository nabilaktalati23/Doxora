import 'dart:ui' show Locale;

import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<LocaleController> _load(List<Locale> deviceLocales) async {
  final preferences = await SharedPreferences.getInstance();
  return LocaleController.load(preferences, deviceLocales);
}

/// Simulates closing and reopening the app: the in-memory instance is dropped
/// and only the stored value remains.
Future<void> _restart() async {
  final preferences = await SharedPreferences.getInstance();
  final stored = preferences.getString(LocaleController.storageKey);
  SharedPreferences.resetStatic();
  SharedPreferences.setMockInitialValues({
    LocaleController.storageKey: ?stored,
  });
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('first launch', () {
    test('uses the device language when it is supported', () async {
      expect((await _load([const Locale('tr')])).locale, const Locale('tr'));
      SharedPreferences.setMockInitialValues({});
      expect((await _load([const Locale('ar')])).locale, const Locale('ar'));
      SharedPreferences.setMockInitialValues({});
      expect((await _load([const Locale('en')])).locale, const Locale('en'));
    });

    test('uses the language code of a regional device locale', () async {
      final controller = await _load([const Locale('ar', 'SA')]);
      expect(controller.locale, const Locale('ar'));
    });

    test('falls back to English for an unsupported device language', () async {
      final controller = await _load([const Locale('fr'), const Locale('tr')]);
      expect(controller.locale, const Locale('en'));
    });

    test('falls back to English when the device reports no locale', () async {
      expect((await _load([])).locale, const Locale('en'));
    });

    test('stores the resolved language', () async {
      await _load([const Locale('tr')]);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString(LocaleController.storageKey), 'tr');
    });
  });

  group('after the first launch', () {
    test('the stored choice wins over the device language', () async {
      SharedPreferences.setMockInitialValues({
        LocaleController.storageKey: 'ar',
      });
      final controller = await _load([const Locale('tr')]);
      expect(controller.locale, const Locale('ar'));
    });

    test('changing the device language never overrides the choice', () async {
      await _load([const Locale('tr')]);
      await _restart();
      final controller = await _load([const Locale('ar')]);
      expect(controller.locale, const Locale('tr'));
    });

    test(
      'an unsupported stored value is replaced by the first-launch rule',
      () async {
        SharedPreferences.setMockInitialValues({
          LocaleController.storageKey: 'fr',
        });
        final controller = await _load([const Locale('tr')]);
        expect(controller.locale, const Locale('tr'));
        final preferences = await SharedPreferences.getInstance();
        expect(preferences.getString(LocaleController.storageKey), 'tr');
      },
    );
  });

  group('setLocale', () {
    test('switches at once and notifies listeners once', () async {
      final controller = await _load([const Locale('en')]);
      var notifications = 0;
      controller.addListener(() => notifications++);
      final pending = controller.setLocale(const Locale('ar'));
      expect(controller.locale, const Locale('ar'));
      expect(notifications, 1);
      await pending;
    });

    test('persists across a new controller instance', () async {
      final first = await _load([const Locale('en')]);
      await first.setLocale(const Locale('ar'));
      await _restart();
      final second = await _load([const Locale('en')]);
      expect(second.locale, const Locale('ar'));
    });

    test('ignores an unsupported locale', () async {
      final controller = await _load([const Locale('en')]);
      var notifications = 0;
      controller.addListener(() => notifications++);
      await controller.setLocale(const Locale('fr'));
      expect(controller.locale, const Locale('en'));
      expect(notifications, 0);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString(LocaleController.storageKey), 'en');
    });

    test('does not notify when the locale is unchanged', () async {
      final controller = await _load([const Locale('tr')]);
      var notifications = 0;
      controller.addListener(() => notifications++);
      await controller.setLocale(const Locale('tr'));
      expect(notifications, 0);
    });
  });

  test('the language list matches the generated supported locales', () {
    final listed = kAppLanguages.map((language) => language.locale).toList();
    expect(listed, [
      const Locale('en'),
      const Locale('tr'),
      const Locale('ar'),
    ]);
    expect(listed.toSet(), AppLocalizations.supportedLocales.toSet());
  });

  test('native language names are written in their own script', () {
    expect(kAppLanguages.map((language) => language.nativeName).toList(), [
      'English',
      'Türkçe',
      'العربية',
    ]);
  });
}

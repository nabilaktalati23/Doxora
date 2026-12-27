import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A language the interface can be shown in, named in its own script.
class AppLanguage {
  const AppLanguage(this.locale, this.nativeName);

  final Locale locale;
  final String nativeName;
}

/// The supported languages in the order they are listed on screen.
/// Native names are never translated.
const List<AppLanguage> kAppLanguages = [
  AppLanguage(Locale('en'), 'English'),
  AppLanguage(Locale('tr'), 'Türkçe'),
  AppLanguage(Locale('ar'), 'العربية'),
];

/// Holds the interface language, stores it and notifies listeners on change.
class LocaleController extends ChangeNotifier {
  LocaleController._(this._preferences, this._locale);

  static const String storageKey = 'app_locale';
  static const Locale fallbackLocale = Locale('en');

  final SharedPreferences _preferences;
  Locale _locale;

  Locale get locale => _locale;

  /// Reads the stored language.
  ///
  /// When nothing valid is stored (the first launch) the device language is
  /// used if it is supported, otherwise English, and the result is stored. From
  /// then on the stored choice wins, so changing the device language later
  /// never overrides it.
  static Future<LocaleController> load(
    SharedPreferences preferences,
    List<Locale> deviceLocales,
  ) async {
    final stored = _supported(preferences.getString(storageKey));
    if (stored != null) {
      return LocaleController._(preferences, stored);
    }
    final initial = resolveInitialLocale(deviceLocales);
    await preferences.setString(storageKey, initial.languageCode);
    return LocaleController._(preferences, initial);
  }

  /// The first-launch language: the device language if supported, else English.
  static Locale resolveInitialLocale(List<Locale> deviceLocales) {
    if (deviceLocales.isEmpty) return fallbackLocale;
    return _supported(deviceLocales.first.languageCode) ?? fallbackLocale;
  }

  static Locale? _supported(String? languageCode) {
    for (final language in kAppLanguages) {
      if (language.locale.languageCode == languageCode) return language.locale;
    }
    return null;
  }

  /// Switches the language at once, then stores it. Unsupported locales and
  /// the current locale are ignored.
  Future<void> setLocale(Locale locale) async {
    final next = _supported(locale.languageCode);
    if (next == null || next == _locale) return;
    _locale = next;
    notifyListeners();
    await _preferences.setString(storageKey, next.languageCode);
  }
}

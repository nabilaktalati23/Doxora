import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the appearance the user chose (follow the system, light or dark),
/// stores it and notifies listeners on change.
///
/// It knows nothing about the interface language: [LocaleController] and this
/// class never refer to each other and keep their choices under different
/// storage keys.
class ThemeModeController extends ChangeNotifier {
  ThemeModeController._(this._preferences, this._mode);

  static const String storageKey = 'app_theme_mode';

  /// Used until the user chooses, and when the stored value is not understood.
  static const ThemeMode defaultMode = ThemeMode.system;

  // The stored words are written out so that renaming the enum can never
  // change what is on a user's phone.
  static const Map<ThemeMode, String> _words = {
    ThemeMode.system: 'system',
    ThemeMode.light: 'light',
    ThemeMode.dark: 'dark',
  };

  final SharedPreferences _preferences;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  /// Reads the stored choice. Nothing stored, or something that is not one of
  /// the three words, means [defaultMode]; the stored value is left as it is.
  static Future<ThemeModeController> load(SharedPreferences preferences) async {
    final stored = preferences.getString(storageKey);
    final mode = _words.entries
        .where((entry) => entry.value == stored)
        .map((entry) => entry.key)
        .firstOrNull;
    return ThemeModeController._(preferences, mode ?? defaultMode);
  }

  /// Switches the appearance at once, then stores it. The current mode is
  /// ignored.
  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _preferences.setString(storageKey, _words[mode]!);
  }
}

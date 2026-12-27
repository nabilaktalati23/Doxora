import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the languages the person chose to read in, between runs. They are
/// the person's own choice: the language of the interface never sets them.
abstract interface class OcrLanguageStore {
  /// The saved languages, or null if none were ever chosen.
  Future<Set<OcrLanguage>?> load();

  Future<void> save(Set<OcrLanguage> languages);
}

/// [OcrLanguageStore] on `shared_preferences`.
class PreferencesOcrLanguageStore implements OcrLanguageStore {
  const PreferencesOcrLanguageStore();

  static const String _key = 'ocr.languages';

  @override
  Future<Set<OcrLanguage>?> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getStringList(_key);
      if (saved == null) return null;
      final languages = {
        for (final language in OcrLanguage.values)
          if (saved.contains(language.code)) language,
      };
      return languages.isEmpty ? null : languages;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Set<OcrLanguage> languages) async {
    try {
      await (await SharedPreferences.getInstance()).setStringList(_key, [
        for (final language in languages) language.code,
      ]);
    } catch (_) {
      // The choice is kept for this run only.
    }
  }
}

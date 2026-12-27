/// Makes a text comparable for a search by name: the same word is found
/// whatever its case, its accents or the way it is typed.
///
/// - Case is ignored, and the Turkish `İ`, `I`, `ı` and `i` are one letter, so
///   "kira" finds "KİRA" and "ISIK" finds "ışık".
/// - Accents and the Turkish letters are dropped: "sozlesme" finds "sözleşmesi".
/// - In Arabic, the marks of vowels, the stretching letter and the forms of
///   alef are dropped, and `ى` is `ي`, so "الايجار" finds "الإيجار".
/// - Runs of spaces are one space.
///
/// This is a first search for names; the search of the words inside documents
/// (roadmap D-16) decides its own rules.
String normalizeForSearch(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    out.write(_fold(rune));
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// The words of a query, normalised; empty for a query with none.
List<String> searchTerms(String query) {
  final normalised = normalizeForSearch(query);
  return normalised.isEmpty ? const [] : normalised.split(' ');
}

/// Whether every word of [terms] is in [haystack] (already normalised).
bool matchesAllTerms(String haystack, List<String> terms) {
  for (final term in terms) {
    if (!haystack.contains(term)) return false;
  }
  return true;
}

String _fold(int rune) {
  // Arabic: vowel marks, the dagger alef and the stretching letter vanish.
  if ((rune >= 0x064B && rune <= 0x065F) || rune == 0x0670 || rune == 0x0640) {
    return '';
  }
  switch (rune) {
    case 0x0623 || 0x0625 || 0x0622 || 0x0671: // أ إ آ ٱ
      return 'ا';
    case 0x0649: // ى
      return 'ي';
    // Turkish capital I with a dot, and the dotless i, are an ordinary i.
    case 0x0130 || 0x0131 || 0x0049: // İ ı I
      return 'i';
  }
  final ch = String.fromCharCode(rune).toLowerCase();
  // Combining accents left over from a decomposed letter.
  if (rune >= 0x0300 && rune <= 0x036F) return '';
  return switch (ch) {
    'ğ' => 'g',
    'ş' => 's',
    'ç' => 'c',
    'ö' => 'o',
    'ü' => 'u',
    'à' || 'á' || 'â' || 'ã' || 'ä' || 'å' => 'a',
    'è' || 'é' || 'ê' || 'ë' => 'e',
    'ì' || 'í' || 'î' || 'ï' => 'i',
    'ò' || 'ó' || 'ô' || 'õ' => 'o',
    'ù' || 'ú' || 'û' => 'u',
    'ñ' => 'n',
    'ý' || 'ÿ' => 'y',
    _ => ch,
  };
}

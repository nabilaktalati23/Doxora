/// Which script a letter belongs to, and so which way a text reads. Plain Dart
/// with no Flutter, so that the layout analysis can be run and measured on a
/// computer as well as in the app.
library;

/// A letter of a right-to-left script (Arabic, Hebrew, Syriac, Thaana and the
/// Arabic presentation forms). The Arabic-Indic digits are not letters.
bool isRtlLetter(int r) =>
    (r >= 0x0590 && r <= 0x08FF && !(r >= 0x0660 && r <= 0x0669)) ||
    (r >= 0xFB1D && r <= 0xFDFF) ||
    (r >= 0xFE70 && r <= 0xFEFF);

/// A letter of the Latin script, with the letters Turkish adds.
bool isLatinLetter(int r) =>
    (r >= 0x41 && r <= 0x5A) ||
    (r >= 0x61 && r <= 0x7A) ||
    (r >= 0xC0 && r <= 0x24F && r != 0xD7 && r != 0xF7) ||
    (r >= 0x1E00 && r <= 0x1EFF);

/// Whether [text] reads right to left: it has more right-to-left letters than
/// Latin ones (the first one decides a tie; a text with no letters reads left to
/// right).
bool textIsRtl(String text) {
  var rtl = 0;
  var ltr = 0;
  bool? first;
  for (final rune in text.runes) {
    final bool? d = isRtlLetter(rune)
        ? true
        : isLatinLetter(rune)
        ? false
        : null;
    if (d == null) continue;
    first ??= d;
    d ? rtl++ : ltr++;
  }
  if (rtl == ltr) return first ?? false;
  return rtl > ltr;
}

/// How many letters of either script [text] has.
int letterCount(String text) {
  var n = 0;
  for (final rune in text.runes) {
    if (isRtlLetter(rune) || isLatinLetter(rune)) n++;
  }
  return n;
}

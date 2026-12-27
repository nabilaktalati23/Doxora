/// Why a name cannot be used for an exported document and its files.
enum ExportNameProblem {
  /// Nothing, or only spaces.
  empty,

  /// More than [ExportName.maxLength] characters.
  tooLong,

  /// A character a file system or an app may refuse, or a dot at the end.
  badCharacters,
}

/// The name of an export: one name for the document, the PDF file and the image
/// files (decision D-40). The `.pdf` or `-01.jpg` is added to it, never typed.
abstract final class ExportName {
  static const int maxLength = 100;

  static const String _forbidden = r'\/:*?"<>|';

  static bool _isBad(int rune) =>
      rune < 0x20 ||
      rune == 0x7F ||
      _forbidden.contains(String.fromCharCode(rune));

  /// What is wrong with [raw], or null if it can be used.
  static ExportNameProblem? problemOf(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return ExportNameProblem.empty;
    final runes = name.runes.toList();
    if (runes.length > maxLength) return ExportNameProblem.tooLong;
    if (runes.any(_isBad) || name.endsWith('.')) {
      return ExportNameProblem.badCharacters;
    }
    return null;
  }

  /// The name as it will be used: trimmed.
  static String clean(String raw) => raw.trim();

  /// A name to start from, made from a document's title: the characters that
  /// cannot be in a file name are replaced (a colon in a time becomes a dot),
  /// and a title that leaves nothing is called "Document".
  static String suggest(String title) {
    var name = String.fromCharCodes(
      title.runes.map((r) => r == 0x3A ? 0x2E : (_isBad(r) ? 0x5F : r)),
    ).trim();
    final runes = name.runes.toList();
    if (runes.length > maxLength) {
      name = String.fromCharCodes(runes.take(maxLength)).trim();
    }
    name = name.replaceAll(RegExp(r'[\s.]+$'), '');
    return name.isEmpty ? 'Document' : name;
  }

  /// The name of the PDF file.
  static String pdfFileName(String name) => '${clean(name)}.pdf';

  /// The name of the image of page [number] (1-based) out of [total]: the name,
  /// a dash, and the number padded to the width of [total] (at least 2).
  static String imageFileName(String name, int number, int total) {
    final width = total.toString().length < 2 ? 2 : total.toString().length;
    return '${clean(name)}-${number.toString().padLeft(width, '0')}.jpg';
  }
}

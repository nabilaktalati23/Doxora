import 'dart:typed_data';

import 'package:document_app/core/ocr/ocr_layout.dart';

/// The languages the text of a page can be read in. They are bundled with the
/// app (Arabic, Turkish, English), so reading never needs the network, and they
/// are chosen by the person, never by the language of the interface.
enum OcrLanguage {
  arabic('ara'),
  turkish('tur'),
  english('eng');

  const OcrLanguage(this.code);

  /// The Tesseract name of the language data.
  final String code;
}

/// The Tesseract language string of [languages]: the codes joined with `+`, in
/// a fixed order so that the same choice is always the same string.
String ocrLanguageCode(Set<OcrLanguage> languages) {
  if (languages.isEmpty) {
    throw ArgumentError.value(languages, 'languages', 'must not be empty');
  }
  return [
    for (final language in OcrLanguage.values)
      if (languages.contains(language)) language.code,
  ].join('+');
}

/// A page picture as the engine reads it: 8-bit grey pixels, row after row.
class OcrImage {
  OcrImage({
    required this.gray,
    required this.width,
    required this.height,
    this.dpi,
  }) {
    if (width < 1 || height < 1 || gray.length < width * height) {
      throw ArgumentError('the pixels do not fill $width x $height');
    }
  }

  final Uint8List gray;
  final int width;
  final int height;

  /// How many pixels make an inch of the page, when that is known: a PDF page is
  /// drawn at a resolution the app chose. A picture file has no such number (the
  /// photograph may be of any size), so it is null and the engine works it out.
  /// Telling the engine a resolution that is not true was measured to cost
  /// accuracy on real scans, so it is never guessed.
  final int? dpi;
}

/// What was read from one page.
class OcrPageResult {
  const OcrPageResult({
    required this.text,
    required this.confidence,
    this.layout,
  });

  /// The text, paragraphs apart by a blank line, in the order it is read
  /// (logical order, so Arabic is stored the way it is typed).
  final String text;

  /// The mean confidence of the engine, 0 to 100.
  final double confidence;

  /// Where every word stands on the page, when the engine can say (Tesseract
  /// can). The structure of the page is worked out from it; [text] stays what the
  /// engine wrote.
  final OcrLayout? layout;
}

enum OcrErrorCode {
  /// The job was cancelled.
  cancelled,

  /// The engine could not start or read the page.
  failed,
}

class OcrException implements Exception {
  const OcrException(this.code, [this.detail]);

  final OcrErrorCode code;
  final String? detail;

  @override
  String toString() =>
      'OcrException(${code.name}${detail == null ? '' : ': $detail'})';
}

/// Reads the text of a page picture. The real one is Tesseract on the device;
/// a remote engine can take its place later without touching a screen.
///
/// One page is read at a time. [cancel] stops the page being read, which then
/// throws an [OcrException] with [OcrErrorCode.cancelled]. [close] lets go of
/// the engine and its memory.
abstract interface class OcrEngine {
  Future<OcrPageResult> recognize(OcrImage image, Set<OcrLanguage> languages);

  Future<void> cancel();

  Future<void> close();

  /// Keeps the screen on while a long job runs (or lets it sleep again).
  Future<void> keepAwake(bool on);
}

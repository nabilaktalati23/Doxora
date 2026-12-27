import 'package:document_app/core/ocr/script.dart';
import 'package:flutter/painting.dart';

/// A paragraph of recognised text with the place it has in the page text and
/// the direction its own letters give it. The interface language never decides
/// how a paragraph is read (roadmap P9).
class OcrParagraph {
  const OcrParagraph({
    required this.start,
    required this.text,
    required this.direction,
  });

  /// Where the paragraph begins in the page text.
  final int start;
  final String text;
  final TextDirection direction;

  int get end => start + text.length;
}

/// Splits [text] at blank lines. Empty paragraphs are dropped; the offsets are
/// into [text], so a range found in the whole page can be placed in a
/// paragraph.
List<OcrParagraph> splitParagraphs(String text) {
  final paragraphs = <OcrParagraph>[];
  var start = 0;
  for (final match in RegExp(r'\n[ \t]*\n+').allMatches(text)) {
    _add(paragraphs, text, start, match.start);
    start = match.end;
  }
  _add(paragraphs, text, start, text.length);
  return paragraphs;
}

void _add(List<OcrParagraph> into, String text, int start, int end) {
  var s = start;
  var e = end;
  while (s < e && _isSpace(text.codeUnitAt(s))) {
    s++;
  }
  while (e > s && _isSpace(text.codeUnitAt(e - 1))) {
    e--;
  }
  if (s == e) return;
  final slice = text.substring(s, e);
  into.add(OcrParagraph(start: s, text: slice, direction: directionOf(slice)));
}

bool _isSpace(int unit) =>
    unit == 0x20 || unit == 0x0A || unit == 0x0D || unit == 0x09;

/// The direction of [text] from its own letters: right to left when most of
/// its letters are Arabic (or another right-to-left script), left to right
/// otherwise. Digits and punctuation count for neither. A tie goes to the
/// first letter.
TextDirection directionOf(String text) =>
    textIsRtl(text) ? TextDirection.rtl : TextDirection.ltr;

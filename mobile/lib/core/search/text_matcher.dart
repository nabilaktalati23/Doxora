import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:flutter/painting.dart' show TextRange;

/// A page text made comparable for a search (the rules of
/// [normalizeForSearch]) with, for every character of the result, the place it
/// came from in the original. A match found in [normalized] can then be marked
/// in the text the person reads, although folding drops marks and merges
/// white space.
class FoldedText {
  FoldedText._(this.normalized, this._origin, this._originEnd);

  factory FoldedText.of(String text) {
    final out = StringBuffer();
    final origin = <int>[];
    final originEnd = <int>[];
    var index = 0;
    var lastSpace = true; // no leading space
    for (final rune in text.runes) {
      final length = rune > 0xFFFF ? 2 : 1;
      final folded = _isSpace(rune)
          ? ' '
          : normalizeForSearch(String.fromCharCode(rune));
      if (folded == ' ') {
        if (!lastSpace) {
          out.write(' ');
          origin.add(index);
          originEnd.add(index + length);
          lastSpace = true;
        }
      } else if (folded.isNotEmpty) {
        for (var i = 0; i < folded.length; i++) {
          origin.add(index);
          originEnd.add(index + length);
        }
        out.write(folded);
        lastSpace = false;
      }
      index += length;
    }
    return FoldedText._(out.toString(), origin, originEnd);
  }

  static bool _isSpace(int rune) =>
      rune == 0x20 ||
      rune == 0x0A ||
      rune == 0x0D ||
      rune == 0x09 ||
      rune == 0xA0 ||
      rune == 0x200F ||
      rune == 0x200E;

  /// The text as searched.
  final String normalized;
  final List<int> _origin;
  final List<int> _originEnd;

  /// The ranges of the original text where any of [terms] (already
  /// normalised) occurs, in order, none overlapping.
  List<TextRange> find(Iterable<String> terms) {
    final raw = <TextRange>[];
    for (final term in terms) {
      if (term.isEmpty) continue;
      var from = 0;
      while (true) {
        final at = normalized.indexOf(term, from);
        if (at < 0) break;
        raw.add(
          TextRange(start: _origin[at], end: _originEnd[at + term.length - 1]),
        );
        from = at + term.length;
      }
    }
    raw.sort((a, b) => a.start.compareTo(b.start));
    final merged = <TextRange>[];
    for (final r in raw) {
      if (merged.isNotEmpty && r.start < merged.last.end) {
        if (r.end > merged.last.end) {
          merged[merged.length - 1] = TextRange(
            start: merged.last.start,
            end: r.end,
          );
        }
      } else {
        merged.add(r);
      }
    }
    return merged;
  }
}

/// A short piece of [text] around the first of [ranges], on one line, with the
/// ranges that fall inside it moved to match. [radius] is how many characters
/// are kept on each side.
({String text, List<TextRange> highlights}) snippetAround(
  String text,
  List<TextRange> ranges, {
  int radius = 60,
}) {
  if (ranges.isEmpty) {
    return (
      text: _oneLine(
        text.length > radius * 2 ? text.substring(0, radius * 2) : text,
      ),
      highlights: const [],
    );
  }
  final first = ranges.first;
  var start = first.start - radius;
  var end = first.end + radius;
  if (start < 0) start = 0;
  if (end > text.length) end = text.length;
  final slice = text.substring(start, end);
  // Collapse line breaks to single spaces without changing any length.
  final flat = slice.replaceAll(RegExp(r'[\n\r\t]'), ' ');
  final prefix = start > 0 ? '…' : '';
  final suffix = end < text.length ? '…' : '';
  final shift = prefix.length - start;
  return (
    text: '$prefix$flat$suffix',
    highlights: [
      for (final r in ranges)
        if (r.start >= start && r.end <= end)
          TextRange(start: r.start + shift, end: r.end + shift),
    ],
  );
}

String _oneLine(String text) => text.replaceAll(RegExp(r'\s+'), ' ');

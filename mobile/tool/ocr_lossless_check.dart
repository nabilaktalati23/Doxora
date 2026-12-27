// Checks that organising a page loses no text and repeats none: the letters and digits
// of every word the engine read (in its hOCR) must be exactly the letters and digits of
// the organised text (header, footer and page number included). A hyphen at the end of a
// line that is joined to the next word is the only thing allowed to change, and hyphens
// and dashes are not counted. Punctuation is counted like a letter.
//
//   dart run tool/ocr_lossless_check.dart <dir of .hocr> [<dir> ...]
//
// With the Latin correction (LatinFix) a word is replaced on purpose, so this check is
// run on the hOCR as the engine gave it (the analysis alone).
import 'dart:io';

import 'package:document_app/core/ocr/hocr_parser.dart';
import 'package:document_app/core/ocr/layout_analyzer.dart';

/// How many times each letter or digit is in [text]: everything except spaces, marks
/// of direction, hyphens and dashes.
Map<int, int> _letters(String text) {
  final m = <int, int>{};
  for (final r in text.runes) {
    final skipped =
        r <= 0x20 ||
        (r >= 0x7f && r <= 0xa0) ||
        r == 0xad ||
        r == 0x61c ||
        (r >= 0x2000 && r <= 0x206f) ||
        r == 0x2d ||
        r == 0x58a;
    if (!skipped) m[r] = (m[r] ?? 0) + 1;
  }
  return m;
}

void main(List<String> dirs) {
  var pages = 0, bad = 0;
  var lost = 0, doubled = 0, total = 0;
  for (final dir in dirs) {
    final files =
        Directory(dir)
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.hocr'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in files) {
      final layout = parseHocr(f.readAsStringSync());
      if (layout.isEmpty) continue;
      pages++;
      final before = _letters(layout.lines.map((l) => l.text).join(' '));
      final page = const LayoutAnalyzer().analyze(layout);
      final after = _letters(page.toPlainText(furniture: true));
      var l = 0, d = 0;
      for (final k in {...before.keys, ...after.keys}) {
        final diff = (after[k] ?? 0) - (before[k] ?? 0);
        if (diff < 0) {
          l -= diff;
          stdout.writeln(
            '  lost U+${k.toRadixString(16)} ${String.fromCharCode(k)}',
          );
        }
        if (diff > 0) d += diff;
      }
      total += before.values.fold(0, (a, b) => a + b);
      lost += l;
      doubled += d;
      if (l != 0 || d != 0) {
        bad++;
        stdout.writeln(
          '${f.uri.pathSegments.last}: $l characters lost, $d repeated',
        );
      }
    }
  }
  stdout.writeln(
    '$pages pages, $total letters and digits read; pages with a difference: $bad; lost $lost; repeated $doubled',
  );
}

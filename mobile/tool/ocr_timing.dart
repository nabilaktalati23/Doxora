// Times the Dart side of the reading of a page on this computer: parsing the hOCR,
// the layout analysis (with the straightening and the columns) and the correction of
// Latin words, with the size of the process. The reading by Tesseract itself is timed
// by spikes/ocr_compare/tool/timing.py. Not the numbers of a phone.
//
//   dart run tool/ocr_timing.dart <dir of .hocr> [<dir of the second reading .hocr>]
import 'dart:io';

import 'package:document_app/core/ocr/hocr_parser.dart';
import 'package:document_app/core/ocr/latin_fix.dart';
import 'package:document_app/core/ocr/layout_analyzer.dart';

void main(List<String> a) {
  final files =
      Directory(a[0])
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.hocr'))
          .toList()
        ..sort((x, y) => x.path.compareTo(y.path));
  stdout.writeln(
    '${'page'.padRight(18)} ${'words'.padLeft(6)} ${'parse ms'.padLeft(9)} ${'analyse ms'.padLeft(11)} ${'fix ms'.padLeft(7)}',
  );
  final before = ProcessInfo.currentRss;
  var peak = before;
  for (final f in files) {
    final name = f.uri.pathSegments.last.replaceAll('.hocr', '');
    final source = f.readAsStringSync();
    final second = a.length > 1 && File('${a[1]}/$name.hocr').existsSync()
        ? File('${a[1]}/$name.hocr').readAsStringSync()
        : null;
    // The first runs warm the compiler up; the median of the rest is reported.
    final parse = <int>[], analyse = <int>[], fix = <int>[];
    var words = 0;
    for (var i = 0; i < 8; i++) {
      final sw = Stopwatch()..start();
      final layout = parseHocr(source);
      parse.add(sw.elapsedMicroseconds);
      words = layout.lines.fold(0, (n, l) => n + l.words.length);
      sw
        ..reset()
        ..start();
      const LayoutAnalyzer().analyze(layout);
      analyse.add(sw.elapsedMicroseconds);
      sw
        ..reset()
        ..start();
      if (second != null && LatinFix.isNeeded(layout)) {
        LatinFix.merge(layout, parseHocr(second));
      }
      fix.add(sw.elapsedMicroseconds);
      if (ProcessInfo.currentRss > peak) peak = ProcessInfo.currentRss;
    }
    int med(List<int> v) => (v.skip(3).toList()..sort())[(v.length - 3) ~/ 2];
    stdout.writeln(
      '${name.padRight(18)} ${'$words'.padLeft(6)} ${(med(parse) / 1000).toStringAsFixed(1).padLeft(9)} ${(med(analyse) / 1000).toStringAsFixed(1).padLeft(11)} ${(med(fix) / 1000).toStringAsFixed(1).padLeft(7)}',
    );
  }
  stdout.writeln(
    'process size: ${(before / 1048576).toStringAsFixed(0)} MB at the start, ${(peak / 1048576).toStringAsFixed(0)} MB at the most (the Dart tool itself, JIT)',
  );
}

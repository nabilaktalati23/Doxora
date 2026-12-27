// Measures what the OCR gives against the ground truth of the structured corpus
// (spikes/ocr_compare/corpus_src/structured.py), on this computer:
//
//   dart run tool/ocr_layout_eval.dart --truth <truth dir> --ocr <ocr dir>
//       [--pages a,b] [--suffix _photo] [--examples 3] [--no-structure]
//       [--strips <dir of .hocr read from the foot strip of each page>]
//       [--blacklist <dir of .hocr read with the Latin letters forbidden>]
//       [--write-organised <dir>]   writes the organised text of each page there
//       [--unmatched]              lists the real blocks that were not found as such
//       [--fold]    spelling the print and the transcription differ in is set apart:
//                   ى and ي are one letter, and a space before a mark does not count.
//                   Report it beside the strict figure, never instead of it.
//
// For each page it reads `<truth>/<page>.json` and `.txt`, and `<ocr>/<page><suffix>.txt`
// and `.hocr` (written by spikes/ocr_compare/tool/layout_run.ps1). It reports, for the
// raw text of the engine (what the app showed until now) and for the organised text
// (the layout analysis in lib/core/ocr):
//
//   CER, WER      character and word error rate, on text with the spacing and the
//                 line breaks folded away (so a different line break is not an error)
//   miss, extra   the share of the real words that are not in the result, and the
//                 share of the result's words that are not in the page (the words
//                 that were invented, doubled or are noise)
//   order         of the blocks that could be found in the result, the share of pairs
//                 that are in the right order, and how many blocks could be found
//   structure     for the organised text: how well each kind of block (heading,
//                 paragraph, list, table, header, footer, page number) is found
//
// A developer tool, not part of the app.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/ocr/hocr_parser.dart';
import 'package:document_app/core/ocr/latin_fix.dart';
import 'package:document_app/core/ocr/margin_pass.dart';
import 'package:document_app/core/ocr/layout_analyzer.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';

/// Character classes written from code points, so that this file holds no
/// invisible direction marks.
String _cls(List<List<int>> parts) {
  final b = StringBuffer('[');
  for (final p in parts) {
    b.write(String.fromCharCode(p[0]));
    if (p.length > 1) {
      b
        ..write('-')
        ..write(String.fromCharCode(p[1]));
    }
  }
  b.write(']');
  return b.toString();
}

final _marks = RegExp(
  _cls([
    [0x064B, 0x0652],
    [0x0670],
    [0x0640],
  ]),
);
final _bidi = RegExp(
  _cls([
    [0x200E, 0x200F],
    [0x202A, 0x202E],
    [0x2066, 0x2069],
    [0x061C],
  ]),
);
final _dashes = RegExp(
  _cls([
    [0x2013, 0x2014],
    [0x2212],
  ]),
);
final _singleQuotes = RegExp(
  _cls([
    [0x2018, 0x2019],
    [0x00B4],
  ]),
);
final _doubleQuotes = RegExp(
  _cls([
    [0x201C, 0x201D],
  ]),
);

/// Set by `--fold` (see the head of the file).
bool _fold = false;

final _spaceBeforeMark = RegExp(
  r' +(?=[.,;:!?%)\u060C\u061B\u061F\u066A\u00BB])',
);
final _spaceAfterOpening = RegExp(r'(?<=[(\u00AB]) +');

/// The text as it is compared: no marks of vowels, no direction marks or soft
/// hyphens, one kind of dash and quote, one space.
String clean(String s) {
  final strict = _strict(s);
  if (!_fold) return strict;
  return strict
      .replaceAll('\u0649', '\u064A')
      .replaceAll(_spaceBeforeMark, '')
      .replaceAll(_spaceAfterOpening, '');
}

String _strict(String s) => s
    .replaceAll(_bidi, '')
    .replaceAll('\u00AD', '')
    .replaceAll(_marks, '')
    .replaceAll(_dashes, '-')
    .replaceAll(_singleQuotes, "'")
    .replaceAll(_doubleQuotes, '"')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

int levenshtein(List<int> a, List<int> b) {
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = math.min(
        math.min(cur[j - 1] + 1, prev[j] + 1),
        prev[j - 1] + cost,
      );
    }
    final t = prev;
    prev = cur;
    cur = t;
  }
  return prev[b.length];
}

double cer(String ref, String hyp) {
  final r = clean(ref).runes.toList();
  final h = clean(hyp).runes.toList();
  if (r.isEmpty) return h.isEmpty ? 0 : 1;
  return levenshtein(r, h) / r.length;
}

List<String> words(String s) =>
    clean(s).split(' ').where((w) => w.isNotEmpty).toList();

double wer(String ref, String hyp) {
  final r = words(ref);
  final h = words(hyp);
  if (r.isEmpty) return h.isEmpty ? 0 : 1;
  final ids = <String, int>{};
  List<int> map(List<String> ws) => [
    for (final w in ws) ids.putIfAbsent(w, () => ids.length),
  ];
  return levenshtein(map(r), map(h)) / r.length;
}

/// (missing share of the real words, extra share of the result's words)
(double, double) bag(String ref, String hyp) {
  final r = <String, int>{};
  for (final w in words(ref)) {
    r[w] = (r[w] ?? 0) + 1;
  }
  final h = <String, int>{};
  for (final w in words(hyp)) {
    h[w] = (h[w] ?? 0) + 1;
  }
  var missing = 0;
  var extra = 0;
  for (final e in r.entries) {
    missing += math.max(0, e.value - (h[e.key] ?? 0));
  }
  for (final e in h.entries) {
    extra += math.max(0, e.value - (r[e.key] ?? 0));
  }
  final nr = words(ref).length;
  final nh = words(hyp).length;
  return (nr == 0 ? 0 : missing / nr, nh == 0 ? 0 : extra / nh);
}

double similarity(String a, String b) {
  final x = clean(a).runes.toList();
  final y = clean(b).runes.toList();
  final longest = math.max(x.length, y.length);
  if (longest == 0) return 1;
  return 1 - levenshtein(x, y) / longest;
}

/// Where each unit of the truth is in the result: the first words of the unit are
/// looked for in the words of the result, allowing one of three to be wrong.
List<int?> positions(List<String> units, List<String> resultWords) {
  return [
    for (final unit in units)
      () {
        final anchor = words(unit).take(3).toList();
        if (anchor.isEmpty) return null;
        final need = anchor.length >= 3 ? 2 : anchor.length;
        for (var i = 0; i + anchor.length <= resultWords.length; i++) {
          var hits = 0;
          for (var k = 0; k < anchor.length; k++) {
            if (resultWords[i + k] == anchor[k]) hits++;
          }
          if (hits >= need) return i;
        }
        return null;
      }(),
  ];
}

/// (the share of pairs of found units that are in the right order, the share of
/// units that could be found)
(double, double) order(List<String> units, String result) {
  final pos = positions(units, words(result));
  final found = <int>[...pos.nonNulls];
  var pairs = 0;
  var right = 0;
  for (var i = 0; i < pos.length; i++) {
    for (var j = i + 1; j < pos.length; j++) {
      if (pos[i] == null || pos[j] == null) continue;
      pairs++;
      if (pos[i]! < pos[j]!) right++;
    }
  }
  return (
    pairs == 0 ? 1 : right / pairs,
    units.isEmpty ? 1 : found.length / units.length,
  );
}

class Truth {
  Truth(
    this.type,
    this.text, {
    this.level = 0,
    this.items = const [],
    this.rows = const [],
  });
  final String type;
  final String text;
  final int level;
  final List<String> items;
  final List<List<String>> rows;
}

List<Truth> readTruth(String json) {
  final data = _decode(json);
  return [
    for (final b in data['blocks'] as List)
      () {
        final m = b as Map<String, Object?>;
        final type = m['type']! as String;
        if (type == 'list') {
          final items = [for (final i in m['items']! as List) i as String];
          return Truth(type, items.join(' '), items: items);
        }
        if (type == 'table') {
          final rows = [
            for (final r in m['rows']! as List)
              [for (final c in r as List) c as String],
          ];
          return Truth(
            type,
            rows.map((r) => r.join(' ')).join(' '),
            rows: rows,
          );
        }
        return Truth(
          type,
          m['text']! as String,
          level: (m['level'] as num?)?.toInt() ?? 0,
        );
      }(),
  ];
}

Map<String, Object?> _decode(String s) => jsonDecode(s) as Map<String, Object?>;

/// The units the order is measured on: a paragraph or a heading is one, each item
/// of a list is one, each row of a table is one.
List<String> orderUnits(List<Truth> truth) => [
  for (final t in truth)
    ...switch (t.type) {
      'list' => t.items,
      'table' => [for (final r in t.rows) r.join(' ')],
      _ => [t.text],
    },
];

OcrElementKind? kindOf(String type) => switch (type) {
  'heading' => OcrElementKind.heading,
  'paragraph' => OcrElementKind.paragraph,
  'list' => OcrElementKind.list,
  'table' => OcrElementKind.table,
  'header' => OcrElementKind.header,
  'footer' => OcrElementKind.footer,
  'pagenum' => OcrElementKind.pageNumber,
  _ => null,
};

String elementText(OcrElement e) => switch (e.kind) {
  OcrElementKind.list => e.items.join(' '),
  OcrElementKind.table => e.rows.map((r) => r.join(' ')).join(' '),
  _ => e.text,
};

class Tally {
  int truthCount = 0;
  int foundWithKind = 0;
  int resultCount = 0;
  int resultRight = 0;
}

void main(List<String> args) {
  String? arg(String name, [String? fallback]) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : fallback;
  }

  _fold = args.contains('--fold');
  final truthDir = arg('--truth')!;
  final ocrDir = arg('--ocr')!;
  final suffix = arg('--suffix', '')!;
  final stripsDir = arg('--strips');
  final organisedDir = arg('--write-organised');
  final blacklistDir = arg('--blacklist');
  final examples = int.parse(arg('--examples', '0')!);
  final only = arg('--pages')?.split(',').toSet();
  final names = [
    for (final f in Directory(truthDir).listSync().whereType<File>())
      if (f.path.endsWith('.json'))
        f.uri.pathSegments.last.replaceAll('.json', ''),
  ]..sort();

  final tallies = <OcrElementKind, Tally>{
    for (final k in OcrElementKind.values) k: Tally(),
  };
  var headingLevelRight = 0;
  var headingMatched = 0;
  var listItemsRight = 0;
  var listMatched = 0;
  var tableShapeRight = 0;
  var tableMatched = 0;
  var cellsRight = 0;
  var cellsTotal = 0;

  final header =
      '${'page'.padRight(18)}'
      ' | raw cer  wer  miss extra order(found) | org cer  wer  miss extra order(found)';
  stdout.writeln(header);
  final sum = <String, double>{};
  void add(String k, double v) => sum[k] = (sum[k] ?? 0) + v;
  var counted = 0;

  for (final name in names) {
    if (only != null && !only.contains(name)) continue;
    final hocrFile = File('$ocrDir/$name$suffix.hocr');
    final txtFile = File('$ocrDir/$name$suffix.txt');
    if (!txtFile.existsSync()) continue;
    final truth = readTruth(File('$truthDir/$name.json').readAsStringSync());
    final truthText = File('$truthDir/$name.txt').readAsStringSync();
    final raw = txtFile.readAsStringSync();
    var layout = hocrFile.existsSync()
        ? parseHocr(hocrFile.readAsStringSync())
        : const OcrLayout(width: 0, height: 0, blocks: []);
    final secondFile = blacklistDir == null
        ? null
        : File('$blacklistDir/$name$suffix.hocr');
    if (secondFile != null &&
        secondFile.existsSync() &&
        LatinFix.isNeeded(layout)) {
      layout = LatinFix.merge(layout, parseHocr(secondFile.readAsStringSync()));
    }
    final stripFile = stripsDir == null
        ? null
        : File('$stripsDir/$name$suffix.hocr');
    if (stripFile != null && stripFile.existsSync()) {
      layout = MarginPass.merge(
        layout,
        parseHocr(stripFile.readAsStringSync()),
        MarginPass.stripTop(layout.height),
      );
    }
    final page = const LayoutAnalyzer().analyze(layout);
    final organised = page.toPlainText(furniture: true);
    if (organisedDir != null) {
      Directory(organisedDir).createSync(recursive: true);
      File('$organisedDir/$name$suffix.txt')
          .writeAsStringSync(page.toPlainText());
    }

    final units = orderUnits(truth);
    final (rawMiss, rawExtra) = bag(truthText, raw);
    final (orgMiss, orgExtra) = bag(truthText, organised);
    final (rawOrder, rawFound) = order(units, raw);
    final (orgOrder, orgFound) = order(units, organised);
    final rc = cer(truthText, raw);
    final rw = wer(truthText, raw);
    final oc = cer(truthText, organised);
    final ow = wer(truthText, organised);
    String p(double v) => (v * 100).toStringAsFixed(1).padLeft(5);
    stdout.writeln(
      '${name.padRight(18)} | ${p(rc)} ${p(rw)} ${p(rawMiss)} ${p(rawExtra)} ${p(rawOrder)}(${p(rawFound)})'
      ' | ${p(oc)} ${p(ow)} ${p(orgMiss)} ${p(orgExtra)} ${p(orgOrder)}(${p(orgFound)})',
    );
    counted++;
    add('rc', rc);
    add('rw', rw);
    add('rm', rawMiss);
    add('re', rawExtra);
    add('ro', rawOrder);
    add('oc', oc);
    add('ow', ow);
    add('om', orgMiss);
    add('oe', orgExtra);
    add('oo', orgOrder);

    // The structure: each real block is matched with the best element.
    final candidates = <(int, int, double)>[];
    for (var i = 0; i < truth.length; i++) {
      for (var j = 0; j < page.elements.length; j++) {
        final s = similarity(truth[i].text, elementText(page.elements[j]));
        if (s >= 0.55) candidates.add((i, j, s));
      }
    }
    candidates.sort((a, b) => b.$3.compareTo(a.$3));
    final usedT = <int>{};
    final usedE = <int>{};
    final pairs = <(int, int)>[];
    for (final c in candidates) {
      if (usedT.contains(c.$1) || usedE.contains(c.$2)) continue;
      usedT.add(c.$1);
      usedE.add(c.$2);
      pairs.add((c.$1, c.$2));
    }
    if (args.contains('--unmatched')) {
      for (var i = 0; i < truth.length; i++) {
        final pair = pairs.where((x) => x.$1 == i).firstOrNull;
        final got = pair == null ? null : page.elements[pair.$2].kind.name;
        if (got == truth[i].type || got == 'pageNumber') continue;
        final t = truth[i].text;
        stdout.writeln(
          '    ${truth[i].type} -> ${got ?? 'nothing'}: ${t.length > 60 ? '${t.substring(0, 60)}...' : t}',
        );
      }
    }
    for (final t in truth) {
      final k = kindOf(t.type);
      if (k != null) tallies[k]!.truthCount++;
    }
    for (final e in page.elements) {
      tallies[e.kind]!.resultCount++;
    }
    for (final (ti, ej) in pairs) {
      final t = truth[ti];
      final e = page.elements[ej];
      final k = kindOf(t.type);
      if (k != null && k == e.kind) {
        tallies[k]!.foundWithKind++;
        tallies[k]!.resultRight++;
        if (k == OcrElementKind.heading) {
          headingMatched++;
          if (t.level == e.level) headingLevelRight++;
        }
        if (k == OcrElementKind.list) {
          listMatched++;
          if (t.items.length == e.items.length) listItemsRight++;
        }
        if (k == OcrElementKind.table) {
          tableMatched++;
          final sameShape =
              t.rows.length == e.rows.length &&
              t.rows.every((r) => r.length == e.rows[t.rows.indexOf(r)].length);
          if (sameShape) tableShapeRight++;
          for (var r = 0; r < t.rows.length && r < e.rows.length; r++) {
            for (var c = 0; c < t.rows[r].length && c < e.rows[r].length; c++) {
              cellsTotal++;
              if (clean(t.rows[r][c]) == clean(e.rows[r][c])) cellsRight++;
            }
          }
        }
      }
    }
    if (examples > 0) {
      stdout.writeln(
        '    elements: ${page.elements.map((e) => '${e.kind.name}${e.kind == OcrElementKind.heading ? e.level : ''}').join(' ')}',
      );
      stdout.writeln(
        '    truth:    ${truth.map((t) => '${t.type}${t.type == 'heading' ? t.level : ''}').join(' ')}',
      );
    }
  }

  if (counted == 0) {
    stdout.writeln('no page found');
    return;
  }
  String m(String k) => (sum[k]! / counted * 100).toStringAsFixed(1).padLeft(5);
  stdout.writeln('-' * header.length);
  stdout.writeln(
    '${'mean of $counted'.padRight(18)} | ${m('rc')} ${m('rw')} ${m('rm')} ${m('re')} ${m('ro')}'
    ' | ${m('oc')} ${m('ow')} ${m('om')} ${m('oe')} ${m('oo')}',
  );
  if (!args.contains('--no-structure')) {
    stdout.writeln(
      '\nstructure of the organised text (matched by text, one block to one element):',
    );
    stdout.writeln('kind        real  found  recall  result  precision');
    for (final e in tallies.entries) {
      final t = e.value;
      if (t.truthCount == 0 && t.resultCount == 0) continue;
      final recall = t.truthCount == 0 ? 0.0 : t.foundWithKind / t.truthCount;
      final precision = t.resultCount == 0
          ? 0.0
          : t.resultRight / t.resultCount;
      stdout.writeln(
        '${e.key.name.padRight(11)} ${t.truthCount.toString().padLeft(4)} ${t.foundWithKind.toString().padLeft(6)} ${(recall * 100).toStringAsFixed(0).padLeft(6)}% ${t.resultCount.toString().padLeft(6)} ${(precision * 100).toStringAsFixed(0).padLeft(9)}%',
      );
    }
    if (headingMatched > 0) {
      stdout.writeln(
        'heading level right: $headingLevelRight of $headingMatched',
      );
    }
    if (listMatched > 0) {
      stdout.writeln('list item count right: $listItemsRight of $listMatched');
    }
    if (tableMatched > 0) {
      stdout.writeln(
        'table shape right: $tableShapeRight of $tableMatched, cells right: $cellsRight of $cellsTotal',
      );
    }
  }
}

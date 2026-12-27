// Scores the results of a run against the ground truth and prints Markdown tables.
// Spike only; never imported by mobile/.
//
//   dart run eval.dart <truth dir> <results dir> [run id prefix]
//
// Text is compared after the same neutral clean-up on both sides: Arabic marks (harakat) and
// tatweel removed, dashes and quotes unified, bidi control characters dropped, white space
// collapsed. Nothing else is forgiven (alef and yeh variants, digits, Turkish letters count).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

final _marks = RegExp(r'[ً-ٰٟـ]');
final _bidi = RegExp(
    '[${[0x200E, 0x200F, 0x202A, 0x202B, 0x202C, 0x202D, 0x202E, 0x2066, 0x2067, 0x2068, 0x2069, 0x061C, 0xFEFF].map(String.fromCharCode).join()}]');
const _turkish = 'İıĞğŞşÇçÖöÜü';

String clean(String s) {
  var t = s
      .replaceAll(_bidi, '')
      .replaceAll(_marks, '')
      .replaceAll(RegExp(r'[–—−]'), '-')
      .replaceAll(RegExp(r'[‘’´]'), "'")
      .replaceAll(RegExp(r'[“”]'), '"')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return t;
}

/// Levenshtein distance over [a] and [b] (lists of comparable items) and, if [align] is set,
/// the number of items of [a] that were matched unchanged and are in [match].
int distance<T>(List<T> a, List<T> b) {
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (j) => j);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var v = prev[j - 1] + cost;
      if (prev[j] + 1 < v) v = prev[j] + 1;
      if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
      cur[j] = v;
    }
    final t = prev; prev = cur; cur = t;
  }
  return prev[b.length];
}

/// For each truth character, whether the alignment kept it unchanged.
List<bool> matched(List<int> truth, List<int> got) {
  final n = truth.length, m = got.length;
  final d = Int32List((n + 1) * (m + 1));
  int at(int i, int j) => i * (m + 1) + j;
  for (var i = 0; i <= n; i++) d[at(i, 0)] = i;
  for (var j = 0; j <= m; j++) d[at(0, j)] = j;
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      var v = d[at(i - 1, j - 1)] + (truth[i - 1] == got[j - 1] ? 0 : 1);
      if (d[at(i - 1, j)] + 1 < v) v = d[at(i - 1, j)] + 1;
      if (d[at(i, j - 1)] + 1 < v) v = d[at(i, j - 1)] + 1;
      d[at(i, j)] = v;
    }
  }
  final ok = List<bool>.filled(n, false);
  var i = n, j = m;
  while (i > 0 && j > 0) {
    final same = truth[i - 1] == got[j - 1];
    if (same && d[at(i, j)] == d[at(i - 1, j - 1)]) {
      ok[i - 1] = true; i--; j--;
    } else if (d[at(i, j)] == d[at(i - 1, j - 1)] + 1) {
      i--; j--;
    } else if (d[at(i, j)] == d[at(i - 1, j)] + 1) {
      i--;
    } else {
      j--;
    }
  }
  return ok;
}

bool _hasArabic(String w) => RegExp(r'[؀-ۿ]').hasMatch(w);
bool _hasLatinOrDigit(String w) => RegExp(r'[A-Za-z0-9İıĞğŞşÇçÖöÜü]').hasMatch(w);

/// Fraction of the truth words (as a multiset) that are in the output, in any order.
double recall(List<String> truth, List<String> got) {
  if (truth.isEmpty) return 1;
  final pool = <String, int>{};
  for (final w in got) { pool[w] = (pool[w] ?? 0) + 1; }
  var hit = 0;
  for (final w in truth) {
    final c = pool[w] ?? 0;
    if (c > 0) { hit++; pool[w] = c - 1; }
  }
  return hit / truth.length;
}

class Row {
  Row(this.page, this.lang, this.ms, this.peakKb, this.beforeKb, this.edits, this.chars, this.wordEdits,
      this.words, this.recallAr, this.nAr, this.recallLat, this.nLat, this.turkOk, this.turkN, this.reversedEdits,
      this.json);
  final String page, lang;
  final int ms, peakKb, beforeKb, edits, chars, wordEdits, words, nAr, nLat, turkOk, turkN, reversedEdits;
  final double recallAr, recallLat;
  final Map<String, dynamic> json;
}

String pct(num x) => (x * 100).toStringAsFixed(1);

void main(List<String> args) {
  final truthDir = Directory(args[0]);
  final resDir = Directory(args[1]);
  final prefix = args.length > 2 ? args[2] : '';
  final files = resDir.listSync().whereType<File>().where((f) => f.path.endsWith('.jsonl') && f.uri.pathSegments.last.startsWith(prefix)).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final id = f.uri.pathSegments.last.replaceAll('.jsonl', '');
    final lines = f.readAsLinesSync().where((l) => l.trim().isNotEmpty).map((l) => jsonDecode(l) as Map<String, dynamic>).toList();
    final init = lines.firstWhere((l) => l['type'] == 'init', orElse: () => {});
    final end = lines.firstWhere((l) => l['type'] == 'end', orElse: () => {});
    final err = lines.where((l) => l['type'] == 'error').toList();
    final rows = <Row>[];
    for (final p in lines.where((l) => l['type'] == 'page')) {
      final page = p['page'] as String;
      final truth = clean(File('${truthDir.path}/${page.replaceAll('_photo', '')}.txt').readAsStringSync());
      final got = clean(p['text'] as String);
      final tr = truth.runes.toList(), gr = got.runes.toList();
      final edits = distance(tr, gr);
      final tw = truth.split(' '), gw = got.split(' ');
      final wEdits = distance(tw, gw);
      final ok = matched(tr, gr);
      var turkN = 0, turkOk = 0;
      for (var i = 0; i < tr.length; i++) {
        if (_turkish.runes.contains(tr[i])) { turkN++; if (ok[i]) turkOk++; }
      }
      final tAr = tw.where(_hasArabic).toList(), tLat = tw.where((w) => !_hasArabic(w) && _hasLatinOrDigit(w)).toList();
      // The same text with the words of each line in the opposite order: tells a reading order
      // problem (words right but reversed) from a reading problem.
      final rev = clean((p['text'] as String).split('\n').map((l) => l.trim().split(RegExp(r'\s+')).reversed.join(' ')).join(' '));
      rows.add(Row(page, p['lang'] as String, p['ms'] as int, p['peakKb'] as int, p['pssBeforeKb'] as int, edits, tr.length, wEdits, tw.length,
          recall(tAr, gw), tAr.length, recall(tLat, gw), tLat.length, turkOk, turkN, distance(tr, rev.runes.toList()), p));
    }
    stdout.writeln('\n### Run `$id`');
    if (init.isNotEmpty) {
      stdout.writeln('Engine start ${init['initMs']} ms; PSS before ${init['pssBeforeKb']} KB, after start ${init['pssAfterInitKb']} KB. '
          'Whole run ${end['totalMs'] ?? '?'} ms for ${rows.length} pages; PSS at the end ${end['pssEndKb'] ?? '?'} KB.');
    }
    for (final e in err) { stdout.writeln('**ERROR:** ${e['message']}'); }
    stdout.writeln('\n| Page | Lang | CER % | WER % | Arabic words found % | Latin/digit words found % | Turkish letters ok | CER if words reversed % | ms | Peak PSS MB |');
    stdout.writeln('|---|---|---|---|---|---|---|---|---|---|');
    for (final r in rows) {
      stdout.writeln('| ${r.page} | ${r.lang} | ${pct(r.edits / r.chars)} | ${pct(r.wordEdits / r.words)} | '
          '${r.nAr == 0 ? '-' : pct(r.recallAr)} | ${r.nLat == 0 ? '-' : pct(r.recallLat)} | '
          '${r.turkN == 0 ? '-' : '${r.turkOk}/${r.turkN}'} | ${pct(r.reversedEdits / r.chars)} | ${r.ms} | ${(r.peakKb / 1024).toStringAsFixed(0)} |');
    }
    // Totals by group (micro-average: all edits over all truth characters).
    stdout.writeln('\n| Group | Pages | CER % | WER % | Median ms | Max ms | Max peak PSS MB |');
    stdout.writeln('|---|---|---|---|---|---|---|');
    final groups = <String, List<Row>>{
      'Arabic clean': rows.where((r) => r.page.startsWith('ar') && !r.page.endsWith('_photo')).toList(),
      'Arabic photo': rows.where((r) => r.page.startsWith('ar') && r.page.endsWith('_photo')).toList(),
      'Turkish clean': rows.where((r) => r.page.startsWith('tr') && !r.page.endsWith('_photo')).toList(),
      'Turkish photo': rows.where((r) => r.page.startsWith('tr') && r.page.endsWith('_photo')).toList(),
      'English clean': rows.where((r) => r.page.startsWith('en') && !r.page.endsWith('_photo')).toList(),
      'English photo': rows.where((r) => r.page.startsWith('en') && r.page.endsWith('_photo')).toList(),
      'Mixed': rows.where((r) => r.page.startsWith('mx')).toList(),
      'All': rows,
    };
    for (final g in groups.entries) {
      if (g.value.isEmpty) continue;
      final edits = g.value.fold<int>(0, (a, r) => a + r.edits);
      final chars = g.value.fold<int>(0, (a, r) => a + r.chars);
      final wEdits = g.value.fold<int>(0, (a, r) => a + r.wordEdits);
      final words = g.value.fold<int>(0, (a, r) => a + r.words);
      final ms = g.value.map((r) => r.ms).toList()..sort();
      final peak = g.value.map((r) => r.peakKb).reduce((a, b) => a > b ? a : b);
      stdout.writeln('| ${g.key} | ${g.value.length} | ${pct(edits / chars)} | ${pct(wEdits / words)} | ${ms[ms.length ~/ 2]} | ${ms.last} | ${(peak / 1024).toStringAsFixed(0)} |');
    }
    final turkN = rows.fold<int>(0, (a, r) => a + r.turkN);
    final turkOk = rows.fold<int>(0, (a, r) => a + r.turkOk);
    if (turkN > 0) stdout.writeln('\nTurkish special letters correct over all pages: $turkOk of $turkN (${pct(turkOk / turkN)} %).');
  }
}

p = r'C:\Users\nabil\AppData\Local\Temp\claude\C--Projects-Doxora\9f6370bc-73fe-4800-a750-e75b14295d59\scratchpad\merge_spike\lib\main.dart'
s = open(p, encoding='utf8').read()
assert 's_every_d200' not in s

cases = """    case 's_every_b12':
      await splitParts('b_scan12.pdf', every: true);
    case 's_every_c50':
      await splitParts('c_big50.pdf', every: true);
    case 's_every_d200':
      await splitParts('d_pages200.pdf', every: true);
    case 's_every_a50':
      await splitParts('a_fifty_small.pdf', every: true);
    case 's_every_text':
      await splitParts('e_text_tr_ar.pdf', every: true);
    case 's_every_shared':
      await splitParts('dxr_shared_200p.pdf', every: true);
    case 's_ranges_d200':
      await splitParts('d_pages200.pdf', ranges: [for (var i = 0; i < 20; i++) [for (var k = 1; k <= 10; k++) i * 10 + k]]);
    case 's_cancel_d200':
      await splitParts('d_pages200.pdf', every: true, cancelAfterMs: 4000);
"""
s = s.replace("    case 'm4_protected':", cases + "    case 'm4_protected':", 1)

fn = """
Future<void> splitParts(
  String name, {
  bool every = false,
  List<List<int>>? ranges,
  int? cancelAfterMs,
}) async {
  final src = await openDoc(name);
  final count = src.pages.length;
  final parts = every ? [for (var i = 1; i <= count; i++) [i]] : ranges!;
  log('opened', {'pages': count, 'parts': parts.length, 'src_bytes': File('$dirPath/$name').lengthSync()});
  final outDir = Directory('$dirPath/out_$scenario')..createSync(recursive: true);
  final sw = Stopwatch()..start();
  final times = <int>[];
  var total = 0;
  var done = 0;
  var cancelRequested = false;
  int? cancelAt;
  PdfDocumentSaveCancellationToken? current;
  if (cancelAfterMs != null) {
    Timer(Duration(milliseconds: cancelAfterMs), () {
      cancelRequested = true;
      cancelAt = sw.elapsedMilliseconds;
      current?.cancel();
      log('cancel requested', {'at_ms': cancelAt, 'done': done});
    });
  }
  var cancelled = false;
  for (var i = 0; i < parts.length; i++) {
    if (cancelRequested) {
      cancelled = true;
      break;
    }
    final t0 = sw.elapsedMilliseconds;
    final doc = await PdfDocument.createNew(sourceName: 'part.pdf');
    final token = PdfDocumentSaveCancellationToken();
    current = token;
    final file = File('${outDir.path}/part_${(i + 1).toString().padLeft(3, '0')}.pdf');
    final raf = file.openSync(mode: FileMode.write);
    try {
      doc.pages = [for (final n in parts[i]) src.pages[n - 1]];
      await doc.saveTo((buf, pos) async {
        await raf.writeFrom(buf);
        return buf.length;
      }, cancellationToken: token);
    } on PdfDocumentSaveCancelledException {
      cancelled = true;
    } finally {
      raf.closeSync();
      doc.dispose();
    }
    if (cancelled) break;
    total += file.lengthSync();
    done++;
    times.add(sw.elapsedMilliseconds - t0);
    if (done == 1 || done % 25 == 0 || done == parts.length) {
      final sorted = [...times]..sort();
      log('progress', {
        'done': done,
        'total_out_bytes': total,
        'elapsed_ms': sw.elapsedMilliseconds,
        'median_ms': sorted[sorted.length ~/ 2],
        'max_ms': sorted.last,
      });
    }
  }
  if (cancelled) {
    final latency = cancelAt == null ? null : sw.elapsedMilliseconds - cancelAt!;
    log('stopped by cancel', {'done': done, 'latency_ms': latency, 'tmp_mb': _treeMb(Directory.systemTemp).round()});
  } else {
    final sorted = [...times]..sort();
    log('loop done', {
      'outputs': done,
      'total_ms': sw.elapsedMilliseconds,
      'total_out_bytes': total,
      'median_ms': sorted[sorted.length ~/ 2],
      'p95_ms': sorted[(sorted.length * 95) ~/ 100],
      'max_ms': sorted.last,
    });
    // Verify: every output opens and has the pages it should.
    final v = Stopwatch()..start();
    var bad = 0;
    for (var i = 0; i < parts.length; i++) {
      final f = File('${outDir.path}/part_${(i + 1).toString().padLeft(3, '0')}.pdf');
      final d = await PdfDocument.openFile(f.path);
      if (d.pages.length != parts[i].length) bad++;
      d.dispose();
    }
    log('verified', {'bad': bad, 'verify_ms': v.elapsedMilliseconds});
  }
  src.dispose();
  log('source disposed', {'tmp_mb': _treeMb(Directory.systemTemp).round()});
  await Future<void>.delayed(const Duration(seconds: 3));
  log('3 s later', {'out_dir_mb': _treeMb(outDir).round()});
  try {
    outDir.deleteSync(recursive: true);
  } catch (_) {}
}
"""
s = s + fn
open(p, 'w', encoding='utf8').write(s)
print('patched')

// The measurements of spike S1 and S3. Everything runs in a background isolate
// so the figures are what the scanner would see off the main thread.
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:opencv_dart/opencv_dart.dart' as cv;
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;

import 'spike_cv.dart';

double _median(List<num> v) {
  final s = [...v.map((e) => e.toDouble())]..sort();
  return s[s.length ~/ 2];
}

double _p95(List<num> v) {
  final s = [...v.map((e) => e.toDouble())]..sort();
  return s[min(s.length - 1, (s.length * 0.95).floor())];
}

String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(1);

Future<List<String>> runDetectionBench() => Isolate.run(_detection);

List<String> _detection() {
  final out = <String>[];
  void say(String s) {
    out.add(s);
    // ignore: avoid_print
    print('DOXORA_SPIKE $s');
  }

  say('opencv ${cv.openCvVersion()}');
  const w = 1200, h = 1600; // a portrait photo, reduced
  const perLevel = 12;
  final scenes = <(Level, Scene)>[];
  for (final level in Level.values) {
    for (var i = 0; i < perLevel; i++) {
      scenes.add((level, makeScene(w, h, level, 1000 * level.index + i)));
    }
  }
  say('corpus ${scenes.length} scenes of ${w}x$h, $perLevel per level');

  for (final work in const [480, 640, 800]) {
    say('--- analysis size $work px (longest side)');
    for (final level in Level.values) {
      final times = <int>[];
      final errs = <double>[];
      final ious = <double>[];
      final flat = <double>[];
      var found = 0;
      var good = 0;
      final methods = <String, int>{};
      for (final (l, s) in scenes) {
        if (l != level) continue;
        final sw = Stopwatch()..start();
        final d = detectPage(s.image, work: work);
        sw.stop();
        times.add(sw.elapsedMicroseconds);
        if (d == null) {
          errs.add(1);
          ious.add(0);
          continue;
        }
        found++;
        methods[d.method] = (methods[d.method] ?? 0) + 1;
        final e = cornerError(d.quad, s.truth, w, h);
        final o = iou(d.quad, s.truth, w, h);
        errs.add(e);
        ious.add(o);
        if (e <= 0.02 && o >= 0.95) good++;
        if (work == 640) flat.add(flatnessError(s.image, d.quad, s.paper));
      }
      say(
        '${level.name.padRight(8)} found $found/$perLevel  good(err<=2% diag, IoU>=.95) $good/$perLevel  '
        'corner err median ${(100 * _median(errs)).toStringAsFixed(2)}% max ${(100 * errs.reduce(max)).toStringAsFixed(2)}%  '
        'IoU median ${_median(ious).toStringAsFixed(3)} min ${ious.reduce(min).toStringAsFixed(3)}  '
        'time median ${(_median(times) / 1000).toStringAsFixed(1)} ms p95 ${(_p95(times) / 1000).toStringAsFixed(1)} ms'
        '${flat.isEmpty ? '' : '  straightened-vs-flat MAE ${_median(flat).toStringAsFixed(1)}'}  $methods',
      );
    }
  }

  // The straightening against the ground truth (the best any detector could do).
  final base = <double>[];
  for (final (l, s) in scenes) {
    if (l == Level.easy || l == Level.medium) base.add(flatnessError(s.image, s.truth, s.paper));
  }
  say('straightened-vs-flat MAE with the TRUE corners (easy+medium): median ${_median(base).toStringAsFixed(1)} (the floor: resampling, noise, softness)');

  for (final (_, s) in scenes) {
    s.image.dispose();
    s.paper.dispose();
  }

  // ---- a full 12 MP photo: what one captured page costs.
  say('--- one 12 MP page (3072x4096): detect, straighten, encode');
  for (final level in const [Level.easy, Level.hard]) {
    final big = makeScene(3072, 4096, level, 77, noise: 5);
    final detect = <int>[], warp = <int>[], enc = <int>[], warpSmall = <int>[], encSmall = <int>[];
    var bytes = 0, bytesSmall = 0;
    Detection? d;
    for (var i = 0; i < 5; i++) {
      var sw = Stopwatch()..start();
      d = detectPage(big.image, work: 640);
      detect.add(sw.elapsedMicroseconds);
      if (d == null) break;
      final size = outputSize(d.quad, longSide: 3508);
      sw = Stopwatch()..start();
      final flat = rectify(big.image, d.quad, size);
      warp.add(sw.elapsedMicroseconds);
      sw = Stopwatch()..start();
      final jpg = encodeJpeg(flat, quality: 90);
      enc.add(sw.elapsedMicroseconds);
      bytes = jpg.length;
      flat.dispose();
      final size2 = outputSize(d.quad, longSide: 2339);
      sw = Stopwatch()..start();
      final flat2 = rectify(big.image, d.quad, size2);
      warpSmall.add(sw.elapsedMicroseconds);
      sw = Stopwatch()..start();
      final jpg2 = encodeJpeg(flat2, quality: 85);
      encSmall.add(sw.elapsedMicroseconds);
      bytesSmall = jpg2.length;
      flat2.dispose();
    }
    if (d == null) {
      say('${level.name}: not found');
    } else {
      final s1 = outputSize(d.quad, longSide: 3508);
      final s2 = outputSize(d.quad, longSide: 2339);
      say(
        '${level.name}: detect ${(_median(detect) / 1000).toStringAsFixed(0)} ms | '
        'A4 300dpi ${s1.$1}x${s1.$2}: warp ${(_median(warp) / 1000).toStringAsFixed(0)} ms + JPEG q90 ${(_median(enc) / 1000).toStringAsFixed(0)} ms = ${_mb(bytes)} MB | '
        '200dpi ${s2.$1}x${s2.$2}: warp ${(_median(warpSmall) / 1000).toStringAsFixed(0)} ms + JPEG q85 ${(_median(encSmall) / 1000).toStringAsFixed(0)} ms = ${_mb(bytesSmall)} MB',
      );
    }
    big.image.dispose();
    big.paper.dispose();
  }
  say('process RSS now ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB');
  return out;
}

// ------------------------------------------------------------------- spike S3

Future<List<String>> runPdfBench(String dir) => Isolate.run(() => _pdf(dir));

Future<List<String>> _pdf(String dir) async {
  final out = <String>[];
  void say(String s) {
    out.add(s);
    // ignore: avoid_print
    print('DOXORA_SPIKE $s');
  }

  final scene = makeScene(3072, 4096, Level.medium, 5, noise: 7);
  final d = detectPage(scene.image, work: 640)!;
  final flat = rectify(scene.image, d.quad, (2480, 3508));
  final jpg = encodeJpeg(flat, quality: 90);
  say('one straightened page: 2480x3508, JPEG ${_mb(jpg.length)} MB');
  flat.dispose();
  scene.image.dispose();
  scene.paper.dispose();

  for (final pages in const [1, 10, 30]) {
    final rssBefore = ProcessInfo.currentRss;
    final sw = Stopwatch()..start();
    final doc = pw.Document(compress: true);
    for (var i = 0; i < pages; i++) {
      final image = pw.MemoryImage(jpg);
      doc.addPage(
        pw.Page(
          pageFormat: pdf.PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(image, fit: pw.BoxFit.fill),
        ),
      );
    }
    final bytes = await doc.save();
    sw.stop();
    final file = File('$dir/spike_$pages.pdf')..writeAsBytesSync(bytes);
    say(
      '$pages pages: ${sw.elapsedMilliseconds} ms, PDF ${_mb(bytes.length)} MB '
      '(${_mb(jpg.length * pages)} MB of JPEG in), RSS ${_mb(rssBefore)} -> ${_mb(ProcessInfo.currentRss)} MB (peak ${_mb(ProcessInfo.maxRss)} MB), file ${file.path}',
    );
  }
  return out;
}

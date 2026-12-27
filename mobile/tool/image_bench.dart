// A benchmark of the image engine (core/image) on a real phone (roadmap Phase A
// of the scanner, requirement E9).
//
// Build it as its own app, in release mode (the only mode whose speed means
// anything), and install it over the app:
//   flutter build apk --release --target-platform android-arm64 -t tool/image_bench.dart
// It reads the 12 corpus pictures and `truth.json` from `corpus/` in the app's
// external files folder (pushed there with adb), runs the production engine on
// them and writes one JSON line per measurement to the log (`DOXORA_IMAGE_BENCH`),
// to `image_bench_results.txt` and to the screen. Pages it makes go to
// `bench_pages/`. It never touches the documents of the person.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/dart/dart_page_detector.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_decoder.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/image/jpeg_info.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const _BenchApp());

class _BenchApp extends StatefulWidget {
  const _BenchApp();

  @override
  State<_BenchApp> createState() => _BenchAppState();
}

class _BenchAppState extends State<_BenchApp> {
  final List<String> _lines = [];
  File? _out;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _say(String line) {
    debugPrint('DOXORA_IMAGE_BENCH $line');
    _out?.writeAsStringSync(
      '$line${Platform.lineTerminator}',
      mode: FileMode.append,
      flush: true,
    );
    if (mounted) setState(() => _lines.add(line));
  }

  static String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(0);

  Future<void> _run() async {
    final dir = (await getExternalStorageDirectory())!;
    _out = File('${dir.path}/image_bench_results.txt');
    if (_out!.existsSync()) _out!.deleteSync();
    final truthFile = File('${dir.path}/corpus/truth.json');
    if (!truthFile.existsSync()) {
      _say('NO CORPUS in ${dir.path}/corpus');
      try {
        _say('folder exists: ${Directory('${dir.path}/corpus').existsSync()}');
        _say(
          'listing: ${Directory('${dir.path}/corpus').listSync().length} entries',
        );
        _say('truth read: ${truthFile.readAsStringSync().length} chars');
      } catch (e) {
        _say('reason: $e');
      }
      return;
    }
    final outDir = Directory('${dir.path}/bench_pages')
      ..createSync(recursive: true);
    final truth =
        jsonDecode(truthFile.readAsStringSync()) as Map<String, dynamic>;
    final names = truth.keys.toList()..sort();
    const processor = DartImageProcessor();
    const decoder = DartUiImageDecoder();
    _say('START rss ${_mb(ProcessInfo.currentRss)} MB');

    // A fresh-process mode, for a peak that is not mixed with earlier work:
    // "session N" makes N pages in a row, "page NAME FILTER" makes one.
    final modeFile = File('${dir.path}/mode.txt');
    if (modeFile.existsSync()) {
      final parts = modeFile.readAsStringSync().trim().split(RegExp(r'\s+'));
      final photo =
          '${dir.path}/corpus/${parts[0] == 'page' ? parts[1] : '01_easy'}.jpg';
      final filter = RenderFilter.values.firstWhere(
        (f) => f.name == (parts[0] == 'page' ? parts[2] : 'blackWhite'),
      );
      final d = await const DartPageDetector().detect(
        await decoder.decode(photo, width: 480, height: 640),
      );
      if (d == null) {
        _say('MODE no page found in $photo');
        return;
      }
      final count = parts[0] == 'session' ? int.parse(parts[1]) : 1;
      final rssStart = ProcessInfo.currentRss;
      final sw = Stopwatch()..start();
      for (var i = 0; i < count; i++) {
        final out = '${outDir.path}/mode_$i.jpg';
        final page = await processor.renderPage(
          sourcePath: photo,
          parameters: RenderParameters(corners: d.corners, filter: filter),
          outputPath: out,
        );
        if (count == 1) {
          _say(
            'MODE page ${page.width}x${page.height}: decode ${page.decode.inMilliseconds} warp ${page.warp.inMilliseconds} filter ${page.filter.inMilliseconds} encode ${page.encode.inMilliseconds} ms',
          );
        }
        File(out).deleteSync();
      }
      _say(
        'MODE ${parts.join(' ')}: $count pages in ${sw.elapsedMilliseconds} ms, '
        'rss ${_mb(rssStart)} -> ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB',
      );
      return;
    }

    // --- 1. EXIF orientation on this engine
    try {
      final tiny = img.Image(width: 40, height: 20);
      for (var y = 0; y < 20; y++) {
        for (var x = 0; x < 40; x++) {
          tiny.setPixelRgb(x, y, x < 20 ? 230 : 20, 20, x < 20 ? 20 : 230);
        }
      }
      final jpeg = Uint8List.fromList(img.encodeJpg(tiny, quality: 95));
      final results = <String>[];
      for (final o in const [1, 3, 6, 8]) {
        final f = File('${outDir.path}/exif_$o.jpg')
          ..writeAsBytesSync(jpegWithExifOrientation(jpeg, o));
        final frame = await decoder.decode(f.path);
        String at(int x, int y) {
          final i = (y * frame.width + x) * 4;
          return frame.rgba[i] > 150 ? 'R' : 'B';
        }

        results.add(
          'o$o ${frame.width}x${frame.height} ${at(2, 2)}${at(frame.width - 3, 2)}${at(2, frame.height - 3)}${at(frame.width - 3, frame.height - 3)}',
        );
        f.deleteSync();
      }
      _say(
        'EXIF ${results.join(' | ')} (expected o1 40x20 RBRB, o3 40x20 BRBR, o6 20x40 RRBB, o8 20x40 BBRR)',
      );
    } catch (e) {
      _say('EXIF FAILED $e');
    }

    // --- 2. page finding on the corpus, at several sizes
    final detections = <String, PageDetection?>{};
    for (final long in const [640, 480, 360, 270]) {
      var correct = 0,
          rejectedNonPages = 0,
          missed = 0,
          wrong = 0,
          falsePositives = 0;
      final times = <double>[];
      final errs = <double>[];
      for (final name in names) {
        final t = truth[name] as Map<String, dynamic>;
        final gt = (t['corners'] as List)
            .cast<num>()
            .map((e) => e.toDouble())
            .toList();
        final fw = (t['w'] as num).toInt(), fh = (t['h'] as num).toInt();
        final s = long / math.max(fw, fh);
        final frame = await decoder.decode(
          '${dir.path}/corpus/$name.jpg',
          width: (fw * s).round(),
          height: (fh * s).round(),
        );
        final d = await const DartPageDetector().detect(frame);
        if (long == 640) detections[name] = d;
        times.add(d == null ? 0 : d.elapsed.inMicroseconds / 1000);
        final accepted = d != null && d.isConfident;
        if (gt.isEmpty) {
          accepted ? falsePositives++ : rejectedNonPages++;
          continue;
        }
        if (!accepted) {
          missed++;
          continue;
        }
        final truthQuad = Quad.fromList([
          for (var i = 0; i < 8; i += 2) ...[gt[i] / fw, gt[i + 1] / fh],
        ]);
        final e = _cornerError(d.corners, truthQuad, fw, fh);
        final o = _iou(d.corners, truthQuad);
        errs.add(e);
        if (e <= 0.015 && o >= 0.95) {
          correct++;
        } else {
          wrong++;
        }
      }
      times.sort();
      _say(
        'DETECT ${long}px: documents correct $correct, confident-but-wrong $wrong, missed $missed; '
        'no-page pictures rejected $rejectedNonPages, accepted $falsePositives; '
        'corner error median ${errs.isEmpty ? '-' : (100 * (errs..sort())[errs.length ~/ 2]).toStringAsFixed(2)}% '
        'worst ${errs.isEmpty ? '-' : (100 * errs.last).toStringAsFixed(2)}%; '
        'detect ms median ${times[times.length ~/ 2].toStringAsFixed(1)} max ${times.last.toStringAsFixed(1)}',
      );
    }

    // --- 3. making pages: every filter on every accepted page, 200 dpi
    var rows = 0;
    final totals = <String, List<int>>{};
    for (final name in names) {
      final d = detections[name];
      if (d == null || !d.isConfident) continue;
      final source = '${dir.path}/corpus/$name.jpg';
      for (final filter in RenderFilter.values) {
        final out = '${outDir.path}/${name}_${filter.name}.jpg';
        final rss0 = ProcessInfo.currentRss;
        final sw = Stopwatch()..start();
        final page = await processor.renderPage(
          sourcePath: source,
          parameters: RenderParameters(corners: d.corners, filter: filter),
          outputPath: out,
        );
        final wall = sw.elapsedMilliseconds;
        (totals[filter.name] ??= []).add(wall);
        rows++;
        _say(
          'PAGE $name ${filter.name}: ${page.width}x${page.height} px, ${(page.bytes / 1024).round()} KB; '
          'decode ${page.decode.inMilliseconds} ms, warp ${page.warp.inMilliseconds} ms, '
          'filter ${page.filter.inMilliseconds} ms, encode ${page.encode.inMilliseconds} ms; '
          'wall $wall ms; rss ${_mb(rss0)} -> ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB',
        );
        // Keep only a few pictures on the phone to look at.
        if (name != '01_easy' &&
            name != '05_perspective' &&
            name != '12_receipt') {
          File(out).deleteSync();
        }
      }
    }
    _say(
      'PAGE SUMMARY (wall ms, median over $rows pages): ${totals.map((k, v) => MapEntry(k, (v..sort())[v.length ~/ 2]))}',
    );

    // --- 4. the editor's interactive preview
    final dd = detections['01_easy'];
    if (dd != null) {
      final sw = Stopwatch()..start();
      final proxy = await processor.openProxy('${dir.path}/corpus/01_easy.jpg');
      _say(
        'PROXY opened ${proxy.frame.width}x${proxy.frame.height} in ${sw.elapsedMilliseconds} ms',
      );
      for (final filter in RenderFilter.values) {
        final times = <int>[];
        PreviewImage? p;
        for (var i = 0; i < 5; i++) {
          sw
            ..reset()
            ..start();
          p = await processor.renderPreview(
            proxy,
            RenderParameters(corners: dd.corners, filter: filter),
          );
          times.add(sw.elapsedMilliseconds);
        }
        times.sort();
        _say(
          'PREVIEW ${filter.name}: ${p!.width}x${p.height} px, median ${times[2]} ms, max ${times.last} ms',
        );
      }
    }

    // --- 5. one page at 300 dpi
    if (dd != null) {
      final out = '${outDir.path}/01_easy_300dpi.jpg';
      final sw = Stopwatch()..start();
      final page = await processor.renderPage(
        sourcePath: '${dir.path}/corpus/01_easy.jpg',
        parameters: RenderParameters(
          corners: dd.corners,
          filter: RenderFilter.color,
        ),
        outputPath: out,
        longSide: 3508,
      );
      _say(
        'PAGE 300dpi 01_easy color: ${page.width}x${page.height} px, ${(page.bytes / 1024).round()} KB; '
        'decode ${page.decode.inMilliseconds} warp ${page.warp.inMilliseconds} filter ${page.filter.inMilliseconds} '
        'encode ${page.encode.inMilliseconds} ms; wall ${sw.elapsedMilliseconds} ms; peak ${_mb(ProcessInfo.maxRss)} MB',
      );
    }

    // --- 6. a session: 20 pages in a row, memory must stay flat
    if (dd != null) {
      final rssStart = ProcessInfo.currentRss;
      final sw = Stopwatch()..start();
      for (var i = 0; i < 20; i++) {
        final out = '${outDir.path}/session_$i.jpg';
        await processor.renderPage(
          sourcePath: '${dir.path}/corpus/01_easy.jpg',
          parameters: RenderParameters(
            corners: dd.corners,
            filter: RenderFilter.blackWhite,
          ),
          outputPath: out,
        );
        File(out).deleteSync();
      }
      _say(
        'SESSION 20 pages (black and white, 200 dpi): ${sw.elapsedMilliseconds} ms in all, '
        'rss ${_mb(rssStart)} -> ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB',
      );
    }
    _say(
      'DONE rss ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB',
    );
  }

  static double _cornerError(Quad a, Quad b, int w, int h) {
    final pa = a.inPixels(w, h), pb = b.inPixels(w, h);
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      s += distance(pa[i], pb[i]);
    }
    return (s / 4) / math.sqrt(w * w + h * h);
  }

  static double _iou(Quad a, Quad b) {
    final inter = _overlap(a.points, b.points);
    final union = a.area + b.area - inter;
    return union <= 0 ? 0 : inter / union;
  }

  static double _overlap(List<Pt> subject, List<Pt> clip) {
    var out = [...subject];
    var area2 = 0.0;
    for (var i = 0; i < clip.length; i++) {
      final a = clip[i], b = clip[(i + 1) % clip.length];
      area2 += a.$1 * b.$2 - b.$1 * a.$2;
    }
    final c = area2 < 0 ? clip.reversed.toList() : clip;
    for (var i = 0; i < c.length && out.isNotEmpty; i++) {
      final a = c[i], b = c[(i + 1) % c.length];
      final input = out;
      out = [];
      bool inside(Pt p) =>
          (b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1) >= 0;
      Pt cross(Pt p, Pt q) {
        final dx1 = q.$1 - p.$1,
            dy1 = q.$2 - p.$2,
            dx2 = b.$1 - a.$1,
            dy2 = b.$2 - a.$2;
        final t =
            ((a.$1 - p.$1) * dy2 - (a.$2 - p.$2) * dx2) /
            (dx1 * dy2 - dy1 * dx2);
        return (p.$1 + t * dx1, p.$2 + t * dy1);
      }

      for (var j = 0; j < input.length; j++) {
        final cur = input[j],
            prev = input[(j + input.length - 1) % input.length];
        if (inside(cur)) {
          if (!inside(prev)) out.add(cross(prev, cur));
          out.add(cur);
        } else if (inside(prev)) {
          out.add(cross(prev, cur));
        }
      }
    }
    return out.length < 3 ? 0 : polygonArea(out);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('Image engine bench')),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final l in _lines)
              Text(l, style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

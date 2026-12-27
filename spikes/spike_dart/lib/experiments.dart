// Experiments for the production plan (isolated spike, not the app): where the
// time and memory of one page went, and what each candidate fix saves.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'corpus.dart' show decodeFrame;
import 'imaging.dart';
import 'pipeline.dart';

typedef Say = void Function(String line);

/// A page straightened straight into one channel: the luminance of the photo is
/// computed once, then only a third of the bytes are moved for gray and black
/// and white pages.
Uint8List warpGrayFrom(Uint8List gray, int sw, int sh, List<Pt> quad, int ow, int oh) {
  final hm = homography([(0, 0), (ow - 1.0, 0), (ow - 1.0, oh - 1.0), (0, oh - 1.0)], quad);
  final out = Uint8List(ow * oh);
  var o = 0;
  final h0 = hm[0], h1 = hm[1], h2 = hm[2], h3 = hm[3], h4 = hm[4], h5 = hm[5], h6 = hm[6], h7 = hm[7];
  for (var y = 0; y < oh; y++) {
    var xn = h1 * y + h2, yn = h4 * y + h5, wn = h7 * y + 1;
    for (var x = 0; x < ow; x++) {
      final inv = 1 / wn;
      final fx = xn * inv, fy = yn * inv;
      if (fx < 0 || fy < 0 || fx >= sw - 1 || fy >= sh - 1) {
        out[o++] = 255;
      } else {
        final x0 = fx.toInt(), y0 = fy.toInt();
        final ax = fx - x0, ay = fy - y0;
        final i = y0 * sw + x0, j = i + sw;
        out[o++] = (gray[i] * (1 - ax) * (1 - ay) + gray[i + 1] * ax * (1 - ay) + gray[j] * (1 - ax) * ay + gray[j + 1] * ax * ay + 0.5).toInt();
      }
      xn += h0;
      yn += h3;
      wn += h6;
    }
  }
  return out;
}

class ExpArgs {
  ExpArgs(this.rgba, this.w, this.h, this.quad, this.longSide);
  final TransferableTypedData rgba;
  final int w, h;
  final List<double> quad;
  final int longSide;
}

/// One saved page, one filter at a time, as the production code would do it.
Map<String, Object> singleFilterEntry(ExpArgs a) {
  final src = a.rgba.materialize().asUint8List();
  final quad = unflatten(a.quad);
  final (ow, oh) = outputSize(quad, longSide: a.longSide);
  final out = <String, Object>{'out': '${ow}x$oh', 'srcMB': (src.length / 1048576).round()};
  final rss0 = ProcessInfo.currentRss;
  final sw = Stopwatch()..start();
  final gray = rgbaToGray(src, a.w, a.h).p;
  out['lumaMs'] = sw.elapsedMilliseconds;
  for (final filter in const ['color', 'gray', 'bw', 'magic']) {
    sw
      ..reset()
      ..start();
    int tWarp, tFilter, tEnc, bytes;
    late int rssPeak;
    switch (filter) {
      case 'color':
        final rgb = warpRgb(src, a.w, a.h, quad, ow, oh);
        tWarp = sw.elapsedMilliseconds;
        sw.reset();
        tFilter = 0;
        rssPeak = ProcessInfo.currentRss;
        final j = encodeRgb(rgb, ow, oh, 85);
        tEnc = sw.elapsedMilliseconds;
        bytes = j.length;
      case 'gray':
        final g = warpGrayFrom(gray, a.w, a.h, quad, ow, oh);
        tWarp = sw.elapsedMilliseconds;
        sw.reset();
        tFilter = 0;
        rssPeak = ProcessInfo.currentRss;
        final j = encodeGray(g, ow, oh, 85);
        tEnc = sw.elapsedMilliseconds;
        bytes = j.length;
      case 'bw':
        final g = warpGrayFrom(gray, a.w, a.h, quad, ow, oh);
        tWarp = sw.elapsedMilliseconds;
        sw.reset();
        final bw = blackAndWhite(g, ow, oh, radius: max(15, ow ~/ 60));
        tFilter = sw.elapsedMilliseconds;
        sw.reset();
        rssPeak = ProcessInfo.currentRss;
        final j = encodeGray(bw, ow, oh, 85);
        tEnc = sw.elapsedMilliseconds;
        bytes = j.length;
      default:
        final rgb = warpRgb(src, a.w, a.h, quad, ow, oh);
        tWarp = sw.elapsedMilliseconds;
        sw.reset();
        final m = evenLight(rgb, ow, oh);
        tFilter = sw.elapsedMilliseconds;
        sw.reset();
        rssPeak = ProcessInfo.currentRss;
        final j = encodeRgb(m, ow, oh, 85);
        tEnc = sw.elapsedMilliseconds;
        bytes = j.length;
    }
    out[filter] = {'warp': tWarp, 'filter': tFilter, 'encode': tEnc, 'totalMs': tWarp + tFilter + tEnc + (filter == 'color' || filter == 'magic' ? 0 : out['lumaMs'] as int), 'jpegKB': (bytes / 1024).round(), 'rssMB': mb(rssPeak)};
  }
  out['rssBaseMB'] = mb(rss0);
  return out;
}

class PreviewArgs {
  PreviewArgs(this.rgba, this.w, this.h, this.quad, this.longSide);
  final TransferableTypedData rgba;
  final int w, h;
  final List<double> quad;
  final int longSide;
}

/// The editor's interactive preview: no JPEG, the pixels go straight to the
/// screen. Times the straightening (when a corner moves) and each filter (when
/// the filter changes) on a 1,600 px proxy of the photo.
Map<String, Object> previewEntry(PreviewArgs a) {
  final src = a.rgba.materialize().asUint8List();
  final quad = unflatten(a.quad);
  final (ow, oh) = outputSize(quad, longSide: a.longSide);
  final out = <String, Object>{'out': '${ow}x$oh', 'proxy': '${a.w}x${a.h}'};
  final sw = Stopwatch()..start();
  final gray = rgbaToGray(src, a.w, a.h).p;
  out['lumaMs'] = sw.elapsedMilliseconds;
  sw.reset();
  final rgb = warpRgb(src, a.w, a.h, quad, ow, oh);
  out['warpColorMs'] = sw.elapsedMilliseconds;
  sw.reset();
  final g = warpGrayFrom(gray, a.w, a.h, quad, ow, oh);
  out['warpGrayMs'] = sw.elapsedMilliseconds;
  sw.reset();
  final bw = blackAndWhite(g, ow, oh, radius: max(10, ow ~/ 60));
  out['bwMs'] = sw.elapsedMilliseconds;
  sw.reset();
  evenLight(rgb, ow, oh);
  out['evenLightMs'] = sw.elapsedMilliseconds;
  out['bwBytes'] = bw.length;
  return out;
}

/// Page finding at smaller sizes, for the live preview.
Map<String, Object> liveEntry(DetectArgs a) {
  final rgba = a.rgba.materialize().asUint8List();
  final times = <int>[];
  for (var i = 0; i < 5; i++) {
    final sw = Stopwatch()..start();
    detectPage(rgba, a.w, a.h);
    times.add(sw.elapsedMicroseconds);
  }
  times.sort();
  return {'size': '${a.w}x${a.h}', 'medianMs': (times[2] / 1000).toStringAsFixed(1), 'maxMs': (times.last / 1000).toStringAsFixed(1)};
}

/// Can a worker isolate decode a JPEG itself (so the 12 MP bytes are never
/// copied between isolates)? Reports what happened.
Future<String> decodeInWorker(String path) async {
  try {
    final sw = Stopwatch()..start();
    final buffer = await ui.ImmutableBuffer.fromUint8List(await File(path).readAsBytes());
    final desc = await ui.ImageDescriptor.encoded(buffer);
    final codec = await desc.instantiateCodec(targetWidth: 1600);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return 'worker isolate decode works: ${frame.image.width}x${frame.image.height}, ${data!.lengthInBytes ~/ 1048576} MB in ${sw.elapsedMilliseconds} ms';
  } catch (e) {
    return 'worker isolate decode FAILED: ${e.toString().split('\n').first}';
  }
}

Future<void> runExperiments(Say say, Directory dir) async {
  final cdir = Directory('${dir.path}/corpus');
  final truth = jsonDecode(File('${cdir.path}/truth.json').readAsStringSync()) as Map<String, dynamic>;
  say('--- experiments on three pictures; rss at start ${mb(ProcessInfo.currentRss)} MB');
  say('decode in a worker: ${await offloadAsync(decodeInWorker, '${cdir.path}/01_easy.jpg')}');
  for (final name in const ['01_easy', '05_perspective', '12_receipt']) {
    final t = truth[name] as Map<String, dynamic>;
    final bytes = await File('${cdir.path}/$name.jpg').readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final desc = await ui.ImageDescriptor.encoded(buffer);
    final fw = desc.width, fh = desc.height;
    final gt = unflatten((t['corners'] as List).cast<num>().map((e) => e.toDouble()).toList());

    // Page finding at four sizes, from the same photo.
    final sizes = <Object>[];
    for (final long in const [640, 480, 360, 320]) {
      final s = long / max(fw, fh);
      final w = (fw * s).round(), h = (fh * s).round();
      final px = await decodeFrame(desc, width: w, height: h);
      sizes.add(await offload(liveEntry, DetectArgs(TransferableTypedData.fromList([px]), w, h)));
    }
    say('$name live finding: ${jsonEncode(sizes)}');

    // One saved page, one filter at a time (200 dpi, the true corners).
    const outLong = 2339;
    final pageLong = max(max(dist(gt[0], gt[1]), dist(gt[3], gt[2])), max(dist(gt[0], gt[3]), dist(gt[1], gt[2])));
    final ds = min(1.0, outLong / pageLong);
    final dw = (fw * ds).round(), dh = (fh * ds).round();
    var sw = Stopwatch()..start();
    final px = await decodeFrame(desc, width: dw, height: dh);
    final tDecode = sw.elapsedMilliseconds;
    sw.reset();
    final one = await offload(singleFilterEntry, ExpArgs(TransferableTypedData.fromList([px]), dw, dh, [for (final v in flatten(gt)) v * ds], outLong));
    say('$name single filter (decode ${dw}x$dh $tDecode ms, then in the worker): ${jsonEncode(one)}');

    // The interactive preview: a 1,600 px proxy.
    final ps = 1600 / max(fw, fh);
    final pw = (fw * ps).round(), ph = (fh * ps).round();
    sw
      ..reset()
      ..start();
    final proxy = await decodeFrame(desc, width: pw, height: ph);
    final tProxy = sw.elapsedMilliseconds;
    final prev = await offload(previewEntry, PreviewArgs(TransferableTypedData.fromList([proxy]), pw, ph, [for (final v in flatten(gt)) v * ps], 1300));
    say('$name preview (proxy decode ${pw}x$ph $tProxy ms): ${jsonEncode(prev)}');
    desc.dispose();
    buffer.dispose();
    say('rss ${mb(ProcessInfo.currentRss)} MB, peak ${mb(ProcessInfo.maxRss)} MB');
  }
  say('--- done');
}

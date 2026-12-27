// The controlled comparison, pure-Dart side: makes the 12 fixed pictures (once),
// then runs the page finder + straightening + filters on every one of them and
// logs a JSON line per picture. The same pictures and `truth.json` are read by
// the OpenCV spike.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'imaging.dart';
import 'pipeline.dart';
import 'scene.dart';

typedef Say = void Function(String line);

Future<Uint8List> decodeFrame(ui.ImageDescriptor desc, {int? width, int? height}) async {
  final codec = await desc.instantiateCodec(targetWidth: width, targetHeight: height);
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  frame.image.dispose();
  codec.dispose();
  return data!.buffer.asUint8List();
}

const corpusW = 3048, corpusH = 4064;

Future<void> generateCorpus(Say say, Directory dir) async {
  final out = Directory('${dir.path}/corpus')..createSync(recursive: true);
  final truth = <String, Object>{};
  for (var i = 0; i < corpusSpecs.length; i++) {
    final spec = corpusSpecs[i];
    final sw = Stopwatch()..start();
    final scene = await makeSpecScene(corpusW, corpusH, spec, i + 1);
    final jpg = await offload(encodeRgbaEntry, EncodeArgs(TransferableTypedData.fromList([scene.rgba]), corpusW, corpusH, 92));
    File('${out.path}/${spec.name}.jpg').writeAsBytesSync(jpg);
    final flat = await renderFlat(spec, i + 1);
    File('${out.path}/${spec.name}.flat').writeAsBytesSync(flat.p);
    truth[spec.name] = {
      'corners': flatten(scene.truth),
      'aspect': spec.aspect,
      'flatW': flat.w,
      'flatH': flat.h,
      'w': corpusW,
      'h': corpusH,
    };
    say('${spec.name}: ${(jpg.length / 1048576).toStringAsFixed(1)} MB JPEG, ${scene.truth.isEmpty ? 'no page' : 'page corners known'}, ${sw.elapsedMilliseconds} ms');
  }
  File('${out.path}/truth.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(truth));
  say('corpus written to ${out.path}');
}

const _outLong = 2339; // a 200 dpi A4, the size a page is saved at in these tests

Future<void> runCorpus(Say say, Directory dir) async {
  final cdir = Directory('${dir.path}/corpus');
  final truthFile = File('${cdir.path}/truth.json');
  if (!truthFile.existsSync()) {
    say('no corpus: run "Make corpus" first');
    return;
  }
  final truth = jsonDecode(truthFile.readAsStringSync()) as Map<String, dynamic>;
  final outDir = Directory('${dir.path}/out_dart')..createSync(recursive: true);
  final names = truth.keys.toList()..sort();
  say('--- pure Dart, ${names.length} pictures, rss at start ${mb(ProcessInfo.currentRss)} MB');
  for (final name in names) {
    final t = truth[name] as Map<String, dynamic>;
    final gt = (t['corners'] as List).cast<num>().map((e) => e.toDouble()).toList();
    final hasPage = gt.isNotEmpty;
    final bytes = await File('${cdir.path}/$name.jpg').readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final desc = await ui.ImageDescriptor.encoded(buffer);
    final fw = desc.width, fh = desc.height;
    final r = <String, Object?>{'name': name, 'page': hasPage, 'w': fw, 'h': fh};

    // 1. finding the page, on a 640 px copy
    final sw = Stopwatch()..start();
    final scale = 640 / max(fw, fh);
    final sw0 = (fw * scale).round(), sh0 = (fh * scale).round();
    final small = await decodeFrame(desc, width: sw0, height: sh0);
    r['smallDecodeMs'] = sw.elapsedMilliseconds;
    final overlaySrc = Uint8List.fromList(small);
    final det = await offload(detectEntry, DetectArgs(TransferableTypedData.fromList([small]), sw0, sh0));
    r['detectMs'] = double.parse((det.totalUs / 1000).toStringAsFixed(1));
    r['stagesMs'] = det.stageUs.map((k, v) => MapEntry(k, double.parse((v / 1000).toStringAsFixed(1))));
    final found = det.corners != null;
    r['found'] = found;
    r['confident'] = det.confident;
    r['method'] = det.method;
    r['support'] = double.parse(det.support.toStringAsFixed(2));
    r['minSide'] = double.parse(det.minSide.toStringAsFixed(2));
    final up = 1 / scale;
    List<Pt>? quadFull;
    if (found) quadFull = [for (final p in unflatten(det.corners!)) (p.$1 * up, p.$2 * up)];
    final accepted = found && det.confident;

    // 2. judging it
    String verdict;
    if (!hasPage) {
      verdict = accepted ? 'FALSE POSITIVE' : 'correctly rejected';
    } else if (!accepted) {
      verdict = 'MISSED';
    } else {
      final err = cornerError(quadFull!, unflatten(gt), fw, fh);
      final o = iou(quadFull, unflatten(gt));
      r['cornerErrPct'] = double.parse((100 * err).toStringAsFixed(2));
      r['iou'] = double.parse(o.toStringAsFixed(3));
      verdict = (err <= 0.015 && o >= 0.95) ? 'correct' : 'inexact';
    }
    r['verdict'] = verdict;

    // 3. the picture with what was found drawn on it
    final ov = await offload(
      overlayEntry,
      OverlayArgs(TransferableTypedData.fromList([overlaySrc]), sw0, sh0, found ? det.corners : null, hasPage ? [for (final v in gt) v * scale] : null),
    );
    File('${outDir.path}/${name}_overlay.jpg').writeAsBytesSync(ov);

    // 4. straightening and the filters, when a page was accepted
    if (accepted) {
      final pageLong = max(max(dist(quadFull![0], quadFull[1]), dist(quadFull[3], quadFull[2])), max(dist(quadFull[0], quadFull[3]), dist(quadFull[1], quadFull[2])));
      final ds = min(1.0, _outLong / pageLong);
      final dw = (fw * ds).round(), dh = (fh * ds).round();
      sw.reset();
      final px = await decodeFrame(desc, width: dw, height: dh);
      r['pageDecodeMs'] = sw.elapsedMilliseconds;
      r['pageDecodePx'] = '${dw}x$dh';
      final flat = File('${cdir.path}/$name.flat');
      final page = await offload(
        pageEntry,
        PageArgs(
          rgba: TransferableTypedData.fromList([px]),
          w: dw,
          h: dh,
          quad: [for (final v in flatten(quadFull)) v * ds],
          longSide: _outLong,
          keepFiles: true,
          truth: hasPage ? [for (final v in gt) v * ds] : null,
          flat: hasPage && flat.existsSync() ? flat.readAsBytesSync() : null,
          flatW: (t['flatW'] as num).toInt(),
          flatH: (t['flatH'] as num).toInt(),
        ),
      );
      r['pageMs'] = page.ms;
      r['out'] = '${page.outW}x${page.outH}';
      final trueAspect = (t['aspect'] as num).toDouble();
      if (hasPage) {
        final outAspect = page.outH / page.outW;
        r['aspectErrPct'] = double.parse((100 * (outAspect - trueAspect).abs() / trueAspect).toStringAsFixed(1));
        r['flatMae'] = double.parse(page.mae.toStringAsFixed(1));
        r['flatMaeTrueCorners'] = double.parse(page.maeTruth.toStringAsFixed(1));
      }
      r['jpegKB'] = page.sizes.map((k, v) => MapEntry(k, (v / 1024).round()));
      r['pageRssMB'] = '${mb(page.rssBefore)}->${mb(page.rssAfter)}';
      File('${outDir.path}/${name}_color.jpg').writeAsBytesSync(page.files['color']!);
      File('${outDir.path}/${name}_bw.jpg').writeAsBytesSync(page.files['bw']!);
      File('${outDir.path}/${name}_even.jpg').writeAsBytesSync(page.files['magic']!);
    }
    r['rssMB'] = mb(ProcessInfo.currentRss);
    r['peakRssMB'] = mb(ProcessInfo.maxRss);
    say('RESULT ${jsonEncode(r)}');
    desc.dispose();
    buffer.dispose();
  }
  say('--- done; process peak rss ${mb(ProcessInfo.maxRss)} MB');
}

Future<void> runReal(Say say, Directory dir) async {
  final inDir = Directory('${dir.path}/real');
  final outDir = Directory('${dir.path}/out_real')..createSync(recursive: true);
  final files = inDir.existsSync() ? (inDir.listSync().whereType<File>().where((f) => f.path.endsWith('.jpg')).toList()..sort((a, b) => a.path.compareTo(b.path))) : <File>[];
  if (files.isEmpty) {
    say('no photos in ${inDir.path}');
    return;
  }
  say('--- ${files.length} real photos');
  for (final f in files) {
    final name = f.uri.pathSegments.last.replaceAll('.jpg', '');
    final total = Stopwatch()..start();
    final buffer = await ui.ImmutableBuffer.fromUint8List(await f.readAsBytes());
    final desc = await ui.ImageDescriptor.encoded(buffer);
    final fw = desc.width, fh = desc.height;
    final scale = 640 / max(fw, fh);
    final sw0 = (fw * scale).round(), sh0 = (fh * scale).round();
    var sw = Stopwatch()..start();
    final small = await decodeFrame(desc, width: sw0, height: sh0);
    final tSmall = sw.elapsedMilliseconds;
    final overlaySrc = Uint8List.fromList(small);
    final det = await offload(detectEntry, DetectArgs(TransferableTypedData.fromList([small]), sw0, sh0));
    final ov = await offload(overlayEntry, OverlayArgs(TransferableTypedData.fromList([overlaySrc]), sw0, sh0, det.corners, null));
    File('${outDir.path}/${name}_overlay.jpg').writeAsBytesSync(ov);
    if (det.corners == null) {
      say('$name: ${fw}x$fh small decode $tSmall ms, detect ${(det.totalUs / 1000).toStringAsFixed(0)} ms: NO PAGE FOUND');
      continue;
    }
    final q = [for (final p in unflatten(det.corners!)) (p.$1 / scale, p.$2 / scale)];
    final pageLong = max(max(dist(q[0], q[1]), dist(q[3], q[2])), max(dist(q[0], q[3]), dist(q[1], q[2])));
    final ds = min(1.0, _outLong / pageLong);
    final dw = (fw * ds).round(), dh = (fh * ds).round();
    sw = Stopwatch()..start();
    final px = await decodeFrame(desc, width: dw, height: dh);
    final tFull = sw.elapsedMilliseconds;
    final page = await offload(
      pageEntry,
      PageArgs(rgba: TransferableTypedData.fromList([px]), w: dw, h: dh, quad: [for (final v in flatten(q)) v * ds], longSide: _outLong, keepFiles: true),
    );
    for (final e in page.files.entries) {
      File('${outDir.path}/${name}_${e.key}.jpg').writeAsBytesSync(e.value);
    }
    say(
      '$name: ${fw}x$fh small decode $tSmall ms, detect ${(det.totalUs / 1000).toStringAsFixed(0)} ms (${det.method}, support ${(100 * det.support).toStringAsFixed(0)}%, weakest side ${(100 * det.minSide).toStringAsFixed(0)}%, ${det.confident ? 'confident' : 'NOT confident'}), '
      'page decode $tFull ms, pipeline ${page.ms}, out ${page.outW}x${page.outH}, total ${total.elapsedMilliseconds} ms, rss ${mb(ProcessInfo.currentRss)} MB',
    );
    desc.dispose();
    buffer.dispose();
  }
}

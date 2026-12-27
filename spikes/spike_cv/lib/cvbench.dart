// The controlled comparison, OpenCV side: the same 12 pictures and truth.json as
// the pure-Dart spike, the same verdict rules, the same output size (200 dpi A4)
// and JPEG quality. Each picture is processed in one background isolate. Throwaway.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:opencv_dart/opencv_dart.dart' as cv;

typedef Pt = (double, double);
typedef Say = void Function(String line);

Future<R> offload<A, R>(R Function(A) fn, A arg) => Isolate.run(() => fn(arg));

String mb(int bytes) => (bytes / 1048576).toStringAsFixed(0);

double dist(Pt a, Pt b) => sqrt((a.$1 - b.$1) * (a.$1 - b.$1) + (a.$2 - b.$2) * (a.$2 - b.$2));

double polygonArea(List<Pt> q) {
  var s = 0.0;
  for (var i = 0; i < q.length; i++) {
    final a = q[i], b = q[(i + 1) % q.length];
    s += a.$1 * b.$2 - b.$1 * a.$2;
  }
  return s.abs() / 2;
}

List<Pt> orderCorners(List<Pt> pts) {
  final bySum = [...pts]..sort((a, b) => (a.$1 + a.$2).compareTo(b.$1 + b.$2));
  final byDiff = [...pts]..sort((a, b) => (a.$2 - a.$1).compareTo(b.$2 - b.$1));
  return [bySum.first, byDiff.first, bySum.last, byDiff.last];
}

List<Pt> unflatten(List v) => [for (var i = 0; i < v.length; i += 2) ((v[i] as num).toDouble(), (v[i + 1] as num).toDouble())];

(int, int) outputSize(List<Pt> q, {int longSide = 3508}) {
  final w = max(dist(q[0], q[1]), dist(q[3], q[2]));
  final h = max(dist(q[0], q[3]), dist(q[1], q[2]));
  final s = min(longSide / max(w, h), 1.0);
  return ((w * s).round(), (h * s).round());
}

double cornerError(List<Pt> a, List<Pt> b, int w, int h) {
  var s = 0.0;
  for (var i = 0; i < 4; i++) {
    s += dist(a[i], b[i]);
  }
  return (s / 4) / sqrt(w * w + h * h);
}

double _overlap(List<Pt> subject, List<Pt> clip) {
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
    bool inside(Pt p) => (b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1) >= 0;
    Pt cross(Pt p, Pt q) {
      final dx1 = q.$1 - p.$1, dy1 = q.$2 - p.$2, dx2 = b.$1 - a.$1, dy2 = b.$2 - a.$2;
      final t = ((a.$1 - p.$1) * dy2 - (a.$2 - p.$2) * dx2) / (dx1 * dy2 - dy1 * dx2);
      return (p.$1 + t * dx1, p.$2 + t * dy1);
    }

    for (var j = 0; j < input.length; j++) {
      final cur = input[j], prev = input[(j + input.length - 1) % input.length];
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

double iou(List<Pt> a, List<Pt> b) {
  final inter = _overlap(a, b);
  final union = polygonArea(a) + polygonArea(b) - inter;
  return union <= 0 ? 0 : inter / union;
}

// ---------------------------------------------------------------- detection

class Found {
  Found(this.quad, this.method, this.support, this.minSide);
  final List<Pt> quad;
  final String method;
  final double support, minSide;

  /// The same fixed rule as the pure-Dart finder.
  bool get confident => support >= 0.55 && minSide >= 0.30;
}

/// How much of the outline of [q] lies on an edge: the share of sample points
/// with an edge pixel within 2 px, over the sides that are inside the picture.
(double, double) _support(Uint8List edges, int w, int h, List<Pt> q) {
  var sum = 0.0, minSide = 1.0, sides = 0;
  for (var s = 0; s < 4; s++) {
    final a = q[s], b = q[(s + 1) % 4];
    final len = dist(a, b);
    final steps = max(1, (len / 3).floor());
    var ok = 0, seen = 0;
    for (var k = 0; k <= steps; k++) {
      final x = a.$1 + (b.$1 - a.$1) * k / steps, y = a.$2 + (b.$2 - a.$2) * k / steps;
      if (x < 2 || y < 2 || x > w - 3 || y > h - 3) continue;
      seen++;
      if (edges[y.round() * w + x.round()] != 0) ok++;
    }
    if (seen < 8) continue;
    final f = ok / seen;
    sum += f;
    sides++;
    if (f < minSide) minSide = f;
  }
  return sides == 0 ? (0, 0) : (sum / sides, minSide);
}

/// Canny and Otsu on a 640 px picture, contours, a polygon with four corners;
/// the biggest believable one wins.
Found? detect(cv.Mat bgr) {
  final w = bgr.cols, h = bgr.rows;
  final imageArea = (w * h).toDouble();
  final gray = cv.cvtColor(bgr, cv.COLOR_BGR2GRAY);
  final blur = cv.gaussianBlur(gray, (5, 5), 0);
  final mean = cv.mean(blur).val1;
  final edges = cv.canny(blur, 0.66 * mean, 1.33 * mean);
  final k3 = cv.getStructuringElement(cv.MORPH_RECT, (3, 3));
  final k5 = cv.getStructuringElement(cv.MORPH_RECT, (5, 5));
  final dil = cv.dilate(edges, k3);
  final near = cv.dilate(edges, k5); // for judging the outline
  final nearBytes = Uint8List.fromList(near.data);

  final cands = <(List<Pt>, String, double)>[];
  void consider(cv.Mat mask, String method) {
    final (contours, _) = cv.findContours(mask, cv.RETR_LIST, cv.CHAIN_APPROX_SIMPLE);
    for (var i = 0; i < contours.length; i++) {
      final c = contours[i];
      final area = cv.contourArea(c);
      if (area < imageArea * 0.12) continue;
      final peri = cv.arcLength(c, true);
      List<Pt>? quad;
      var tag = method;
      for (final eps in const [0.02, 0.03, 0.04]) {
        final approx = cv.approxPolyDP(c, eps * peri, true);
        if (approx.length == 4) {
          quad = [for (final p in approx.toList()) (p.x.toDouble(), p.y.toDouble())];
          break;
        }
      }
      if (quad == null) {
        final box = cv.boxPoints(cv.minAreaRect(c)).toList();
        quad = [for (final p in box) (p.x.toDouble(), p.y.toDouble())];
        tag = '$method+rect';
      }
      final ordered = orderCorners(quad);
      final qa = polygonArea(ordered);
      if (qa < imageArea * 0.12) continue;
      cands.add((ordered, tag, qa));
    }
  }

  consider(dil, 'canny');
  final (_, otsu) = cv.threshold(blur, 0, 255, cv.THRESH_BINARY | cv.THRESH_OTSU);
  final k9 = cv.getStructuringElement(cv.MORPH_RECT, (9, 9));
  final closed = cv.morphologyEx(otsu, cv.MORPH_CLOSE, k9);
  consider(closed, 'otsu');
  // The inverse, for a page darker than what is under it.
  final inv = cv.bitwiseNOT(closed);
  consider(inv, 'otsu-inv');

  Found? best;
  var bestScore = -1.0;
  for (final c in cands) {
    final (support, minSide) = _support(nearBytes, w, h, c.$1);
    final score = (0.6 * support + 0.4 * minSide) * pow(c.$3 / imageArea, 0.35);
    if (score > bestScore) {
      bestScore = score;
      best = Found(c.$1, c.$2, support, minSide);
    }
  }
  for (final m in [gray, blur, edges, k3, k5, dil, near, otsu, k9, closed, inv]) {
    m.dispose();
  }
  return best;
}

// --------------------------------------------------------------------- a page

Uint8List _jpg(cv.Mat m, int q) {
  final (_, b) = cv.imencode('.jpg', m, params: cv.VecI32.fromList([cv.IMWRITE_JPEG_QUALITY, q]));
  return b;
}

cv.Mat _rectify(cv.Mat src, List<Pt> q, int w, int h) {
  final from = cv.VecPoint2f.fromList([for (final p in q) cv.Point2f(p.$1, p.$2)]);
  final to = cv.VecPoint2f.fromList([cv.Point2f(0, 0), cv.Point2f(w - 1.0, 0), cv.Point2f(w - 1.0, h - 1.0), cv.Point2f(0, h - 1.0)]);
  final m = cv.getPerspectiveTransform2f(from, to);
  final out = cv.warpPerspective(src, m, (w, h), flags: cv.INTER_LINEAR, borderMode: cv.BORDER_REPLICATE);
  m.dispose();
  return out;
}

double _mae(cv.Mat src, List<Pt> q, Uint8List flat, int fw, int fh) {
  final flatMat = cv.Mat.fromList(fh, fw, cv.MatType.CV_8UC1, flat);
  final w = _rectify(src, q, fw, fh);
  final g = cv.cvtColor(w, cv.COLOR_BGR2GRAY);
  final d = cv.absDiff(g, flatMat);
  final v = cv.mean(d).val1;
  for (final m in [flatMat, w, g, d]) {
    m.dispose();
  }
  return v;
}

class Args {
  Args(this.dir, this.name, this.truthJson, this.outDir, this.outLong);
  final String dir, name, truthJson, outDir;
  final int outLong;
}

String processImage(Args a) {
  final t = jsonDecode(a.truthJson) as Map<String, dynamic>;
  final gt = (t['corners'] as List).cast<num>().map((e) => e.toDouble()).toList();
  final hasPage = gt.isNotEmpty;
  final fw = (t['w'] as num).toInt(), fh = (t['h'] as num).toInt();
  final path = '${a.dir}/${a.name}.jpg';
  final r = <String, Object?>{'name': a.name, 'page': hasPage, 'w': fw, 'h': fh};
  final rss0 = ProcessInfo.currentRss;

  // 1. finding the page, on a 640 px copy
  var sw = Stopwatch()..start();
  final reduced = cv.imread(path, flags: cv.IMREAD_REDUCED_COLOR_4);
  final scale = 640 / max(fw, fh);
  final sW = (fw * scale).round(), sH = (fh * scale).round();
  final small = cv.resize(reduced, (sW, sH), interpolation: cv.INTER_AREA);
  reduced.dispose();
  r['smallDecodeMs'] = sw.elapsedMilliseconds;
  sw.reset();
  final det = detect(small);
  r['detectMs'] = double.parse((sw.elapsedMicroseconds / 1000).toStringAsFixed(1));
  final found = det != null;
  r['found'] = found;
  r['confident'] = det?.confident ?? false;
  r['method'] = det?.method ?? '-';
  r['support'] = double.parse((det?.support ?? 0).toStringAsFixed(2));
  r['minSide'] = double.parse((det?.minSide ?? 0).toStringAsFixed(2));
  final up = 1 / scale;
  final quadFull = det == null ? null : [for (final p in det.quad) (p.$1 * up, p.$2 * up)];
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
  final ov = small.clone();
  void draw(List<Pt> q, cv.Scalar col) {
    for (var s = 0; s < 4; s++) {
      final p = q[s], n = q[(s + 1) % 4];
      cv.line(ov, cv.Point(p.$1.round(), p.$2.round()), cv.Point(n.$1.round(), n.$2.round()), col, thickness: 2);
    }
  }

  if (hasPage) draw([for (final p in unflatten(gt)) (p.$1 * scale, p.$2 * scale)], cv.Scalar(60, 200, 40, 0));
  if (found) draw(det.quad, cv.Scalar(40, 40, 255, 0));
  File('${a.outDir}/${a.name}_overlay.jpg').writeAsBytesSync(_jpg(ov, 85));
  ov.dispose();
  small.dispose();

  // 4. straightening and the filters, when a page was accepted
  if (accepted) {
    final pageLong = max(max(dist(quadFull![0], quadFull[1]), dist(quadFull[3], quadFull[2])), max(dist(quadFull[0], quadFull[3]), dist(quadFull[1], quadFull[2])));
    // JPEG can be decoded at 1/1, 1/2, 1/4 or 1/8: the smallest that keeps the page at its output size.
    var f = 1, flag = cv.IMREAD_COLOR;
    for (final c in [(2, cv.IMREAD_REDUCED_COLOR_2), (4, cv.IMREAD_REDUCED_COLOR_4), (8, cv.IMREAD_REDUCED_COLOR_8)]) {
      if (pageLong / c.$1 >= a.outLong) {
        f = c.$1;
        flag = c.$2;
      }
    }
    sw.reset();
    final src = cv.imread(path, flags: flag);
    r['pageDecodeMs'] = sw.elapsedMilliseconds;
    r['pageDecodePx'] = '${src.cols}x${src.rows}';
    final ds = 1 / f;
    final q = [for (final p in quadFull) (p.$1 * ds, p.$2 * ds)];
    final ms = <String, int>{};
    void lap(String n) {
      ms[n] = sw.elapsedMilliseconds;
      sw.reset();
    }

    sw.reset();
    final (ow, oh) = outputSize(q, longSide: a.outLong);
    final rgb = _rectify(src, q, ow, oh);
    lap('warp');
    final gray = cv.cvtColor(rgb, cv.COLOR_BGR2GRAY);
    lap('gray');
    final radius = max(15, ow ~/ 60);
    final bw = cv.adaptiveThreshold(gray, 255, cv.ADAPTIVE_THRESH_MEAN_C, cv.THRESH_BINARY, 2 * radius + 1, 12);
    lap('bw');
    // Even light: the paper is the light part; divide the picture by a smooth
    // estimate of it (the same idea as the Dart version).
    final tiny = cv.resize(gray, (ow ~/ 8, oh ~/ 8), interpolation: cv.INTER_AREA);
    final kb = cv.getStructuringElement(cv.MORPH_RECT, (11, 11));
    final tallest = cv.dilate(tiny, kb);
    final smooth = cv.gaussianBlur(tallest, (21, 21), 0);
    final bgFull = cv.resize(smooth, (ow, oh), interpolation: cv.INTER_LINEAR);
    final bg3 = cv.cvtColor(bgFull, cv.COLOR_GRAY2BGR);
    final magic = cv.divide(rgb, bg3, scale: 255);
    lap('evenLight');
    final jColor = _jpg(rgb, 85);
    lap('encColor');
    final jGray = _jpg(gray, 85);
    lap('encGray');
    final jBw = _jpg(bw, 85);
    lap('encBw');
    final jMagic = _jpg(magic, 85);
    lap('encMagic');
    if (hasPage) {
      final flat = File('${a.dir}/${a.name}.flat').readAsBytesSync();
      final fW = (t['flatW'] as num).toInt(), fH = (t['flatH'] as num).toInt();
      final mae = _mae(src, q, flat, fW, fH);
      final maeTruth = _mae(src, [for (final p in unflatten(gt)) (p.$1 * ds, p.$2 * ds)], flat, fW, fH);
      final trueAspect = (t['aspect'] as num).toDouble();
      r['aspectErrPct'] = double.parse((100 * ((oh / ow) - trueAspect).abs() / trueAspect).toStringAsFixed(1));
      r['flatMae'] = double.parse(mae.toStringAsFixed(1));
      r['flatMaeTrueCorners'] = double.parse(maeTruth.toStringAsFixed(1));
    }
    r['pageMs'] = ms;
    r['out'] = '${ow}x$oh';
    r['jpegKB'] = {'color': (jColor.length / 1024).round(), 'gray': (jGray.length / 1024).round(), 'bw': (jBw.length / 1024).round(), 'magic': (jMagic.length / 1024).round()};
    File('${a.outDir}/${a.name}_color.jpg').writeAsBytesSync(jColor);
    File('${a.outDir}/${a.name}_bw.jpg').writeAsBytesSync(jBw);
    File('${a.outDir}/${a.name}_even.jpg').writeAsBytesSync(jMagic);
    for (final m in [src, rgb, gray, bw, tiny, kb, tallest, smooth, bgFull, bg3, magic]) {
      m.dispose();
    }
    r['pageRssMB'] = '${mb(rss0)}->${mb(ProcessInfo.currentRss)}';
  }
  r['rssMB'] = mb(ProcessInfo.currentRss);
  r['peakRssMB'] = mb(ProcessInfo.maxRss);
  return jsonEncode(r);
}

Future<void> runCorpus(Say say, Directory dir) async {
  final cdir = Directory('${dir.path}/corpus');
  final truthFile = File('${cdir.path}/truth.json');
  if (!truthFile.existsSync()) {
    say('no corpus in ${cdir.path}');
    return;
  }
  final truth = jsonDecode(truthFile.readAsStringSync()) as Map<String, dynamic>;
  final outDir = Directory('${dir.path}/out_cv')..createSync(recursive: true);
  final names = truth.keys.toList()..sort();
  say('--- OpenCV ${cv.openCvVersion()}, ${names.length} pictures, rss at start ${mb(ProcessInfo.currentRss)} MB');
  for (final name in names) {
    final args = Args(cdir.path, name, jsonEncode(truth[name]), outDir.path, 2339);
    final json = await offload(processImage, args);
    say('RESULT $json');
  }
  say('--- done; main-isolate peak rss ${mb(ProcessInfo.maxRss)} MB');
}

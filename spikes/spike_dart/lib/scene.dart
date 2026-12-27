// Synthetic pages with known corners, drawn with dart:ui (no dependency): the
// reference both page finders are judged against. The 12 fixed scenes of the
// controlled comparison are in [corpusSpecs].
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'imaging.dart';

class Spec {
  const Spec(
    this.name, {
    this.bg = 60,
    this.paper = 244,
    this.aspect = 1.414,
    this.turn = 0.25,
    this.skew = 0.03,
    this.shadow = false,
    this.clutter = false,
    this.light = 0.0,
    this.dark = 0.0,
    this.noise = 5,
    this.tight = false,
    this.second = false,
    this.noPage = false,
    this.objects = false,
    this.grain = 25,
    this.fill = 0.78,
  });

  final String name;
  final int bg; // background brightness
  final int paper; // page brightness
  final double aspect; // page height / width
  final double turn; // largest rotation, radians
  final double skew; // corner jitter as a share of the short side (perspective)
  final bool shadow;
  final bool clutter;
  final double light; // strength of an uneven-light gradient
  final double dark; // overall darkening, for low light
  final double noise;
  final bool tight;
  final bool second; // a second, smaller page next to the first
  final bool noPage; // nothing page-like in the picture
  final bool objects;
  final int grain;
  final double fill; // page height as a share of the picture height
}

/// The controlled set: the same 12 pictures for every page finder.
const corpusSpecs = <Spec>[
  Spec('01_easy', bg: 45, paper: 246, turn: 0.12, skew: 0.02),
  Spec('02_rotated', bg: 130, paper: 238, turn: 0.62, skew: 0.025, fill: 0.62),
  Spec('03_shadow', bg: 140, paper: 238, shadow: true, light: 0.2),
  Spec('04_lowcontrast', bg: 214, paper: 236, light: 0.12),
  Spec('05_perspective', bg: 100, paper: 240, skew: 0.085, turn: 0.2),
  Spec('06_lowlight', bg: 70, paper: 200, dark: 0.45, noise: 12),
  Spec('07_clutter', bg: 165, paper: 232, clutter: true, grain: 90, light: 0.15),
  Spec('08_tight', bg: 90, paper: 240, tight: true),
  Spec('09_two_pages', bg: 110, paper: 240, second: true, fill: 0.74, turn: 0.1),
  Spec('10_not_a_page_wood', bg: 150, noPage: true, grain: 160),
  Spec('11_not_a_page_objects', bg: 175, noPage: true, objects: true, grain: 40),
  Spec('12_receipt', bg: 95, paper: 242, aspect: 2.6, fill: 0.84, turn: 0.18),
];

class Scene {
  Scene(this.w, this.h, this.rgba, this.truth);
  final int w;
  final int h;
  final Uint8List rgba;
  final List<Pt> truth; // tl, tr, br, bl in the pixels of this picture; empty when there is no page
}

/// The page itself, in its own flat coordinates.
void paintPaper(ui.Canvas c, int seed, int tone, int pw, int ph) {
  final r = Random(seed);
  c.drawRect(ui.Rect.fromLTWH(0, 0, pw.toDouble(), ph.toDouble()), ui.Paint()..color = ui.Color.fromARGB(255, tone, tone, tone - 3));
  final ink = ui.Paint()..color = const ui.Color(0xFF2A2A2A);
  final builder = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: pw * 0.075, fontWeight: ui.FontWeight.bold))
    ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF202020)))
    ..addText('INVOICE 2026');
  final p = builder.build()..layout(ui.ParagraphConstraints(width: pw * 0.85));
  c.drawParagraph(p, ui.Offset(pw * 0.07, pw * 0.07));
  var y = pw * 0.22;
  while (y < ph - pw * 0.18) {
    if (r.nextInt(7) == 0) {
      c.drawRect(ui.Rect.fromLTWH(pw * 0.07, y, pw * 0.26, pw * 0.13), ui.Paint()..color = const ui.Color(0xFF7A8FA6));
      y += pw * 0.155;
      continue;
    }
    var x = pw * 0.07;
    final end = pw * (0.62 + r.nextDouble() * 0.28);
    while (x < end) {
      final w = pw * (0.03 + r.nextDouble() * 0.085);
      c.drawRRect(ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(x, y, w, pw * 0.011), ui.Radius.circular(pw * 0.004)), ink);
      x += w + pw * 0.017;
    }
    y += pw * 0.04;
  }
  c.drawRect(
    ui.Rect.fromLTWH(pw * 0.048, ph - pw * 0.17, pw * 0.9, pw * 0.11),
    ui.Paint()
      ..color = const ui.Color(0xFF444444)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = pw * 0.0036,
  );
  c.drawRect(
    ui.Rect.fromLTWH(pw * 0.01, pw * 0.01, pw * 0.98, ph - pw * 0.02),
    ui.Paint()
      ..color = const ui.Color(0xFFCFCFCF)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = pw * 0.0024,
  );
}

const _basePaperW = 840;

/// The flat page a [spec] puts in the picture, for judging the straightening.
Future<Gray> renderFlat(Spec spec, int seed, {int width = 420}) async {
  final pw = _basePaperW, ph = (pw * spec.aspect).round();
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec, ui.Rect.fromLTWH(0, 0, pw.toDouble(), ph.toDouble()));
  paintPaper(c, seed, spec.paper, pw, ph);
  final img = await rec.endRecording().toImage(pw, ph);
  final bytes = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  img.dispose();
  final g = rgbaToGray(bytes.buffer.asUint8List(), pw, ph);
  final f = pw ~/ width;
  return shrinkGray(g, f);
}

Float64List _matrix(Float64List h) =>
    Float64List.fromList([h[0], h[3], 0, h[6], h[1], h[4], 0, h[7], 0, 0, 1, 0, h[2], h[5], 0, 1]);

List<Pt> _placePage(Random r, int w, int h, Spec s, {double scale = 1, double dx = 0, double dy = 0, double? aspect}) {
  final asp = aspect ?? s.aspect;
  var ph = h * s.fill * scale;
  var pw = ph / asp;
  if (pw > w * 0.92 * scale) {
    pw = w * 0.92 * scale;
    ph = pw * asp;
  }
  final cx = w / 2 + dx + (r.nextDouble() - 0.5) * w * 0.06;
  final cy = h / 2 + dy + (r.nextDouble() - 0.5) * h * 0.05;
  final turn = (r.nextDouble() - 0.5) * 2 * s.turn;
  final base = <Pt>[(-pw / 2, -ph / 2), (pw / 2, -ph / 2), (pw / 2, ph / 2), (-pw / 2, ph / 2)];
  final skew = min(w, h) * s.skew;
  return [
    for (final p in base)
      (
        cx + p.$1 * cos(turn) - p.$2 * sin(turn) + (r.nextDouble() - 0.5) * 2 * skew,
        cy + p.$1 * sin(turn) + p.$2 * cos(turn) + (r.nextDouble() - 0.5) * 2 * skew,
      ),
  ];
}

void _drawPage(ui.Canvas c, List<Pt> quad, int seed, Spec s, int pw, int ph) {
  final hm = homography([(0, 0), (pw.toDouble(), 0), (pw.toDouble(), ph.toDouble()), (0, ph.toDouble())], quad);
  c.save();
  c.transform(_matrix(hm));
  paintPaper(c, seed, s.paper, pw, ph);
  c.restore();
}

Future<Scene> makeSpecScene(int w, int h, Spec s, int seed) async {
  final r = Random(seed * 7919 + s.name.hashCode % 9973);
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec, ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
  c.drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint()..color = ui.Color.fromARGB(255, (s.bg * 0.8).toInt(), (s.bg * 0.9).toInt(), s.bg));
  for (var i = 0; i < s.grain; i++) {
    final t = (s.bg + r.nextInt(46) - 23).clamp(0, 255);
    final y = r.nextInt(h).toDouble();
    c.drawLine(
      ui.Offset(0, y),
      ui.Offset(w.toDouble(), y + r.nextInt(h ~/ 40) - h / 80),
      ui.Paint()
        ..color = ui.Color.fromARGB(255, (t * 0.8).toInt(), (t * 0.9).toInt(), t)
        ..strokeWidth = 2.0 + r.nextInt(max(2, w ~/ 150)),
    );
  }
  if (s.objects) {
    for (var i = 0; i < 7; i++) {
      final col = ui.Color.fromARGB(255, 20 + r.nextInt(150), 20 + r.nextInt(150), 20 + r.nextInt(150));
      final x = r.nextDouble() * w, y = r.nextDouble() * h, sz = w * (0.08 + r.nextDouble() * 0.18);
      if (r.nextBool()) {
        c.drawCircle(ui.Offset(x, y), sz / 2, ui.Paint()..color = col);
      } else {
        c.save();
        c.translate(x, y);
        c.rotate(r.nextDouble() * pi);
        c.drawRect(ui.Rect.fromLTWH(-sz / 2, -sz / 3, sz, sz * 0.66), ui.Paint()..color = col);
        c.restore();
      }
    }
  }

  List<Pt> truth = [];
  final pw = _basePaperW, ph = (_basePaperW * s.aspect).round();
  if (!s.noPage) {
    if (s.second) {
      final small = _placePage(r, w, h, s, scale: 0.52, dx: w * 0.27, dy: h * 0.22, aspect: 1.414);
      // Keep the small page clear of the big one.
      _drawPage(c, small, seed + 5000, s, _basePaperW, (_basePaperW * 1.414).round());
      truth = _placePage(r, w, h, s, scale: 0.86, dx: -w * 0.13, dy: -h * 0.05);
    } else if (s.tight) {
      final mx = w * (0.012 + r.nextDouble() * 0.02), my = h * (0.01 + r.nextDouble() * 0.015);
      double j() => (r.nextDouble() - 0.5) * 2 * min(w, h) * 0.01;
      truth = [(mx + j(), my + j()), (w - mx + j(), my + j()), (w - mx + j(), h - my + j()), (mx + j(), h - my + j())];
    } else {
      truth = _placePage(r, w, h, s);
    }
    _drawPage(c, truth, seed, s, pw, ph);
  }

  if (s.clutter) {
    final x = r.nextBool() ? 0.0 : w * 0.86;
    c.drawRect(ui.Rect.fromLTWH(x, h * 0.2, w * 0.14, h * 0.5), ui.Paint()..color = const ui.Color(0xFF2D3240));
    c.drawLine(
      ui.Offset(w * 0.3, h * 0.05),
      ui.Offset(w * 0.7, h * 0.95),
      ui.Paint()
        ..color = const ui.Color(0xFFC85A1E)
        ..strokeWidth = w * 0.008,
    );
  }
  if (s.shadow) {
    final path = ui.Path()
      ..moveTo(w * 0.45, 0)
      ..lineTo(w.toDouble(), 0)
      ..lineTo(w.toDouble(), h * 0.55)
      ..lineTo(w * 0.36, h * 0.35)
      ..close();
    c.drawPath(
      path,
      ui.Paint()
        ..color = const ui.Color(0x77000000)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, w * 0.02),
    );
  }
  if (s.light > 0) {
    final dir = r.nextDouble() * 2 * pi;
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(w / 2 - cos(dir) * w / 2, h / 2 - sin(dir) * h / 2),
          ui.Offset(w / 2 + cos(dir) * w / 2, h / 2 + sin(dir) * h / 2),
          [const ui.Color(0x00000000), ui.Color.fromARGB((255 * s.light).round(), 0, 0, 0)],
        ),
    );
  }
  if (s.dark > 0) {
    c.drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint()..color = ui.Color.fromARGB((255 * s.dark).round(), 0, 0, 0));
  }
  final img = await rec.endRecording().toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  img.dispose();
  final px = data!.buffer.asUint8List();
  if (s.noise > 0) {
    final nr = Random(seed + 99);
    for (var i = 0; i < w * h * 4; i += 4) {
      final g = (nr.nextDouble() + nr.nextDouble() + nr.nextDouble() - 1.5) * 2 * s.noise;
      for (var k = 0; k < 3; k++) {
        final v = px[i + k] + g;
        px[i + k] = v < 0 ? 0 : (v > 255 ? 255 : v.toInt());
      }
    }
  }
  return Scene(w, h, px, truth);
}

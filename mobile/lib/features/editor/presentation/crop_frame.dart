import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/editor/domain/crop_geometry.dart';
import 'package:material_ui/material_ui.dart';

/// The crop frame over a photo: the part outside dimmed, the outline, a thirds
/// grid, a round handle at each corner and a bar at the middle of each edge. It
/// fills the box of the photo; a corner is dragged to move it, an edge is
/// dragged across to push it.
///
/// While a finger is down, [onDragging] reports the point it holds (as a
/// fraction of the photo) so that a loupe can magnify it; it reports null when
/// the finger lifts. The frame never leaves the photo and never folds
/// ([CropGeometry]).
class CropFrame extends StatefulWidget {
  const CropFrame({
    super.key,
    required this.quad,
    required this.aspect,
    required this.onChanged,
    required this.onDragging,
  });

  final Quad quad;

  /// The photo's width over its height.
  final double aspect;
  final ValueChanged<Quad> onChanged;
  final ValueChanged<Pt?> onDragging;

  /// How far from a handle a touch still takes it, in dp.
  static const double reach = 30;

  @override
  State<CropFrame> createState() => _CropFrameState();
}

class _CropFrameState extends State<CropFrame> {
  int? _handle;
  Pt _lastPointer = (0, 0);
  Pt _grabOffset = (0, 0);

  Pt _toFraction(Offset local, Size size) =>
      (local.dx / size.width, local.dy / size.height);

  void _start(DragStartDetails d, Size size) {
    final at = _toFraction(d.localPosition, size);
    // Reach is measured in the units of the photo's height.
    final reach = CropFrame.reach / size.height;
    final handle = CropGeometry.nearestHandle(
      widget.quad,
      at,
      reach,
      aspect: widget.aspect,
    );
    setState(() => _handle = handle);
    if (handle == null) return;
    _lastPointer = at;
    if (handle < 4) {
      final corner = widget.quad.points[handle];
      // The corner follows the finger without jumping to it.
      _grabOffset = (corner.$1 - at.$1, corner.$2 - at.$2);
    }
    widget.onDragging(handle < 4 ? widget.quad.points[handle] : at);
  }

  void _update(DragUpdateDetails d, Size size) {
    final handle = _handle;
    if (handle == null) return;
    final at = _toFraction(d.localPosition, size);
    final next = handle < 4
        ? CropGeometry.moveCorner(widget.quad, handle, (
            at.$1 + _grabOffset.$1,
            at.$2 + _grabOffset.$2,
          ), aspect: widget.aspect)
        : CropGeometry.moveEdge(widget.quad, handle - 4, (
            at.$1 - _lastPointer.$1,
            at.$2 - _lastPointer.$2,
          ), aspect: widget.aspect);
    _lastPointer = at;
    widget.onChanged(next);
    widget.onDragging(handle < 4 ? next.points[handle] : at);
  }

  void _end() {
    setState(() => _handle = null);
    widget.onDragging(null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) => _start(d, size),
          onPanUpdate: (d) => _update(d, size),
          onPanEnd: (_) => _end(),
          onPanCancel: _end,
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _FramePainter(
                quad: widget.quad,
                active: _handle,
                frame: colors.scannerFrame,
                handleRing: colors.scannerOnChrome,
                dim: colors.scannerScrim,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({
    required this.quad,
    required this.active,
    required this.frame,
    required this.handleRing,
    required this.dim,
  });

  final Quad quad;
  final int? active;
  final Color frame;
  final Color handleRing;
  final Color dim;

  Offset _o(Pt p, Size s) => Offset(p.$1 * s.width, p.$2 * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    final p = [for (final q in quad.points) _o(q, size)];
    final path = Path()..addPolygon(p, true);

    // Dim what is outside the frame.
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addPath(path, Offset.zero);
    canvas.drawPath(outside, Paint()..color = dim.withValues(alpha: 0.55));

    // The thirds grid, along the frame: the lines join the points a third and
    // two thirds along opposite sides, so they follow a page seen at an angle.
    final grid = Paint()
      ..color = handleRing.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    for (final t in const [1 / 3, 2 / 3]) {
      canvas.drawLine(
        Offset.lerp(p[0], p[1], t)!,
        Offset.lerp(p[3], p[2], t)!,
        grid,
      );
      canvas.drawLine(
        Offset.lerp(p[0], p[3], t)!,
        Offset.lerp(p[1], p[2], t)!,
        grid,
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = frame
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    // Edge bars, then corner handles (so a corner is over the bars).
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4];
      final mid = Offset.lerp(a, b, 0.5)!;
      final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
      canvas.save();
      canvas.translate(mid.dx, mid.dy);
      canvas.rotate(angle);
      final isActive = active == 4 + i;
      final bar = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: isActive ? 34 : 26,
          height: isActive ? 8 : 6,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(bar, Paint()..color = handleRing);
      canvas.restore();
    }
    for (var i = 0; i < 4; i++) {
      final radius = active == i ? 15.0 : 11.0;
      canvas.drawCircle(p[i], radius + 2, Paint()..color = handleRing);
      canvas.drawCircle(p[i], radius, Paint()..color = frame);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.quad != quad || old.active != active || old.frame != frame;
}

/// A round magnifier of the photo around [point] (a fraction of the photo): the
/// part under the finger, enlarged, with a cross at its centre, so a corner can
/// be put exactly on the corner of the page.
class CropLoupe extends StatelessWidget {
  const CropLoupe({
    super.key,
    required this.image,
    required this.point,
    required this.displayWidth,
    this.diameter = 120,
    this.zoom = 3,
  });

  final ui.Image? image;

  /// The width, in dp, at which the photo is shown on the screen.
  final double displayWidth;
  final Pt point;
  final double diameter;

  /// How many times larger than the photo's display the loupe shows it.
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return IgnorePointer(
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.scannerChrome,
          border: Border.all(color: colors.scannerOnChrome, width: 3),
        ),
        child: ClipOval(
          child: CustomPaint(
            painter: _LoupePainter(
              image: image,
              point: point,
              zoom: zoom,
              displayWidth: displayWidth,
              cross: colors.scannerFrame,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoupePainter extends CustomPainter {
  _LoupePainter({
    required this.image,
    required this.point,
    required this.zoom,
    required this.displayWidth,
    required this.cross,
  });

  final ui.Image? image;
  final Pt point;
  final double zoom;
  final double displayWidth;
  final Color cross;

  @override
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img != null) {
      // The part of the photo shown: a window of 1/zoom of the loupe's span, in
      // photo pixels, centred on the point.
      final window = size.width / zoom / displayWidth * img.width;
      final cx = point.$1 * img.width, cy = point.$2 * img.height;
      final src = Rect.fromCenter(
        center: Offset(cx, cy),
        width: window,
        height: window,
      );
      canvas.drawImageRect(
        img,
        src,
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    final c = size.center(Offset.zero);
    final line = Paint()
      ..color = cross
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(c.dx - 14, c.dy), Offset(c.dx + 14, c.dy), line);
    canvas.drawLine(Offset(c.dx, c.dy - 14), Offset(c.dx, c.dy + 14), line);
  }

  @override
  bool shouldRepaint(_LoupePainter old) =>
      old.image != image || old.point != point || old.zoom != zoom;
}

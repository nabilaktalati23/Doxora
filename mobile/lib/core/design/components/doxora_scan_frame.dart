import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// What the scan frame says about the page it surrounds.
enum DoxoraScanFrameState {
  /// Looking for a page: a dashed edge and a faint fill.
  searching,

  /// A page is found and held: a solid edge, Amber, and a fill.
  found,

  /// The page is captured: the same frame in green.
  locked,
}

/// The scan frame of the identity, still: four corner brackets, a thin edge
/// and a faint fill around a page, as in the design of the scanner.
///
/// [corners] are the four corners of the page in the coordinates of this
/// widget, clockwise from the top-left (the camera image never mirrors, so
/// neither does the frame, in any reading direction). Without them the frame
/// is the whole box, inset by half a bracket so the stroke is not cut.
///
/// This is only the picture. It does not open the camera, find a page or move;
/// the signature animation and the detection come with the scanner. It is
/// decorative for a screen reader unless [semanticLabel] says what it shows.
class DoxoraScanFrame extends StatelessWidget {
  const DoxoraScanFrame({
    super.key,
    this.state = DoxoraScanFrameState.found,
    this.corners,
    this.semanticLabel,
  });

  final DoxoraScanFrameState state;
  final List<Offset>? corners;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    assert(corners == null || corners!.length == 4, 'A page has four corners.');
    final colors = DoxoraColorsTheme.of(context);
    final color = state == DoxoraScanFrameState.locked
        ? colors.scannerFrameLocked
        : colors.scannerFrame;
    final fill = state == DoxoraScanFrameState.searching
        ? DoxoraStateLayer.scanFillSearching
        : DoxoraStateLayer.scanFillFound;
    final frame = LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final inset = DoxoraSizes.scanBracketStroke / 2;
        final points =
            corners ??
            [
              Offset(inset, inset),
              Offset(size.width - inset, inset),
              Offset(size.width - inset, size.height - inset),
              Offset(inset, size.height - inset),
            ];
        return CustomPaint(
          size: size,
          painter: DoxoraScanFramePainter(
            corners: points,
            color: color,
            fillAlpha: fill,
            dashed: state == DoxoraScanFrameState.searching,
          ),
        );
      },
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: frame)
        : Semantics(label: semanticLabel, image: true, child: frame);
  }
}

/// Paints the frame: the fill, the edge (dashed while searching) and the four
/// brackets, in [color]. The numbers are the tokens `scan*`.
class DoxoraScanFramePainter extends CustomPainter {
  const DoxoraScanFramePainter({
    required this.corners,
    required this.color,
    required this.fillAlpha,
    this.dashed = false,
  });

  final List<Offset> corners;
  final Color color;
  final double fillAlpha;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()..addPolygon(corners, true);
    canvas.drawPath(
      outline,
      Paint()
        ..color = color.withValues(alpha: fillAlpha)
        ..style = PaintingStyle.fill,
    );
    final edge = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = DoxoraSizes.scanEdgeStroke
      ..strokeJoin = StrokeJoin.round;
    if (dashed) {
      for (final metric in outline.computeMetrics()) {
        var at = 0.0;
        while (at < metric.length) {
          final end = at + DoxoraSizes.scanDash;
          canvas.drawPath(
            metric.extractPath(at, end > metric.length ? metric.length : end),
            edge,
          );
          at = end + DoxoraSizes.scanDashGap;
        }
      }
    } else {
      canvas.drawPath(outline, edge);
    }
    final bracket = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = DoxoraSizes.scanBracketStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < 4; i++) {
      final corner = corners[i];
      final along = _toward(corner, corners[(i + 1) % 4]);
      final back = _toward(corner, corners[(i + 3) % 4]);
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx + along.dx, corner.dy + along.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx + back.dx, corner.dy + back.dy),
        bracket,
      );
    }
  }

  /// The bracket arm from [from] toward [to]: the token length, or half of a
  /// side that is shorter than two arms.
  Offset _toward(Offset from, Offset to) {
    final side = to - from;
    final length = side.distance;
    if (length == 0) return Offset.zero;
    final arm = length / 2 < DoxoraSizes.scanBracketLength
        ? length / 2
        : DoxoraSizes.scanBracketLength;
    return side / length * arm;
  }

  @override
  bool shouldRepaint(DoxoraScanFramePainter old) =>
      old.color != color ||
      old.fillAlpha != fillAlpha ||
      old.dashed != dashed ||
      !listEquals(old.corners, corners);
}

/// The four corner brackets that decorate a panel, in the colour of the text
/// on it at 30%: the frame of the scan card on Home. They sit 10 dp in from
/// the corners of the box, with rounded corners; the four are symmetric, so
/// the reading direction changes nothing. Decorative for a screen reader.
class DoxoraCornerBrackets extends StatelessWidget {
  const DoxoraCornerBrackets({super.key, this.color});

  /// The colour of the brackets; by default the text colour of a hero panel at
  /// 30% opacity.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final tint =
        color ??
        colors.brandOnHero.withValues(alpha: DoxoraStateLayer.heroBracketAlpha);
    return ExcludeSemantics(
      child: SizedBox.expand(
        child: CustomPaint(painter: DoxoraCornerBracketsPainter(color: tint)),
      ),
    );
  }
}

class DoxoraCornerBracketsPainter extends CustomPainter {
  const DoxoraCornerBracketsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = DoxoraSizes.heroBracketStroke;
    // The bracket is drawn once, at the top-start corner, with its stroke
    // inside the box as a border is, and turned into the other three.
    final from = DoxoraSizes.heroBracketInset + stroke / 2;
    final arm = DoxoraSizes.heroBracketSize - stroke / 2;
    final radius = DoxoraSizes.heroBracketRadius - stroke / 2;
    final bracket = Path()
      ..moveTo(from, from + arm)
      ..lineTo(from, from + radius)
      ..arcToPoint(Offset(from + radius, from), radius: Radius.circular(radius))
      ..lineTo(from + arm, from);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    for (final (dx, dy) in [
      (1.0, 1.0),
      (-1.0, 1.0),
      (-1.0, -1.0),
      (1.0, -1.0),
    ]) {
      canvas
        ..save()
        ..translate(dx < 0 ? size.width : 0, dy < 0 ? size.height : 0)
        ..scale(dx, dy)
        ..drawPath(bracket, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(DoxoraCornerBracketsPainter old) => old.color != color;
}

import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The loading mark of the app: a Petrol arc that turns, thick at its head and
/// fading to nothing at its tail. It replaces the stock Material spinner, so that
/// waiting looks the same everywhere.
///
/// With reduced motion it does not turn: it is a still arc, as the skeletons are
/// (the screen says what it is waiting for in words). In the tests of whole
/// screens it is still too, so that `pumpAndSettle` can finish.
class DoxoraSpinner extends StatelessWidget {
  const DoxoraSpinner({
    super.key,
    this.size = DoxoraSizes.icon,
    this.strokeWidth = 3,
    this.color,
    this.semanticLabel,
  });

  /// The side of the spinner, in dp.
  final double size;
  final double strokeWidth;

  /// The colour of the arc (the brand colour of the mode by default).
  final Color? color;

  /// What a screen reader says while it turns, if it should say anything.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colour = color ?? DoxoraColorsTheme.of(context).brandPrimary;
    final spinner = SizedBox.square(
      dimension: size,
      child: ExcludeSemantics(
        child: DoxoraLoop(
          period: DoxoraTiming.pulsePeriod,
          rest: 0.12,
          builder: (context, t, _) => CustomPaint(
            painter: _ArcPainter(turn: t, colour: colour, width: strokeWidth),
          ),
        ),
      ),
    );
    if (semanticLabel == null) return spinner;
    return Semantics(label: semanticLabel, liveRegion: true, child: spinner);
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.turn,
    required this.colour,
    required this.width,
  });

  /// 0 to 1: how far round it has turned.
  final double turn;
  final Color colour;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final start = 2 * math.pi * turn - math.pi / 2;
    const sweep = math.pi * 1.5;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: sweep,
        colors: [colour.withValues(alpha: 0), colour],
        transform: GradientRotation(start),
      ).createShader(rect);
    canvas.drawArc(rect, start, sweep, false, paint);
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.turn != turn || old.colour != colour || old.width != width;
}

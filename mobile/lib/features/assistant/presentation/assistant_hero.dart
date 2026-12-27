import 'dart:math' as math;

import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/features/assistant/presentation/assistant_style.dart';
import 'package:material_ui/material_ui.dart';

/// The robot with the fine rings around its stage: the centre of an assistant
/// screen. The rings are quiet while it waits, a small light circles them while
/// it thinks, sparks drift out of them when it succeeds, and they break into
/// dashes in amber when something fails. There is no glow and no sound wave: the
/// character is the thing to look at.
class AssistantHero extends StatelessWidget {
  const AssistantHero({
    super.key,
    required this.mood,
    required this.size,
    this.onTap,
    this.semanticLabel,
    this.semanticHint,
  });

  final RobotMood mood;

  /// The side of the robot's round stage, in dp.
  final double size;

  final VoidCallback? onTap;
  final String? semanticLabel;
  final String? semanticHint;

  /// How much wider than the robot the hero is (room for the rings).
  static const double reach = 1.36;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    return SizedBox.square(
      dimension: size * reach,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: TweenAnimationBuilder<RobotBlend>(
                    tween: RobotBlendTween(end: RobotBlend.of(mood)),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeInOut,
                    builder: (context, blend, _) => DoxoraLoop(
                      period: const Duration(seconds: 9),
                      rest: 0.12,
                      builder: (context, t, _) => CustomPaint(
                        painter: _RingsPainter(
                          t: t,
                          blend: blend,
                          ring: style.dark
                              ? DoxoraPalette.petrol300
                              : DoxoraPalette.petrol700,
                          amber: style.amber,
                          robot: size / 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Hero(
            tag: assistantRobotHeroTag,
            child: AssistantRobot(
              mood: mood,
              size: size,
              onTap: onTap,
              semanticLabel: semanticLabel,
              semanticHint: semanticHint,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({
    required this.t,
    required this.blend,
    required this.ring,
    required this.amber,
    required this.robot,
  });

  /// The loop, 0 to 1 over nine seconds; every motion is a whole number of
  /// turns in it, so it repeats without a jump.
  final double t;
  final RobotBlend blend;
  final Color ring;
  final Color amber;

  /// The radius of the robot's stage.
  final double robot;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final th = blend.thinking;
    final sc = blend.success;
    final er = blend.error;
    final calm = (1 - th - sc - er).clamp(0.0, 1.0);

    // Three fine rings. They breathe a little; amber on success and on error.
    const radii = [1.09, 1.21, 1.33];
    const base = [0.17, 0.11, 0.06];
    final warm = math.max(sc, er);
    for (var i = 0; i < 3; i++) {
      final breathe = math.sin(2 * math.pi * (t * 2 + i * 0.12));
      final colour = Color.lerp(ring, amber, warm * (i == 2 ? 0.5 : 0.85))!;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == 0 ? 1.3 : 1.0
        ..color = colour.withValues(
          alpha: base[i] * (1 + 0.25 * breathe * calm) * (1 + 0.8 * warm),
        );
      final radius = robot * (radii[i] + 0.006 * breathe);
      if (er > 0.5 && i == 1) {
        _dashedCircle(canvas, centre, radius, paint, 14);
      } else {
        canvas.drawCircle(centre, radius, paint);
      }
    }

    // While it thinks, three small lights circle the middle ring.
    if (th > 0) {
      for (var k = 0; k < 3; k++) {
        final angle = 2 * math.pi * (t * 3 + k / 3) - math.pi / 2;
        final at =
            centre + Offset(math.cos(angle), math.sin(angle)) * robot * 1.21;
        final fade = 0.45 + 0.55 * (1 - k / 3);
        canvas.drawCircle(
          at,
          robot * (0.045 - 0.008 * k),
          Paint()..color = ring.withValues(alpha: th * fade * 0.9),
        );
      }
    }

    // On success, amber sparks drift out of the rings and fade.
    if (sc > 0) {
      for (var k = 0; k < 7; k++) {
        final p = (t * 3 + k / 7) % 1.0;
        final angle = 2 * math.pi * k / 7 + 0.5;
        final r = robot * (1.04 + 0.3 * p);
        final at = centre + Offset(math.cos(angle), math.sin(angle)) * r;
        _spark(
          canvas,
          at,
          robot * 0.075 * (1 - p * 0.6),
          amber.withValues(alpha: sc * (1 - p) * 0.95),
        );
      }
    }
  }

  static void _dashedCircle(
    Canvas canvas,
    Offset centre,
    double radius,
    Paint paint,
    int dashes,
  ) {
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final step = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * step, step * 0.55, false, paint);
    }
  }

  static void _spark(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.t != t || old.blend != blend || old.ring != ring;
}

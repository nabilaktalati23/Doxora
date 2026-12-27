import 'dart:math' as math;

import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The tag of the robot's flight: it flies from the card on Home into the
/// assistant screen (and back), the one shared element of the app.
const String assistantRobotHeroTag = 'doxora.assistant.robot';

/// What the robot shows. It is the same character in every mood: only its eyes,
/// mouth, antenna and posture change.
enum RobotMood {
  /// Calm: it breathes, floats a little and blinks.
  idle,

  /// Working on the document or on an answer: the eyes look around and up, the
  /// head tilts, the antenna pulses.
  thinking,

  /// An answer has come: happy eyes and a mouth that moves.
  responding,

  /// The document is ready: happy eyes, a wide smile, a little hop, a bright
  /// antenna and sparks around the head.
  success,

  /// Something failed: worried eyes and a frown, the light turns amber.
  error,
}

/// The assistant: a friendly robot in a round Petrol stage, drawn in code in a
/// 2.5D style (a lit white head with thickness, a navy face, glowing eyes).
/// No picture, sound or package is used.
///
/// A press calls [onTap] (a press feedback is given). With reduced motion
/// (`MediaQuery.disableAnimations`) it does not move, but still shows its mood.
class AssistantRobot extends StatefulWidget {
  const AssistantRobot({
    super.key,
    required this.mood,
    this.size = 220,
    this.onTap,
    this.semanticLabel,
    this.semanticHint,
  });

  final RobotMood mood;

  /// The side of the round stage, in dp.
  final double size;

  final VoidCallback? onTap;
  final String? semanticLabel;
  final String? semanticHint;

  /// Whether the robot keeps moving for ever (it does, in the app). The tests of
  /// whole screens turn it off, because `pumpAndSettle` waits for every animation
  /// to end and a breathing robot never ends; its own tests turn it back on.
  static bool get continuousMotion => DoxoraAmbient.enabled;

  @override
  State<AssistantRobot> createState() => _AssistantRobotState();
}

class _AssistantRobotState extends State<AssistantRobot>
    with SingleTickerProviderStateMixin {
  // One loop of the idle motion; every movement is a whole number of cycles in
  // it, so it repeats without a jump.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !AssistantRobot.continuousMotion) {
      _loop
        ..stop()
        ..value = 0.12;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  RobotBlend get _target => RobotBlend.of(widget.mood);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final stage = TweenAnimationBuilder<RobotBlend>(
      tween: RobotBlendTween(end: _target),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeInOut,
      builder: (context, blend, _) => CustomPaint(
        size: Size.square(widget.size),
        painter: _RobotPainter(loop: _loop, blend: blend),
      ),
    );
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (dark ? DoxoraPalette.petrol300 : DoxoraPalette.petrol700)
                .withValues(alpha: dark ? 0.20 : 0.30),
            blurRadius: widget.size * 0.14,
            offset: Offset(0, widget.size * 0.05),
          ),
        ],
      ),
      child: SizedBox.square(
        dimension: widget.size,
        child: ExcludeSemantics(child: RepaintBoundary(child: stage)),
      ),
    );
    final onTap = widget.onTap;
    return Semantics(
      container: true,
      button: onTap != null,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      onTap: onTap,
      child: onTap == null
          ? decorated
          : DoxoraPressFeedback(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: decorated,
              ),
            ),
    );
  }
}

/// How much of each expression is shown, 0 to 1. It changes smoothly from one
/// mood to the next.
@immutable
class RobotBlend {
  const RobotBlend(
    this.thinking,
    this.responding,
    this.error, [
    this.success = 0,
  ]);

  /// The expression of [mood], fully.
  factory RobotBlend.of(RobotMood mood) => switch (mood) {
    RobotMood.idle => const RobotBlend(0, 0, 0),
    RobotMood.thinking => const RobotBlend(1, 0, 0),
    RobotMood.responding => const RobotBlend(0, 1, 0),
    RobotMood.error => const RobotBlend(0, 0, 1),
    RobotMood.success => const RobotBlend(0, 0, 0, 1),
  };

  final double thinking;
  final double responding;
  final double error;
  final double success;

  static RobotBlend lerp(RobotBlend a, RobotBlend b, double t) => RobotBlend(
    a.thinking + (b.thinking - a.thinking) * t,
    a.responding + (b.responding - a.responding) * t,
    a.error + (b.error - a.error) * t,
    a.success + (b.success - a.success) * t,
  );

  @override
  bool operator ==(Object other) =>
      other is RobotBlend &&
      other.thinking == thinking &&
      other.responding == responding &&
      other.error == error &&
      other.success == success;

  @override
  int get hashCode => Object.hash(thinking, responding, error, success);
}

/// Tweens from one [RobotBlend] to the next.
class RobotBlendTween extends Tween<RobotBlend> {
  RobotBlendTween({required RobotBlend super.end}) : super(begin: end);

  @override
  RobotBlend lerp(double t) => RobotBlend.lerp(begin ?? end!, end!, t);
}

// The colours of the character. Petrol and white are the brand's; the navy of the
// face plate is the deep blue the identity asks for next to them.
const Color _navyTop = Color(0xFF14324D);
const Color _navyBottom = Color(0xFF08192A);
const Color _amber = Color(0xFFFFB84D);

/// Draws the stage and the robot on a 100 by 100 grid, scaled to the widget.
class _RobotPainter extends CustomPainter {
  _RobotPainter({required this.loop, required this.blend})
    : super(repaint: loop);

  final Animation<double> loop;
  final RobotBlend blend;

  static double _bump(double t, double center, double width) =>
      math.max(0, 1 - (t - center).abs() / width);

  static RRect _rr(double l, double t, double r, double b, double radius) =>
      RRect.fromLTRBR(l, t, r, b, Radius.circular(radius));

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.scale(s / 100);

    final t = loop.value;
    final th = blend.thinking;
    final re = blend.responding;
    final er = blend.error;
    final sc = blend.success;
    // Happy eyes are shared by answering and by success.
    final happy = math.max(re, sc);
    final idle = (1 - th - re - er - sc).clamp(0.0, 1.0);

    final breathe = math.sin(2 * math.pi * t * 2);
    final slow = math.sin(2 * math.pi * t);

    // --- the stage -----------------------------------------------------
    final circle = Rect.fromCircle(center: const Offset(50, 50), radius: 50);
    canvas.save();
    canvas.clipPath(Path()..addOval(circle));
    canvas.drawRect(
      circle,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.5),
          radius: 1.15,
          colors: [
            Color(0xFF3AA2AB),
            DoxoraPalette.petrol700,
            DoxoraPalette.petrol900,
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(circle),
    );
    // A soft floor light under the robot.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 86), width: 70, height: 16),
      Paint()
        ..color = DoxoraPalette.petrol300.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    // Two fine rings, like the lens of a camera.
    canvas.drawCircle(
      const Offset(50, 50),
      48.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.20),
    );
    canvas.drawCircle(
      const Offset(50, 50),
      44.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = Colors.white.withValues(alpha: 0.08),
    );
    canvas.restore();

    // --- the robot -----------------------------------------------------
    // It floats and breathes about the point where it stands.
    final float =
        -1.1 * slow -
        1.3 * re * (math.sin(2 * math.pi * t * 5)).abs() -
        1.9 * sc * (math.sin(2 * math.pi * t * 4)).abs();
    canvas.save();
    canvas.translate(0, float);

    // The shadow it casts on the floor.
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(50, 85.5),
        width: 36 - 2.0 * float,
        height: 5,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
    );

    canvas.save();
    canvas.translate(50, 84);
    canvas.scale(1 + 0.010 * breathe, 1 + 0.016 * breathe);
    canvas.translate(-50, -84);

    // Torso, a white shell with a Petrol collar and a light on the chest.
    final torso = _rr(35.5, 66, 64.5, 85, 9);
    canvas.drawRRect(
      torso,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFD3E2E5)],
        ).createShader(torso.outerRect),
    );
    canvas.drawRRect(
      _rr(35.5, 66, 64.5, 70.5, 3),
      Paint()..color = DoxoraPalette.petrol800,
    );
    final chest = 0.55 + 0.35 * math.sin(2 * math.pi * t * 2 + 1.0);
    final chestColor = Color.lerp(
      DoxoraPalette.petrol300,
      _amber,
      math.max(er, sc),
    )!;
    canvas.drawCircle(
      const Offset(50, 77.5),
      4.2,
      Paint()
        ..color = chestColor.withValues(alpha: 0.35 * chest)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
    );
    canvas.drawCircle(const Offset(50, 77.5), 1.9, Paint()..color = chestColor);
    canvas.drawCircle(
      const Offset(49.4, 76.9),
      0.7,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    // The head, with its own tilt: a sway while thinking, a shake when worried.
    final tilt =
        0.04 * slow * th +
        0.05 * math.sin(2 * math.pi * t * 3) * er +
        0.03 * math.sin(2 * math.pi * t * 4) * sc;
    canvas.save();
    canvas.translate(50, 66);
    canvas.rotate(tilt);
    canvas.translate(-50, -66);

    // Ears.
    for (final x in [22.2, 77.8]) {
      canvas.drawCircle(
        Offset(x, 45.5),
        5,
        Paint()..color = DoxoraPalette.petrol800,
      );
      canvas.drawCircle(
        Offset(x, 44.8),
        3.4,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.4, -0.5),
            colors: [DoxoraPalette.petrol300, DoxoraPalette.petrol700],
          ).createShader(Rect.fromCircle(center: Offset(x, 44.8), radius: 3.4)),
      );
    }

    // The antenna: a stem and a glowing bulb.
    canvas.drawRRect(
      _rr(49.2, 14, 50.8, 25, 0.8),
      Paint()..color = const Color(0xFFC3D5D8),
    );
    final pulse = er > 0.5
        ? 0.45 + 0.1 * math.sin(2 * math.pi * t * 3)
        : th > 0.5
        ? 0.5 + 0.5 * math.sin(2 * math.pi * t * 6)
        : re > 0.5
        ? 0.8 + 0.2 * math.sin(2 * math.pi * t * 10)
        : sc > 0.5
        ? 0.85 + 0.15 * math.sin(2 * math.pi * t * 4)
        : 0.55 + 0.25 * math.sin(2 * math.pi * t * 2);
    final bulb = Color.lerp(
      Color.lerp(DoxoraPalette.petrol300, Colors.white, re * 0.55)!,
      _amber,
      math.max(er, sc),
    )!;
    canvas.drawCircle(
      const Offset(50, 12.2),
      6.2,
      Paint()
        ..color = bulb.withValues(alpha: 0.42 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2),
    );
    canvas.drawCircle(
      const Offset(50, 12.2),
      3.3,
      Paint()
        ..shader =
            RadialGradient(
              center: const Alignment(-0.4, -0.5),
              colors: [Colors.white, bulb],
            ).createShader(
              Rect.fromCircle(center: const Offset(50, 12.2), radius: 3.3),
            ),
    );

    // The head: a thick, lit, rounded shell.
    final under = _rr(23.5, 26.6, 76.5, 67.6, 17);
    canvas.drawRRect(under, Paint()..color = const Color(0xFF9FB8BD));
    final head = _rr(23.5, 24, 76.5, 65, 17);
    canvas.drawRRect(
      head,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFDDEAEC)],
        ).createShader(head.outerRect),
    );
    canvas.drawRRect(
      head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = Colors.white.withValues(alpha: 0.9),
    );
    // A glossy light across the top-left of the shell.
    canvas.drawPath(
      Path()
        ..moveTo(30, 36)
        ..quadraticBezierTo(31, 28.5, 40, 27.6)
        ..quadraticBezierTo(34, 29.6, 33.4, 36.5)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );

    // The face plate.
    final face = _rr(29, 30, 71, 59.6, 11);
    canvas.drawRRect(
      face,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_navyTop, _navyBottom],
        ).createShader(face.outerRect),
    );
    canvas.drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = DoxoraPalette.petrol300.withValues(alpha: 0.30),
    );
    // The reflection on the glass.
    canvas.drawPath(
      Path()
        ..moveTo(32.5, 38)
        ..quadraticBezierTo(33.5, 33.2, 40, 32.4)
        ..quadraticBezierTo(36, 34.4, 35.4, 38.6)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.13),
    );

    // The eyes.
    final blink =
        1 - 0.92 * math.max(_bump(t, 0.315, 0.018), _bump(t, 0.797, 0.018));
    final gazeX = 0.5 * slow * idle + 2.0 * math.sin(2 * math.pi * t) * th;
    final gazeY = -2.2 * th + 0.2 * breathe * idle;
    final eyeColor = Color.lerp(
      Color.lerp(DoxoraPalette.petrol300, Colors.white, 0.25)!,
      _amber,
      er,
    )!;
    for (final side in [-1.0, 1.0]) {
      final cx = 50 + side * 8.6 + gazeX;
      final cy = 42.8 + gazeY;
      final height = 9.6 * blink * (1 - 0.16 * th) * (1 - 0.2 * er);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(-side * 0.32 * er);
      final eye = _rr(-3.1, -height / 2, 3.1, height / 2, 3.1);
      final open = (1 - happy).clamp(0.0, 1.0);
      if (open > 0) {
        canvas.drawRRect(
          eye.inflate(1.2),
          Paint()
            ..color = eyeColor.withValues(alpha: 0.42 * open)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
        );
        canvas.drawRRect(
          eye,
          Paint()..color = eyeColor.withValues(alpha: open),
        );
        canvas.drawCircle(
          Offset(-0.8, -height * 0.18),
          0.95,
          Paint()..color = Colors.white.withValues(alpha: 0.9 * open),
        );
      }
      if (happy > 0) {
        // Happy eyes: arcs, like a smile turned up.
        final arc = Path()
          ..moveTo(-3.6, 1.6)
          ..quadraticBezierTo(0, -4.6, 3.6, 1.6);
        canvas.drawPath(
          arc,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.0
            ..color = eyeColor.withValues(alpha: happy),
        );
      }
      canvas.restore();
    }

    // Cheeks.
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(50 + side * 13.4, 52.4),
          width: 5.2,
          height: 2.6,
        ),
        Paint()
          ..color = Color.lerp(
            DoxoraPalette.petrol300,
            _amber,
            sc,
          )!.withValues(alpha: (0.16 + 0.14 * sc) * (1 - er))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
    }

    // The mouth: a small smile, an opening mouth when it answers, a frown when
    // it is worried.
    const mouthY = 53.8;
    final smile = (1 - re - er - sc).clamp(0.0, 1.0);
    if (smile > 0) {
      canvas.drawPath(
        Path()
          ..moveTo(45.4, mouthY - 0.2)
          ..quadraticBezierTo(50, mouthY + 2.8, 54.6, mouthY - 0.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.3
          ..color = eyeColor.withValues(alpha: 0.9 * smile),
      );
    }
    if (re > 0) {
      final open = 0.3 + 0.7 * math.sin(2 * math.pi * t * 9).abs();
      final h = 1.2 + 3.6 * open;
      canvas.drawRRect(
        _rr(46.6, mouthY - 0.6, 53.4, mouthY - 0.6 + h, 2.2),
        Paint()..color = eyeColor.withValues(alpha: re),
      );
    }
    if (sc > 0) {
      // A wide, closed grin: a half moon filled with the light of the face.
      canvas.drawPath(
        Path()
          ..moveTo(44.4, mouthY - 0.6)
          ..quadraticBezierTo(50, mouthY + 6.0, 55.6, mouthY - 0.6)
          ..close(),
        Paint()..color = eyeColor.withValues(alpha: 0.95 * sc),
      );
    }
    if (er > 0) {
      canvas.drawPath(
        Path()
          ..moveTo(45.8, mouthY + 1.4)
          ..quadraticBezierTo(50, mouthY - 1.6, 54.2, mouthY + 1.4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.3
          ..color = _amber.withValues(alpha: er),
      );
    }

    canvas.restore(); // the head
    canvas.restore(); // the breathing
    canvas.restore(); // the float

    // Sparks around the head when it succeeds: small amber stars that swell and
    // fade in turn. They are the one place the marker colour is used here.
    if (sc > 0) {
      const spots = [
        (Offset(19.5, 24), 3.3, 0.0),
        (Offset(81.5, 21), 2.7, 0.33),
        (Offset(13.5, 56), 2.1, 0.66),
        (Offset(87, 55), 3.0, 0.17),
        (Offset(70, 9.5), 1.9, 0.5),
      ];
      for (final (at, radius, phase) in spots) {
        final twinkle = 0.5 + 0.5 * math.sin(2 * math.pi * (t * 3 + phase));
        _spark(
          canvas,
          at,
          radius * (0.45 + 0.75 * twinkle),
          _amber.withValues(alpha: sc * (0.35 + 0.65 * twinkle)),
        );
      }
    }

    canvas.restore(); // the scale
  }

  /// A four-pointed star, its points joined by curves that meet in the middle.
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
  bool shouldRepaint(_RobotPainter old) =>
      old.blend != blend || old.loop != loop;
}

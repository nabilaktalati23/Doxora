import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// A round 48 dp button on the camera chrome: an icon in the chrome's light
/// colour and a label for the screen reader and the long press.
class ChromeIconButton extends StatelessWidget {
  const ChromeIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
  });

  final DoxoraIconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// Drawn filled, and in the frame colour, for a light that is on.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      iconSize: DoxoraSizes.icon,
      constraints: const BoxConstraints.tightFor(
        width: DoxoraSizes.touchTarget,
        height: DoxoraSizes.touchTarget,
      ),
      icon: DoxoraIcon(
        icon,
        active: active,
        color: active ? colors.scannerFrame : colors.scannerOnChrome,
      ),
    );
  }
}

/// The hint pill over the live picture: a sentence on a dark scrim, announced
/// by a screen reader when it changes.
class ScannerHint extends StatelessWidget {
  const ScannerHint({super.key, required this.text, required this.found});

  final String text;
  final bool found;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.scannerScrim,
          borderRadius: BorderRadius.circular(DoxoraRadius.full),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DoxoraSpacing.s4,
            vertical: DoxoraSpacing.s2,
          ),
          child: Text(
            text,
            style: styles.label.copyWith(
              color: found ? colors.scannerFrame : colors.scannerOnChrome,
            ),
          ),
        ),
      ),
    );
  }
}

/// The shutter: a ring with a disc inside, 76 dp, which gives under the finger.
/// While a picture is being taken the disc dims and presses do nothing.
///
/// [countdown], when given, fills the ring clockwise from the top in the frame's
/// locked colour as the automatic picture comes closer (0 empty, 1 full).
class ShutterButton extends StatelessWidget {
  const ShutterButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.busy,
    this.countdown,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final Animation<double>? countdown;

  static const double _size = 76;
  static const double _ring = 4;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null && !busy,
      label: label,
      child: DoxoraPressFeedback(
        enabled: onPressed != null && !busy,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : onPressed,
          child: SizedBox(
            width: _size,
            height: _size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.all(DoxoraSpacing.s1),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.scannerOnChrome,
                        width: _ring,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(DoxoraSpacing.s1 + 1),
                      child: AnimatedOpacity(
                        opacity: busy ? 0.45 : 1,
                        duration: const Duration(milliseconds: 90),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.scannerOnChrome,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (countdown != null)
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _CountdownRingPainter(
                        progress: countdown!,
                        color: colors.scannerFrameLocked,
                        inset: DoxoraSpacing.s1 + _ring / 2,
                        width: _ring,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The arc that fills the shutter's ring, from the top, clockwise. It repaints
/// with its animation and nothing else.
class _CountdownRingPainter extends CustomPainter {
  _CountdownRingPainter({
    required this.progress,
    required this.color,
    required this.inset,
    required this.width,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final double inset;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final value = progress.value.clamp(0.0, 1.0);
    if (value <= 0) return;
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(inset),
      -math.pi / 2,
      2 * math.pi * value,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CountdownRingPainter old) =>
      old.progress != progress || old.color != color;
}

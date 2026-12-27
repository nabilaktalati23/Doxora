import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_gradients.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:material_ui/material_ui.dart';

/// A round Petrol mark with a tick, for something that succeeded. It pops in
/// with a little overshoot and a ring of Amber leaves it once; with reduced
/// motion it is simply there. It is the one success mark of the app.
class DoxoraSuccessMark extends StatelessWidget {
  const DoxoraSuccessMark({super.key, this.size = 52});

  /// The side of the round mark, in dp. The widget is half as large again, to
  /// leave room for the ring.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    Widget mark(double scale, double ring) => SizedBox(
      width: size * 1.5,
      height: size * 1.5,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (ring > 0 && ring < 1)
            Opacity(
              opacity: (1 - ring) * 0.9,
              child: Container(
                width: size * (1 + 0.5 * ring),
                height: size * (1 + 0.5 * ring),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.accentMarker, width: 2.5),
                ),
              ),
            ),
          Transform.scale(
            scale: scale,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: DoxoraGradients.brand,
                boxShadow: DoxoraGradients.brandLift,
              ),
              alignment: Alignment.center,
              child: DoxoraIcon(
                DoxoraIcons.check,
                size: size * 0.5,
                color: colors.brandOnHero,
              ),
            ),
          ),
        ],
      ),
    );
    if (motion.reduced) return mark(1, 0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: motion.slow * 2,
      curve: motion.linear,
      builder: (context, t, _) {
        final pop = motion.lock.transform((t / 0.62).clamp(0.0, 1.0));
        final ring = ((t - 0.3) / 0.7).clamp(0.0, 1.0);
        return mark(pop, ring);
      },
    );
  }
}

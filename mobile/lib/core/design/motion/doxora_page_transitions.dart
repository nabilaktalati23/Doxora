import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The screen transition of the identity: a shared axis that follows the
/// reading direction.
///
/// Going deeper into a flow, the old screen leaves first, sliding
/// [DoxoraMotion.sharedAxisOut] toward the start of the reading direction
/// while it fades, then the new screen enters from the end of the reading
/// direction, [DoxoraMotion.sharedAxisIn] away, fading in. Going back plays
/// the same thing in reverse. In a right-to-left language every slide is
/// mirrored; the sign comes from the [Directionality] of the screen, so the
/// transition needs no knowledge of the language.
///
/// Every number comes from the token file (`motion.duration`, `motion.easing`,
/// `motion.distance`). The token file does not say how the transition is
/// split between the two screens; the split is derived from two durations it
/// does have: the old screen leaves during `fast` and the new screen enters
/// during the rest of `moderate` (decision of 2026-12-04, record 0005).
///
/// With reduced motion (`MediaQuery.disableAnimations`) nothing slides or
/// fades: the new screen is simply there. The widgets stay the same, so a
/// change of the setting while a screen is open does not rebuild it.
class DoxoraPageTransitionsBuilder extends PageTransitionsBuilder {
  const DoxoraPageTransitionsBuilder();

  /// The part of the transition, from 0 to 1, in which the old screen leaves.
  /// The new screen enters in the rest.
  static double get outShare =>
      DoxoraDurations.fast.inMicroseconds /
      DoxoraDurations.moderate.inMicroseconds;

  @override
  Duration get transitionDuration => DoxoraDurations.moderate;

  @override
  Duration get reverseTransitionDuration => DoxoraDurations.moderate;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final motion = DoxoraMotionTheme.of(context);
    final direction = Directionality.of(context) == TextDirection.rtl ? -1 : 1;

    // Zero is the screen at rest for the part that leaves, one for the part
    // that enters. With reduced motion both stay at rest.
    final Animation<double> entering = motion.reduced
        ? const AlwaysStoppedAnimation<double>(1)
        : animation.drive(
            CurveTween(curve: Interval(outShare, 1, curve: motion.enter)),
          );
    final Animation<double> leaving = motion.reduced
        ? const AlwaysStoppedAnimation<double>(0)
        : secondaryAnimation.drive(
            CurveTween(curve: Interval(0, outShare, curve: motion.exit)),
          );

    final canvas = Theme.of(context).scaffoldBackgroundColor;
    return AnimatedBuilder(
      animation: secondaryAnimation,
      // While another screen is above this one, this one keeps the canvas
      // behind it, so the window never shows through as its content fades.
      builder: (context, content) => ColoredBox(
        color: !motion.reduced && secondaryAnimation.value > 0
            ? canvas
            : canvas.withValues(alpha: 0),
        child: content,
      ),
      child: FadeTransition(
        opacity: entering,
        child: FadeTransition(
          opacity: leaving.drive(Tween<double>(begin: 1, end: 0)),
          child: AnimatedBuilder(
            animation: Listenable.merge([entering, leaving]),
            builder: (context, content) {
              final slide =
                  motion.sharedAxisIn * (1 - entering.value) -
                  motion.sharedAxisOut * leaving.value;
              return Transform.translate(
                offset: Offset(direction * slide, 0),
                child: content,
              );
            },
            child: child,
          ),
        ),
      ),
    );
  }
}

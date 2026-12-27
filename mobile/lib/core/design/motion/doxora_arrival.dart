import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:material_ui/material_ui.dart';

/// The arrival of an icon tile in a state: it pops in with a little overshoot
/// (good news, or nothing to show), or, with [shake], shakes once side to side
/// and ends still (a failure). The shake uses the `shake` tokens. With reduced
/// motion the child is simply there.
class DoxoraArrival extends StatelessWidget {
  const DoxoraArrival({
    super.key,
    this.shake = false,
    this.duration,
    required this.child,
  });

  final bool shake;

  /// How long it takes (the `slow` token by default).
  final Duration? duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = DoxoraMotionTheme.of(context);
    if (motion.reduced) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration ?? motion.slow,
      curve: motion.linear,
      child: child,
      builder: (context, t, child) {
        if (shake) {
          final dx =
              math.sin(t * math.pi * 2 * motion.shakeCycles) *
              (1 - t) *
              motion.shakeAmplitude;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        }
        final pop = motion.lock.transform(t);
        return Transform.scale(scale: 0.6 + 0.4 * pop, child: child);
      },
    );
  }
}

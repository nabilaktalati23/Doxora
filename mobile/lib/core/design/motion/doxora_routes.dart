import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The routes of the app besides the default one.
///
/// Most screens are reached sideways and use the theme's shared-axis transition
/// (`DoxoraPageTransitionsBuilder`), through `MaterialPageRoute`. A screen that
/// is a *place of its own* (the assistant, a tool that takes the whole screen)
/// comes up instead: it fades in, rises a little and settles, and the screen
/// under it stays still. With reduced motion it just appears.
abstract final class DoxoraRoutes {
  /// A route that comes up (fade, a small rise, a small settle).
  static Route<T> rise<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
    transitionDuration: DoxoraDurations.slow,
    reverseTransitionDuration: DoxoraDurations.moderate,
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final motion = DoxoraMotionTheme.of(context);
      if (motion.reduced) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: motion.enter,
        reverseCurve: motion.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.045),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

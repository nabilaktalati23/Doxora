import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:material_ui/material_ui.dart';

/// Changes between the states of one place (loading, empty, the content, a
/// failure) with a short cross-fade and a small rise, and lets the place grow or
/// shrink to the new state's size instead of jumping.
///
/// Give each state a different `key`: when the key changes, the old state leaves
/// while the new one arrives. With reduced motion the change is immediate.
class DoxoraStateSwitcher extends StatelessWidget {
  const DoxoraStateSwitcher({
    super.key,
    required this.child,
    this.alignment = Alignment.topCenter,
    this.animateSize = true,
    this.rise = true,
  });

  /// The current state, with a key that is different for each state.
  final Widget child;

  /// Where the states sit while two of them overlap.
  final AlignmentGeometry alignment;

  /// Whether the place changes its size smoothly.
  final bool animateSize;

  /// Whether a state also rises a little as it arrives. Off for two pictures of
  /// the same thing (they only cross-fade).
  final bool rise;

  @override
  Widget build(BuildContext context) {
    final motion = DoxoraMotionTheme.of(context);
    final switcher = AnimatedSwitcher(
      duration: motion.moderate,
      switchInCurve: motion.enter,
      switchOutCurve: motion.exit,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: rise
            ? SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              )
            : child,
      ),
      child: child,
    );
    // With reduced motion the size changes at once: an `AnimatedSize` of zero
    // length would finish inside its own layout, which Flutter does not allow.
    if (!animateSize || motion.reduced) return switcher;
    return AnimatedSize(
      duration: motion.moderate,
      curve: motion.standard,
      alignment: alignment,
      child: switcher,
    );
  }
}

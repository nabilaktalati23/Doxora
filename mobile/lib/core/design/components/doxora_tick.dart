import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The tick that marks the chosen row of a list of choices (a language, a
/// theme). It pops in with a little overshoot when the row is chosen and leaves
/// with a short fade; with reduced motion it just appears. The space is kept when
/// it is not shown, so the row does not move.
class DoxoraTick extends StatelessWidget {
  const DoxoraTick({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    return SizedBox.square(
      dimension: DoxoraSizes.icon,
      child: AnimatedSwitcher(
        duration: motion.base,
        switchInCurve: motion.lock,
        switchOutCurve: motion.exit,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: animation, child: child),
        ),
        child: selected
            ? DoxoraIcon(
                DoxoraIcons.check,
                key: const ValueKey<bool>(true),
                color: colors.brandPrimary,
              )
            : const SizedBox.shrink(key: ValueKey<bool>(false)),
      ),
    );
  }
}

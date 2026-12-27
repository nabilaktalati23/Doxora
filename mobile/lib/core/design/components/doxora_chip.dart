import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// A filter chip: an outlined pill that fills with light Petrol and shows a
/// check when it is on.
///
/// The chip is 36 dp tall, as designed, inside a 48 dp touch target, so a row
/// of chips is 48 dp tall; it grows with the text of a person who reads large
/// letters. The change from off to on takes the `fast`
/// duration; with reduced motion it is immediate.
class DoxoraChip extends StatelessWidget {
  const DoxoraChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;

  /// Called with the new value. Null disables the chip.
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final foreground = selected
        ? colors.brandOnPrimaryContainer
        : colors.textSecondary;
    final enabled = onSelected != null;
    // The check before the label, when the chip is on. It grows in with the
    // chip; with reduced motion it is there at once (an AnimatedSize with no
    // duration cannot lay out).
    final check = selected
        ? Padding(
            padding: const EdgeInsetsDirectional.only(end: DoxoraSizes.chipGap),
            child: DoxoraIcon(
              DoxoraIcons.check,
              size: DoxoraSizes.chipIcon,
              color: foreground,
            ),
          )
        : const SizedBox.shrink();
    return DoxoraPressFeedback(
      enabled: enabled,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: DoxoraSizes.touchTarget),
        // Under a tight width the chip stays at the start, not in the middle.
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: Semantics(
            button: true,
            selected: selected,
            enabled: enabled,
            child: AnimatedContainer(
              duration: motion.fast,
              curve: motion.standard,
              constraints: const BoxConstraints(minHeight: DoxoraSizes.chip),
              decoration: BoxDecoration(
                color: colors.brandPrimaryContainer.withValues(
                  alpha: selected ? 1 : 0,
                ),
                borderRadius: BorderRadius.circular(DoxoraRadius.sm),
              ),
              // The outline is painted over the fill and never takes room.
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DoxoraRadius.sm),
                border: Border.all(
                  color: colors.borderStrong.withValues(
                    alpha: selected ? 0 : 1,
                  ),
                  width: DoxoraSizes.outlineWidth,
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(DoxoraRadius.sm),
                  onTap: enabled ? () => onSelected!(!selected) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DoxoraSizes.chipPadding,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (motion.reduced)
                            check
                          else
                            AnimatedSize(
                              duration: motion.fast,
                              curve: motion.standard,
                              alignment: AlignmentDirectional.centerStart,
                              child: check,
                            ),
                          Text(
                            label,
                            style: styles.label.copyWith(color: foreground),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

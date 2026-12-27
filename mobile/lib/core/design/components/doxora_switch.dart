import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The switch of the design: a 46 by 28 dp track with a 20 dp thumb that
/// slides toward the end of the reading direction when on.
///
/// The track is 28 dp tall inside a 48 by 48 dp touch target. The change takes
/// the `fast` duration; with reduced motion it is immediate. A switch with no
/// [onChanged] is disabled and drawn at the disabled opacity of the tokens.
///
/// Give it a [semanticLabel] when it stands alone; inside a
/// [DoxoraSwitchRow] the row's label is used.
class DoxoraSwitch extends StatelessWidget {
  const DoxoraSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final enabled = onChanged != null;
    const travel =
        DoxoraSizes.switchWidth -
        DoxoraSizes.switchThumb -
        DoxoraSizes.switchInset;
    final visual = SizedBox(
      width: DoxoraSizes.switchWidth,
      height: DoxoraSizes.switchHeight,
      child: Stack(
        children: [
          AnimatedContainer(
            duration: motion.fast,
            curve: motion.standard,
            decoration: BoxDecoration(
              color: value ? colors.brandPrimary : colors.bgSurfaceStrong,
              borderRadius: BorderRadius.circular(DoxoraRadius.full),
            ),
          ),
          AnimatedPositionedDirectional(
            duration: motion.fast,
            curve: motion.standard,
            top: DoxoraSizes.switchInset,
            start: value ? travel : DoxoraSizes.switchInset,
            child: AnimatedContainer(
              duration: motion.fast,
              curve: motion.standard,
              width: DoxoraSizes.switchThumb,
              height: DoxoraSizes.switchThumb,
              decoration: BoxDecoration(
                color: value ? colors.brandOnPrimary : colors.textTertiary,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: ExcludeSemantics(
        child: InkResponse(
          onTap: enabled ? () => onChanged!(!value) : null,
          radius: DoxoraSizes.touchTarget / 2,
          child: SizedBox(
            width: DoxoraSizes.touchTarget,
            height: DoxoraSizes.touchTarget,
            child: Center(
              child: enabled
                  ? visual
                  : Opacity(
                      opacity: DoxoraStateLayer.disabledContent,
                      child: visual,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line with a label and a [DoxoraSwitch] at its end; the whole line turns
/// the switch, and a screen reader reads it as one switch with that label.
class DoxoraSwitchRow extends StatelessWidget {
  const DoxoraSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final enabled = onChanged != null;
    return Semantics(
      container: true,
      toggled: value,
      enabled: enabled,
      label: label,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: enabled ? () => onChanged!(!value) : null,
          child: SizedBox(
            height: DoxoraSizes.controlRow,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: styles.labelLarge.copyWith(
                      color: enabled ? colors.textPrimary : colors.textTertiary,
                    ),
                  ),
                ),
                DoxoraSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

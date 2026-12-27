import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// One choice of a [DoxoraSegmentedControl].
@immutable
class DoxoraSegment<T> {
  const DoxoraSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// A row of two to four exclusive choices on a quiet track; the chosen one
/// lifts onto a surface. For settings such as the strength of a filter.
///
/// The control is 44 dp tall (the 38 dp segments and the 3 dp track around
/// them), as designed. Every segment is a button for a screen reader and says
/// whether it is the selected one.
class DoxoraSegmentedControl<T> extends StatelessWidget {
  const DoxoraSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  }) : assert(segments.length >= 2, 'A segmented control needs two choices.');

  final List<DoxoraSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final shadows = DoxoraElevationTheme.of(context).raised;
    // In the dark theme the chosen segment is the stronger surface.
    final lifted = Theme.of(context).brightness == Brightness.dark
        ? colors.bgSurfaceStrong
        : colors.bgSurface;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(DoxoraSizes.segmentedPadding),
        decoration: BoxDecoration(
          color: colors.bgSurfaceAlt,
          borderRadius: BorderRadius.circular(DoxoraRadius.md),
        ),
        child: Row(
          children: [
            for (final segment in segments)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: segment.value == selected,
                  inMutuallyExclusiveGroup: true,
                  child: AnimatedContainer(
                    duration: motion.fast,
                    curve: motion.standard,
                    // At least the size of the design; large text makes it grow.
                    constraints: const BoxConstraints(
                      minHeight: DoxoraSizes.segmentedItem,
                    ),
                    decoration: BoxDecoration(
                      color: segment.value == selected ? lifted : null,
                      borderRadius: BorderRadius.circular(DoxoraRadius.sm),
                      boxShadow: segment.value == selected ? shadows : null,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(DoxoraRadius.sm),
                        onTap: () => onChanged(segment.value),
                        child: Center(
                          heightFactor: 1,
                          child: AnimatedDefaultTextStyle(
                            duration: motion.fast,
                            curve: motion.standard,
                            style: styles.label.copyWith(
                              color: segment.value == selected
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                              fontWeight: segment.value == selected
                                  ? DoxoraFontWeights.semibold
                                  : DoxoraFontWeights.medium,
                            ),
                            child: Text(
                              segment.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

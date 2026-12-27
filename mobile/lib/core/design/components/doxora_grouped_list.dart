import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// A titled group of rows on one rounded surface, with a hairline between the
/// rows: the shape of the tool lists. Put [DoxoraGroupRow]s in [children].
///
/// The title is a heading for a screen reader. A group with no rows draws
/// nothing at all, not even its title.
class DoxoraGroupedList extends StatelessWidget {
  const DoxoraGroupedList({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shape = BorderRadius.circular(DoxoraRadius.lg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: DoxoraSizes.gutterWide,
              end: DoxoraSizes.gutterWide,
              top: DoxoraSizes.groupHeaderPaddingTop,
              bottom: DoxoraSizes.groupHeaderPaddingBottom,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title!,
                style: styles.bodySmall.copyWith(
                  color: colors.textSecondary,
                  fontWeight: DoxoraFontWeights.semibold,
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
          child: Container(
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius: shape,
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: shape,
              border: Border.all(
                color: colors.borderSubtle,
                width: DoxoraSizes.outlineWidth,
              ),
            ),
            child: ClipRRect(
              borderRadius: shape,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: DoxoraSizes.outlineWidth,
                          thickness: DoxoraSizes.outlineWidth,
                          color: colors.borderSubtle,
                        ),
                      children[i],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One row of a [DoxoraGroupedList]: an icon on a light Petrol tile, a label,
/// and an arrow that points the way of the reading direction.
///
/// The row is at least 48 dp tall and grows with a long label (up to two
/// lines, then cut). A row with no [onTap] is shown dimmed and does nothing.
class DoxoraGroupRow extends StatelessWidget {
  const DoxoraGroupRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final DoxoraIconData icon;
  final String label;

  /// Null disables the row.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final enabled = onTap != null;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DoxoraSizes.touchTarget),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: DoxoraSpacing.s3,
          end: DoxoraSizes.listGap,
          top: DoxoraSpacing.s1,
          bottom: DoxoraSpacing.s1,
        ),
        child: Row(
          children: [
            Container(
              width: DoxoraSizes.groupIconTile,
              height: DoxoraSizes.groupIconTile,
              decoration: BoxDecoration(
                color: colors.brandPrimaryContainer,
                borderRadius: BorderRadius.circular(DoxoraRadius.sm),
              ),
              child: Center(
                child: DoxoraIcon(
                  icon,
                  size: DoxoraSizes.rowIcon,
                  color: colors.brandOnPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: DoxoraSizes.listGap),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: styles.labelLarge.copyWith(color: colors.textPrimary),
              ),
            ),
            const SizedBox(width: DoxoraSizes.listGap),
            ExcludeSemantics(
              child: DoxoraIcon(
                DoxoraIcons.chev,
                size: DoxoraSizes.iconSmall,
                color: colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        child: enabled
            ? row
            : Opacity(opacity: DoxoraStateLayer.disabledContent, child: row),
      ),
    );
  }
}

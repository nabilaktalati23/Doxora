import 'dart:io';

import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/features/documents/presentation/document_thumbnail_view.dart';
import 'package:material_ui/material_ui.dart';

/// One document in the grid: its picture, its name, its format and size, and its
/// date, with a button for more actions in the corner of the picture.
///
/// Every fact comes from the caller already written for the language. The card
/// is one target for a screen reader, which hears the name, the facts and
/// whether it is selected; the "more" button is a second one. A long press
/// starts selecting.
class DocumentGridCard extends StatelessWidget {
  const DocumentGridCard({
    super.key,
    required this.document,
    required this.sizeText,
    required this.dateText,
    required this.moreLabel,
    this.imageFile,
    this.selected = false,
    this.onTap,
    this.onLongPress,
    this.onMore,
  });

  final Document document;
  final String sizeText;
  final String dateText;
  final String moreLabel;
  final File? imageFile;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shape = BorderRadius.circular(DoxoraRadius.md);
    final facts = '${formatLabel(document)} · $sizeText';
    return Stack(
      children: [
        Semantics(
          container: true,
          button: onTap != null,
          selected: selected,
          label:
              '${document.title}, ${formatLabel(document)}, $sizeText, $dateText',
          excludeSemantics: true,
          onTap: onTap,
          onLongPress: onLongPress,
          child: DoxoraPressFeedback(
            enabled: onTap != null,
            child: Material(
              color: selected
                  ? colors.brandPrimaryContainer
                  : colors.brandPrimaryContainer.withValues(alpha: 0),
              borderRadius: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                borderRadius: shape,
                child: Padding(
                  padding: const EdgeInsets.all(DoxoraSpacing.s2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DocumentPreviewView(
                        document: document,
                        imageFile: imageFile,
                        selected: selected,
                      ),
                      const SizedBox(height: DoxoraSpacing.s2),
                      Text(
                        document.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: styles.label.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: DoxoraSpacing.s1 / 2),
                      Text(
                        facts,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      Text(
                        dateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (selected)
          const PositionedDirectional(
            start: DoxoraSpacing.s3,
            top: DoxoraSpacing.s3,
            child: SelectedBadge(),
          ),
        if (onMore != null)
          PositionedDirectional(
            end: DoxoraSpacing.s2,
            top: DoxoraSpacing.s2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bgSurface.withValues(alpha: 0.92),
                shape: BoxShape.circle,
              ),
              child: DoxoraIconButton(
                icon: DoxoraIcons.more,
                semanticLabel: moreLabel,
                onPressed: onMore,
                small: true,
                iconSize: DoxoraSizes.rowIcon,
              ),
            ),
          ),
      ],
    );
  }
}

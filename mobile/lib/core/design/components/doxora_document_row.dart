import 'package:document_app/core/design/components/doxora_document_thumbnail.dart';
import 'package:document_app/core/design/components/doxora_highlighted_text.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// A document in a list: its picture, its name, a line of facts, and a button
/// for more actions. With a [snippet] it is a search result: two lines of text
/// around the match, with the match marked.
///
/// Every word on the row comes from the caller, formatted for the language:
/// the [title], the [meta] items ("3 pages", "1.2 MB"), the [snippet], and the
/// labels for the screen reader. Nothing is written here.
///
/// The row is at least 80 dp tall and grows with its text; the title is one
/// line (cut with an ellipsis), the snippet two. The picture is first in the
/// reading direction and the button last. The whole row is one target for a
/// screen reader, which hears the title, the facts and the snippet together;
/// the "more" button is separate. Touch feedback is Material's ink and the
/// state layers of the tokens; the row does not scale, because a row as wide as
/// the screen would shrink awkwardly.
///
/// A row with no [onTap] is not a button and shows no ink.
class DoxoraDocumentRow extends StatelessWidget {
  const DoxoraDocumentRow({
    super.key,
    required this.title,
    this.thumbnail = const DoxoraDocumentThumbnail(),
    this.meta = const [],
    this.searchableLabel,
    this.snippet,
    this.highlights = const [],
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.onMore,
    this.moreLabel,
  }) : assert(
         onMore == null || moreLabel != null,
         'A "more" button needs a label for the screen reader.',
       );

  final String title;

  /// The picture; a [DoxoraDocumentThumbnail].
  final Widget thumbnail;

  /// Short facts, each already formatted: pages, size, date.
  final List<String> meta;

  /// Shows the "searchable" mark after the facts, and is what a screen reader
  /// says for it. Null shows no mark.
  final String? searchableLabel;

  /// Text around a search match, and the parts of it to mark.
  final String? snippet;
  final List<TextRange> highlights;

  final VoidCallback? onTap;

  /// A long press, which starts selecting documents.
  final VoidCallback? onLongPress;

  /// Whether the row is one of the selected documents: it takes the light
  /// Petrol of a chosen item and tells a screen reader it is selected.
  final bool selected;

  /// Null hides the "more" button.
  final VoidCallback? onMore;
  final String? moreLabel;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final facts = styles.caption.copyWith(color: colors.textSecondary);
    final label = [
      title,
      ...meta,
      ?searchableLabel,
      ?snippet,
    ].where((part) => part.isNotEmpty).join(', ');
    return Row(
      children: [
        Expanded(
          // One target for a screen reader. The "more" button is outside it.
          child: Semantics(
            container: true,
            button: onTap != null,
            selected: selected,
            label: label,
            excludeSemantics: true,
            onTap: onTap,
            onLongPress: onLongPress,
            child: Material(
              color: selected
                  ? colors.brandPrimaryContainer
                  : colors.brandPrimaryContainer.withValues(alpha: 0),
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: DoxoraSizes.listRow,
                  ),
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: DoxoraSpacing.s4,
                      end: onMore == null
                          ? DoxoraSpacing.s4
                          : DoxoraSizes.listGap,
                      top: DoxoraSpacing.s2,
                      bottom: DoxoraSpacing.s2,
                    ),
                    child: Row(
                      children: [
                        thumbnail,
                        const SizedBox(width: DoxoraSizes.listGap),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: styles.labelLarge.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                              if (snippet != null)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: DoxoraSpacing.s1,
                                  ),
                                  child: DoxoraHighlightedText(
                                    text: snippet!,
                                    highlights: highlights,
                                    maxLines: 2,
                                    style: styles.bodySmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              if (meta.isNotEmpty || searchableLabel != null)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: DoxoraSpacing.s1,
                                  ),
                                  child: _Facts(
                                    meta: meta,
                                    style: facts,
                                    searchable: searchableLabel != null,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (onMore != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              end: DoxoraSizes.listPaddingEnd,
            ),
            child: DoxoraIconButton(
              icon: DoxoraIcons.more,
              semanticLabel: moreLabel!,
              onPressed: onMore,
              small: true,
              iconSize: DoxoraSizes.rowIcon,
            ),
          ),
      ],
    );
  }
}

/// The line of facts: items with a hairline between them, and the mark that the
/// document is searchable at the end.
class _Facts extends StatelessWidget {
  const _Facts({
    required this.meta,
    required this.style,
    required this.searchable,
  });

  final List<String> meta;
  final TextStyle style;
  final bool searchable;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final items = <Widget>[
      for (final fact in meta) Text(fact, style: style),
      if (searchable)
        DoxoraIcon(
          DoxoraIcons.searchPdf,
          size: DoxoraSizes.metaIcon,
          color: colors.accentMarkerInk,
        ),
    ];
    return Wrap(
      spacing: DoxoraSpacing.s2,
      runSpacing: DoxoraSpacing.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0 && i < meta.length)
            Container(
              width: DoxoraSizes.outlineWidth,
              height: DoxoraSizes.listMetaSeparator,
              color: colors.borderDefault,
            ),
          items[i],
        ],
      ],
    );
  }
}

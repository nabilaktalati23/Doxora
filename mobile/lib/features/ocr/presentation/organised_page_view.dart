import 'dart:math' as math;

import 'package:document_app/core/design/components/doxora_highlighted_text.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/ocr/layout_analyzer.dart';
import 'package:document_app/core/ocr/script.dart';
import 'package:document_app/core/ocr/text_layout.dart';
import 'package:document_app/core/search/text_matcher.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A page of recognised text shown with its structure: headings that stand out,
/// paragraphs, lists with their markers, tables cell by cell, and the header, the
/// footer and the number of the page dimmed at the edge. Every piece reads in the
/// direction of its own letters, so an Arabic page with an English table stays
/// right.
///
/// It only draws what [LayoutAnalyzer] decided; it changes no word. The words in
/// [terms] (already folded for the search) are marked wherever they are found.
class OrganisedPageView extends StatelessWidget {
  const OrganisedPageView({
    super.key,
    required this.page,
    this.terms = const [],
  });

  final StructuredPage page;
  final List<String> terms;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in page.elements)
          Padding(
            padding: const EdgeInsets.only(bottom: DoxoraSpacing.s3),
            child: Directionality(
              textDirection: e.rtl ? TextDirection.rtl : TextDirection.ltr,
              child: _element(context, e),
            ),
          ),
      ],
    );
  }

  Widget _element(BuildContext context, OcrElement e) {
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final l10n = AppLocalizations.of(context);
    switch (e.kind) {
      case OcrElementKind.heading:
        final style = switch (e.level) {
          1 => styles.headline,
          2 => styles.title,
          _ => styles.labelLarge,
        };
        return Semantics(
          header: true,
          child: _text(e.text, style.copyWith(color: colors.textPrimary)),
        );
      case OcrElementKind.paragraph:
        return _text(
          e.text,
          styles.reading.copyWith(color: colors.textPrimary),
        );
      case OcrElementKind.list:
        return _list(context, e);
      case OcrElementKind.table:
        return _table(context, e, l10n.ocrTableLabel);
      case OcrElementKind.header:
        return _edge(context, l10n.ocrHeaderLabel, e.text);
      case OcrElementKind.footer:
        return _edge(context, l10n.ocrFooterLabel, e.text);
      case OcrElementKind.pageNumber:
        return _edge(context, l10n.ocrPageNumberLabel, e.text);
    }
  }

  /// A piece of text with the searched words marked.
  Widget _text(String text, TextStyle style) {
    final marks = terms.isEmpty
        ? const <TextRange>[]
        : FoldedText.of(text).find(terms);
    if (marks.isEmpty) return SelectableText(text, style: style);
    return DoxoraHighlightedText(
      text: text,
      highlights: marks,
      style: style,
      overflow: TextOverflow.visible,
    );
  }

  Widget _list(BuildContext context, OcrElement e) {
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final style = styles.reading.copyWith(color: colors.textPrimary);
    final widest = e.markers.fold<int>(
      1,
      (a, m) => math.max(a, m.runes.length),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < e.items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: DoxoraSpacing.s1),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  // Wide enough for the longest marker (`10.`), so the items line up.
                  width: DoxoraSpacing.s4 + widest * DoxoraSpacing.s1,
                  child: ExcludeSemantics(
                    child: Text(
                      e.markers[i],
                      style: style.copyWith(color: colors.textSecondary),
                    ),
                  ),
                ),
                Expanded(child: _text(e.items[i], style)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _table(BuildContext context, OcrElement e, String label) {
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final style = styles.body.copyWith(color: colors.textPrimary);
    final columns = e.rows.fold<int>(0, (a, r) => math.max(a, r.length));
    if (columns == 0) return const SizedBox.shrink();
    return Semantics(
      container: true,
      label: label,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DoxoraRadius.sm),
        child: Table(
          border: TableBorder.all(color: colors.borderDefault),
          children: [
            for (var r = 0; r < e.rows.length; r++)
              TableRow(
                decoration: r == 0
                    ? BoxDecoration(color: colors.bgSurfaceAlt)
                    : null,
                children: [
                  for (var c = 0; c < columns; c++)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DoxoraSpacing.s2,
                        vertical: DoxoraSpacing.s2,
                      ),
                      child: Directionality(
                        textDirection: _cellDirection(e, r, c),
                        child: _text(
                          c < e.rows[r].length ? e.rows[r][c] : '',
                          r == 0
                              ? style.copyWith(fontWeight: FontWeight.w600)
                              : style,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// A cell of Latin letters reads left to right inside an Arabic table; the
  /// order of the cells stays that of the table.
  TextDirection _cellDirection(OcrElement e, int r, int c) {
    final text = c < e.rows[r].length ? e.rows[r][c] : '';
    if (letterCount(text) == 0) {
      return e.rtl ? TextDirection.rtl : TextDirection.ltr;
    }
    return directionOf(text);
  }

  /// The header, the footer and the number of the page: small and dim, with what
  /// they are, so they are never taken for the text of the page.
  Widget _edge(BuildContext context, String label, String text) {
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label · ',
                  style: styles.label.copyWith(color: colors.textTertiary),
                ),
                TextSpan(
                  text: text,
                  style: styles.bodySmall.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// Text with some of its words marked, as a search result marks what it found:
/// a light Amber fill with a 2 dp Amber bar under it.
///
/// Amber is the colour of "found", and this is where it is used for text. The
/// caller says which parts to mark, as ranges of [text] (indexes into the
/// string, so they follow the logical order of the text, in right-to-left too);
/// this widget does not search. Ranges that are empty, out of bounds, or that
/// overlap an earlier one are ignored rather than trusted.
///
/// A marked word is drawn as its own small box, so a very long marked phrase
/// wraps inside that box rather than across lines; mark words, not sentences.
/// The text is read to a screen reader as one plain string.
class DoxoraHighlightedText extends StatelessWidget {
  const DoxoraHighlightedText({
    super.key,
    required this.text,
    this.highlights = const [],
    this.style,
    this.maxLines,
    this.overflow = TextOverflow.ellipsis,
  });

  final String text;
  final List<TextRange> highlights;

  /// The style of the text; the default text style of the theme when null.
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow overflow;

  /// [highlights] without the ranges that cannot be used, in order.
  static List<TextRange> usable(String text, List<TextRange> ranges) {
    final sorted = [
      for (final r in ranges)
        if (r.isValid &&
            r.isNormalized &&
            !r.isCollapsed &&
            r.end <= text.length)
          r,
    ]..sort((a, b) => a.start.compareTo(b.start));
    final result = <TextRange>[];
    var covered = 0;
    for (final r in sorted) {
      if (r.start < covered) continue;
      result.add(r);
      covered = r.end;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final base = style ?? DefaultTextStyle.of(context).style;
    final radius = BorderRadius.circular(DoxoraSizes.highlightRadius);
    final spans = <InlineSpan>[];
    var at = 0;
    for (final r in usable(text, highlights)) {
      if (r.start > at) spans.add(TextSpan(text: text.substring(at, r.start)));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: ClipRRect(
            borderRadius: radius,
            child: DecoratedBox(
              decoration: BoxDecoration(color: colors.accentMarkerContainer),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DoxoraSizes.highlightPadding,
                    ),
                    child: Text(text.substring(r.start, r.end), style: base),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: DoxoraSizes.highlightUnderline,
                    child: ColoredBox(color: colors.accentMarker),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      at = r.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(style: base, children: spans),
        maxLines: maxLines,
        // An ellipsis with no line limit would cut the text to one line.
        overflow: maxLines == null ? TextOverflow.clip : overflow,
      ),
    );
  }
}

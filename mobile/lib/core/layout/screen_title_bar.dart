import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The top of a main screen (Files, Tools): the title at the start in the
/// large text of the identity, and buttons at the end.
///
/// The title is a heading for a screen reader and wraps when the text is
/// large; the buttons keep their 48 dp. When the buttons leave too little room
/// for even the longest word of the title (a narrow screen with very large
/// text), they move to a line of their own above the title, so the title is
/// never cut into pieces.
class ScreenTitleBar extends StatelessWidget {
  const ScreenTitleBar({
    super.key,
    required this.title,
    this.actions = const [],
  });

  final String title;

  /// Buttons at the end, in the order they are read.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final style = styles.display.copyWith(color: colors.textPrimary);
    final heading = Semantics(header: true, child: Text(title, style: style));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DoxoraSizes.appBar),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: DoxoraSizes.gutterWide,
          end: DoxoraSpacing.s2,
          top: DoxoraSpacing.s2,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final room =
                constraints.maxWidth - actions.length * DoxoraSizes.touchTarget;
            if (_longestWord(context, style) <= room) {
              return Row(
                children: [
                  Expanded(child: heading),
                  ...actions,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                ),
                heading,
              ],
            );
          },
        ),
      ),
    );
  }

  /// The width of the longest word of the title at the text size of the person.
  double _longestWord(BuildContext context, TextStyle style) {
    var widest = 0.0;
    for (final word in title.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return widest;
  }
}

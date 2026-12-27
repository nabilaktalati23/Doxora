import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/home/presentation/home_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// One card of the Recent strip. Every word is already in the language of the
/// app (or, for [title], the name the user gave the document).
class RecentDocument {
  const RecentDocument({
    required this.preview,
    required this.title,
    required this.pages,
    required this.date,
    required this.onPressed,
  });

  /// The picture of the document (its first page or its type); it draws its
  /// own frame.
  final Widget preview;
  final String title;
  final String pages;
  final String date;
  final VoidCallback onPressed;
}

/// A strip of recent documents that scrolls sideways: the first page, the name
/// on one line (cut with an ellipsis), then the pages and the date.
///
/// The strip starts at the start of the reading direction and the cards run
/// along it, so in Arabic it starts at the right. The pictures themselves
/// never mirror. A card is one button for a screen reader, which hears the
/// name, the pages and the date together.
class RecentDocumentsStrip extends StatelessWidget {
  const RecentDocumentsStrip({super.key, required this.documents});

  final List<RecentDocument> documents;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < documents.length; i++) ...[
            if (i > 0) const SizedBox(width: DoxoraSpacing.s3),
            _RecentCard(document: documents[i]),
          ],
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.document});

  final RecentDocument document;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shape = BorderRadius.circular(DoxoraRadius.sm);
    return SizedBox(
      width: HomeMetrics.recentWidth,
      child: Semantics(
        button: true,
        label: '${document.title}, ${document.pages}, ${document.date}',
        excludeSemantics: true,
        onTap: document.onPressed,
        child: DoxoraPressFeedback(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: document.onPressed,
              borderRadius: shape,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: HomeMetrics.recentWidth,
                    height: HomeMetrics.recentHeight,
                    child: document.preview,
                  ),
                  const SizedBox(height: DoxoraSpacing.s2 + 1),
                  Text(
                    document.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styles.label.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: DoxoraSpacing.s1 / 2),
                  Wrap(
                    spacing: DoxoraSpacing.s2 - 1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        document.pages,
                        style: styles.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      Container(
                        width: DoxoraSizes.outlineWidth,
                        height: 10,
                        color: colors.borderDefault,
                      ),
                      Text(
                        document.date,
                        style: styles.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

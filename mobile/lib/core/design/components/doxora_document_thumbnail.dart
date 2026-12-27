import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The small picture of a document: a sheet of white paper, 48 by 64 dp, with
/// a hairline outline and the raised shadow.
///
/// Paper is the same in every theme and in every reading direction: it is not
/// mirrored in right-to-left, and it stays white in the dark theme, where it is
/// dimmed a little (`state.paperDimDark`) so it does not glare.
///
/// [child] is whatever shows the first page: an image, or anything else. With
/// no child the thumbnail shows a quiet file icon, and so it does when an image
/// cannot be loaded ([DoxoraDocumentThumbnail.image]). The picture is
/// decoration: a screen reader reads the row that holds it.
class DoxoraDocumentThumbnail extends StatelessWidget {
  const DoxoraDocumentThumbnail({super.key, this.child});

  /// A thumbnail that shows [image] filled to the paper, and the file icon if
  /// the image fails.
  DoxoraDocumentThumbnail.image(ImageProvider image, {super.key})
    : child = Image(
        image: image,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, _, _) => const _FileIcon(),
      );

  /// The first page. Null shows the file icon.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(DoxoraRadius.xs);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = DoxoraColorsTheme.of(context);
    return ExcludeSemantics(
      // The paper is a physical thing: its content never mirrors.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          width: DoxoraSizes.docThumbW,
          height: DoxoraSizes.docThumbH,
          decoration: BoxDecoration(
            color: DoxoraPalette.neutral0,
            borderRadius: shape,
            boxShadow: DoxoraElevationTheme.of(context).raised,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: shape,
            border: Border.all(
              color: colors.borderDefault,
              width: DoxoraSizes.outlineWidth,
            ),
          ),
          child: ClipRRect(
            borderRadius: shape,
            child: Stack(
              fit: StackFit.expand,
              children: [
                child ?? const _FileIcon(),
                if (dark)
                  ColoredBox(
                    color: colors.overlayScrim.withValues(
                      alpha: DoxoraStateLayer.paperDimDark,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FileIcon extends StatelessWidget {
  const _FileIcon();

  @override
  Widget build(BuildContext context) {
    return Center(
      // Paper is light in both themes, so its marks use the light palette.
      child: DoxoraIcon(
        DoxoraIcons.file,
        size: DoxoraSizes.rowIcon,
        color: DoxoraColors.light.textTertiary,
      ),
    );
  }
}

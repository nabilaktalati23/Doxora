import 'dart:io';

import 'package:document_app/core/design/components/doxora_document_thumbnail.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:material_ui/material_ui.dart';

/// The icon that stands for a category when there is no picture of the
/// document: a sheet for text-like documents, a grid for spreadsheets, lines
/// for plain text, a picture for pictures that cannot be shown.
DoxoraIconData iconForKind(DocumentKind kind) => switch (kind) {
  DocumentKind.image => DoxoraIcons.image,
  DocumentKind.spreadsheet => DoxoraIcons.grid,
  DocumentKind.text => DoxoraIcons.list,
  DocumentKind.pdf ||
  DocumentKind.word ||
  DocumentKind.presentation => DoxoraIcons.file,
};

/// The mark of a selected document: a Petrol disc with a check.
class SelectedBadge extends StatelessWidget {
  const SelectedBadge({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.brandPrimary,
        shape: BoxShape.circle,
        border: Border.all(color: colors.bgSurface, width: 2),
      ),
      child: DoxoraIcon(
        DoxoraIcons.check,
        size: size * 0.6,
        color: colors.brandOnPrimary,
      ),
    );
    // It pops in when the document is selected, with a little overshoot.
    return ExcludeSemantics(
      child: motion.reduced
          ? badge
          : TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: motion.base,
              curve: motion.lock,
              child: badge,
              builder: (context, t, child) =>
                  Transform.scale(scale: t, child: child),
            ),
    );
  }
}

/// The small picture of a document in a list (48 by 64 dp): the picture itself
/// for an image that is stored, otherwise a sheet with the icon of its category
/// and its format. Nothing is rendered from a PDF or an Office file: the sheet
/// says what the file is, not what it holds.
class DocumentThumbnailView extends StatelessWidget {
  const DocumentThumbnailView({
    super.key,
    required this.document,
    this.imageFile,
    this.selected = false,
  });

  final Document document;

  /// The stored picture of an image document, or null.
  final File? imageFile;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final file = imageFile;
    final thumbnail = file != null
        ? DoxoraDocumentThumbnail.image(
            ResizeImage(FileImage(file), width: 192),
          )
        : DoxoraDocumentThumbnail(child: _TypeArt(document: document));
    if (!selected) return thumbnail;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        thumbnail,
        const PositionedDirectional(
          end: -6,
          bottom: -6,
          child: SelectedBadge(),
        ),
      ],
    );
  }
}

/// The face of a sheet for a file with no picture: the icon of its category
/// above its format. The paper is white in both themes, so the colours here
/// are the ones that read on white.
class _TypeArt extends StatelessWidget {
  const _TypeArt({required this.document, this.large = false});

  final Document document;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final styles = DoxoraTextTheme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DoxoraIcon(
            iconForKind(document.kind),
            size: large ? 36 : DoxoraSizes.iconSmall + 5,
            color: DoxoraPalette.petrol700,
          ),
          SizedBox(height: large ? DoxoraSpacing.s2 : DoxoraSpacing.s1),
          Text(
            formatLabel(document),
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: (large ? styles.label : styles.caption).copyWith(
              color: DoxoraPalette.neutral600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// The big picture of a document in a grid: 3:4, rounded, outlined and raised.
/// An image shows itself; any other file shows the large sheet of its category.
class DocumentPreviewView extends StatelessWidget {
  const DocumentPreviewView({
    super.key,
    required this.document,
    this.imageFile,
    this.selected = false,
  });

  final Document document;
  final File? imageFile;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final shape = BorderRadius.circular(DoxoraRadius.sm);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final file = imageFile;
    return AspectRatio(
      aspectRatio: 3 / 4,
      child: ExcludeSemantics(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: DoxoraPalette.neutral0,
              borderRadius: shape,
              boxShadow: DoxoraElevationTheme.of(context).raised,
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: shape,
              border: Border.all(
                color: selected ? colors.brandPrimary : colors.borderDefault,
                width: selected ? 2 : DoxoraSizes.outlineWidth,
              ),
            ),
            child: ClipRRect(
              borderRadius: shape,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (file != null)
                    Image(
                      image: ResizeImage(FileImage(file), width: 480),
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (_, _, _) =>
                          _TypeArt(document: document, large: true),
                    )
                  else
                    _TypeArt(document: document, large: true),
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
      ),
    );
  }
}

import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/pixels_image.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// One page in the pager: its straightened picture on the dark ground.
class PageFace extends StatelessWidget {
  const PageFace({
    super.key,
    required this.controller,
    required this.pageId,
    required this.number,
  });

  final DocumentEditorController controller;
  final String pageId;
  final int number;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final picture = controller.previewOf(pageId);
    Widget child;
    if (controller.pictureFailed(pageId)) {
      child = Padding(
        padding: const EdgeInsets.all(DoxoraSpacing.s6),
        child: Text(
          l10n.editorPictureFailed,
          textAlign: TextAlign.center,
          style: styles.body.copyWith(color: colors.scannerOnChrome),
        ),
      );
    } else if (picture == null) {
      child = DoxoraSpinner(color: colors.scannerOnChrome);
    } else {
      child = Padding(
        padding: const EdgeInsets.all(DoxoraSpacing.s4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: colors.scannerScrim,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: PixelsView(
            rgba: picture.image.rgba,
            width: picture.image.width,
            height: picture.image.height,
          ),
        ),
      );
    }
    return Semantics(
      label: l10n.scanViewPageNumber(number),
      // The picture arrives with a cross-fade when it is ready.
      child: Center(
        child: DoxoraStateSwitcher(
          animateSize: false,
          rise: false,
          alignment: Alignment.center,
          child: KeyedSubtree(
            key: ValueKey<int>(
              controller.pictureFailed(pageId)
                  ? 2
                  : picture == null
                  ? 0
                  : 1,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

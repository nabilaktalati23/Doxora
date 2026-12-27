import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The face of a bottom sheet: the surface colour, 28 dp top corners, the
/// upward shadow, a small handle, an optional title, and [child] under them.
///
/// The padding and the gap come from the design's export sheet (18 above, 30
/// below, 12 between). The content scrolls when it is taller than the room. Use
/// [showDoxoraBottomSheet] to put one on screen; the widget is public so it can
/// be laid out and tested on its own.
class DoxoraBottomSheet extends StatelessWidget {
  const DoxoraBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.showHandle = true,
  });

  final Widget child;

  /// A heading for the sheet; also its name for a screen reader.
  final String? title;

  /// The small bar at the top that says the sheet can be dragged away.
  final bool showHandle;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shadows = DoxoraElevationTheme.of(context).sheetUp;
    // The keyboard pushes the sheet up rather than covering it.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Semantics(
      scopesRoute: true,
      namesRoute: title != null,
      explicitChildNodes: true,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(DoxoraRadius.xl),
          ),
          boxShadow: shadows,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              top: DoxoraSizes.sheetPaddingTop,
              bottom: DoxoraSizes.sheetPaddingBottom + keyboard,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHandle) ...[
                  ExcludeSemantics(
                    child: Center(
                      child: Container(
                        width: DoxoraSizes.sheetHandleWidth,
                        height: DoxoraSizes.sheetHandleHeight,
                        decoration: BoxDecoration(
                          color: colors.borderStrong,
                          borderRadius: BorderRadius.circular(
                            DoxoraRadius.full,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: DoxoraSizes.sheetGap),
                ],
                // The title scrolls with the content, so a very long one never
                // leaves the content without room.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (title != null) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: DoxoraSizes.gutterWide,
                            ),
                            child: Semantics(
                              header: true,
                              child: Text(
                                title!,
                                style: styles.title.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: DoxoraSizes.sheetGap),
                        ],
                        child,
                      ],
                    ),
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

/// Shows a modal bottom sheet and completes with what it is closed with
/// (`Navigator.pop(context, value)`), or null when it is dragged or tapped
/// away.
///
/// It slides up in the moderate duration and down in the base one (instantly
/// with reduced motion), over the overlay scrim. [builder] makes the content;
/// the face, the handle and the title are drawn here.
Future<T?> showDoxoraBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  bool showHandle = true,
}) {
  final motion = DoxoraMotionTheme.of(context);
  final colors = DoxoraColorsTheme.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // The face is drawn by DoxoraBottomSheet, so its shadow is not clipped.
    backgroundColor: colors.bgSurface.withValues(alpha: 0),
    elevation: 0,
    // Not clipped: the shadow of the face lies outside it.
    clipBehavior: Clip.none,
    barrierColor: colors.overlayScrim,
    sheetAnimationStyle: AnimationStyle(
      duration: motion.moderate,
      reverseDuration: motion.base,
    ),
    builder: (sheetContext) => DoxoraBottomSheet(
      title: title,
      showHandle: showHandle,
      child: builder(sheetContext),
    ),
  );
}

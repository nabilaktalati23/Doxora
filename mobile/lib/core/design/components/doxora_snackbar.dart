import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// How a snackbar ended.
enum DoxoraSnackbarOutcome {
  /// The person pressed the action (Undo).
  undone,

  /// The time ran out with no press.
  timedOut,

  /// Anything else: swiped away, replaced by another snackbar, or removed with
  /// its screen.
  dismissed,
}

/// Shows a snackbar: a short message, and an action such as Undo, floating
/// above the content for 4 seconds.
///
/// One snackbar at a time: showing a new one removes the one on screen (which
/// ends as [DoxoraSnackbarOutcome.dismissed]). With an action, [onAction] runs
/// the moment it is pressed, once, and the snackbar closes. The returned future
/// completes when the snackbar has closed, so a caller that deletes with undo
/// does the real delete for every outcome except [DoxoraSnackbarOutcome.undone].
///
/// The time is the token `motion.timing.snackbar`; reduced motion removes the
/// slide, not the time. With a screen reader on, the snackbar stays until it is
/// dismissed or its action is pressed, because four seconds is too short to
/// find a button by swiping.
///
/// [message] and [actionLabel] come from the caller, never from here. Needs a
/// `ScaffoldMessenger` above [context], as `MaterialApp` provides.
Future<DoxoraSnackbarOutcome> showDoxoraSnackbar(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
}) async {
  assert(
    (actionLabel == null) == (onAction == null),
    'An action needs both a label and a callback.',
  );
  final messenger = ScaffoldMessenger.of(context);
  final motion = DoxoraMotionTheme.of(context);
  final colors = DoxoraColorsTheme.of(context);
  messenger.removeCurrentSnackBar(reason: SnackBarClosedReason.remove);
  var pressed = false;
  final controller = messenger.showSnackBar(
    SnackBar(
      // The bar is drawn by [_SnackbarContent] so that its shadow is not
      // clipped; the snack bar around it is invisible.
      backgroundColor: colors.bgCanvas.withValues(alpha: 0),
      elevation: 0,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.none,
      duration: motion.snackbar,
      persist: MediaQuery.accessibleNavigationOf(context),
      content: _SnackbarContent(
        message: message,
        actionLabel: actionLabel,
        onAction: onAction == null
            ? null
            : () {
                // A second press during the exit does nothing.
                if (pressed) return;
                pressed = true;
                onAction();
                messenger.hideCurrentSnackBar(
                  reason: SnackBarClosedReason.action,
                );
              },
      ),
    ),
    snackBarAnimationStyle: AnimationStyle(
      duration: motion.base,
      reverseDuration: motion.fast,
    ),
  );
  final reason = await controller.closed;
  return switch (reason) {
    SnackBarClosedReason.action => DoxoraSnackbarOutcome.undone,
    SnackBarClosedReason.timeout => DoxoraSnackbarOutcome.timedOut,
    _ => DoxoraSnackbarOutcome.dismissed,
  };
}

class _SnackbarContent extends StatelessWidget {
  const _SnackbarContent({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shadows = DoxoraElevationTheme.of(context).floating;
    final theme = SnackBarTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.backgroundColor,
        borderRadius: BorderRadius.circular(DoxoraRadius.md),
        boxShadow: shadows,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: DoxoraSizes.touchTarget,
          maxWidth: DoxoraSizes.overlayMaxWidth,
        ),
        child: LayoutBuilder(
          builder: (context, box) => Padding(
            padding: const EdgeInsetsDirectional.only(start: DoxoraSpacing.s4),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: DoxoraSpacing.s3,
                    ),
                    child: Text(
                      message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.contentTextStyle,
                    ),
                  ),
                ),
                if (actionLabel != null)
                  // A long label takes at most half the bar, then wraps.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                    child: TextButton(
                      onPressed: onAction,
                      style: ButtonStyle(
                        foregroundColor: WidgetStatePropertyAll(
                          colors.accentMarker,
                        ),
                        // The state layers of the token file, in amber.
                        overlayColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.pressed)) {
                            return colors.accentMarker.withValues(
                              alpha: DoxoraStateLayer.pressed,
                            );
                          }
                          if (states.contains(WidgetState.focused)) {
                            return colors.accentMarker.withValues(
                              alpha: DoxoraStateLayer.focus,
                            );
                          }
                          if (states.contains(WidgetState.hovered)) {
                            return colors.accentMarker.withValues(
                              alpha: DoxoraStateLayer.hover,
                            );
                          }
                          return null;
                        }),
                      ),
                      child: Text(
                        actionLabel!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: styles.labelLarge.copyWith(
                          color: colors.accentMarker,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: DoxoraSpacing.s4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

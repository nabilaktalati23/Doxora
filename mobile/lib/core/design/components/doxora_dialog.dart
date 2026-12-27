import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// A dialog: a title, a message, a way out (cancel) and a confirmation, on the
/// surface colour with the modal shadow.
///
/// Doxora keeps dialogs for the one thing that cannot be undone, deleting for
/// good (everything else deletes with an undo snackbar), so the only way to
/// show one is [showDoxoraDeleteDialog], whose confirmation is the red button
/// and whose first focus is on Cancel. The widget is public so it can be laid
/// out and tested on its own.
///
/// Every text comes from the caller. A long message scrolls inside the dialog
/// and the buttons wrap to a second row when the text is large.
class DoxoraDialog extends StatelessWidget {
  const DoxoraDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    required this.onCancel,
    this.destructive = true,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  /// The confirmation is the red button (a delete); otherwise the Petrol one.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shadows = DoxoraElevationTheme.of(context).modal;
    return Dialog(
      // The surface and its shadow are drawn below, so the shadow is not
      // clipped by the dialog's own material.
      backgroundColor: colors.bgSurface.withValues(alpha: 0),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: title,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(DoxoraRadius.lg),
            boxShadow: shadows,
          ),
          child: Padding(
            padding: const EdgeInsets.all(DoxoraSpacing.s6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The title and the message scroll together, so a very long text
                // never pushes the buttons off the screen.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: styles.title.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: DoxoraSpacing.s3),
                        Text(
                          message,
                          style: styles.body.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: DoxoraSpacing.s6),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: DoxoraSpacing.s2,
                  runSpacing: DoxoraSpacing.s2,
                  children: [
                    // Cancel first, and in focus: the safe choice.
                    DoxoraButton(
                      label: cancelLabel,
                      kind: DoxoraButtonKind.text,
                      autofocus: true,
                      onPressed: onCancel,
                    ),
                    DoxoraButton(
                      label: confirmLabel,
                      kind: destructive
                          ? DoxoraButtonKind.danger
                          : DoxoraButtonKind.primary,
                      onPressed: onConfirm,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks to confirm deleting for good. Completes with `true` only when the
/// person presses the confirmation; Cancel, a tap outside the dialog and the
/// back gesture all complete with `false`.
///
/// The dialog fades in while growing from 92% (the token `dialogScaleFrom`), and
/// only fades with reduced motion.
Future<bool> showDoxoraDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
}) async {
  final motion = DoxoraMotionTheme.of(context);
  final colors = DoxoraColorsTheme.of(context);
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: colors.overlayScrim,
    transitionDuration: motion.moderate,
    pageBuilder: (dialogContext, _, _) => DoxoraDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      onConfirm: () => Navigator.of(dialogContext).pop(true),
      onCancel: () => Navigator.of(dialogContext).pop(false),
    ),
    transitionBuilder: (context, animation, _, child) {
      final enter = CurvedAnimation(
        parent: animation,
        curve: motion.enter,
        reverseCurve: motion.exit,
      );
      return FadeTransition(
        opacity: enter,
        child: motion.reduced
            ? child
            : ScaleTransition(
                scale: Tween<double>(
                  begin: motion.dialogScaleFrom,
                  end: 1,
                ).animate(enter),
                child: child,
              ),
      );
    },
  );
  return result ?? false;
}

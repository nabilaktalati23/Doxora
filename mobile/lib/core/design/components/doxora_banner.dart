import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The banner of a failed operation: a light red bar with the alert icon, what
/// went wrong in a bold line and a sentence under it, and optionally an action
/// ("Try again") and a close button.
///
/// It slides down 12 dp while it fades in over the base duration, and its icon
/// settles from 80% to 100% (nothing moves with reduced motion). It stays until
/// the person dismisses it or the failure is resolved: it never disappears by
/// itself, and a screen reader is told when it appears. Put it where it should
/// sit; the caller removes it in [onDismiss].
///
/// The texts come from the caller. Colour, icon and words always carry the
/// meaning, never the motion.
class DoxoraBanner extends StatelessWidget {
  const DoxoraBanner({
    super.key,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.dismissLabel,
    this.onDismiss,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'An action needs both a label and a callback.',
       ),
       assert(
         (dismissLabel == null) == (onDismiss == null),
         'A close button needs both its name and a callback.',
       );

  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The name of the close button for a screen reader (it has no text).
  final String? dismissLabel;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final onContainer = colors.errorOnContainer;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: motion.base,
      curve: motion.enter,
      builder: (context, arrive, child) => Opacity(
        opacity: arrive,
        child: Transform.translate(
          offset: Offset(0, -motion.bannerSlide * (1 - arrive)),
          child: child,
        ),
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.errorContainer,
            borderRadius: BorderRadius.circular(DoxoraRadius.sm),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: DoxoraSpacing.s3,
              end: onDismiss == null ? DoxoraSpacing.s3 : DoxoraSpacing.s1,
              top: DoxoraSpacing.s3,
              bottom: actionLabel == null ? DoxoraSpacing.s3 : DoxoraSpacing.s1,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: motion.bannerIconFrom, end: 1),
                    duration: motion.base,
                    curve: motion.settle,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: DoxoraIcon(
                      DoxoraIcons.alert,
                      size: DoxoraSizes.iconSmall,
                      color: colors.errorSolid,
                    ),
                  ),
                ),
                const SizedBox(width: DoxoraSpacing.s2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The title and the sentence are read as one.
                      Semantics(
                        container: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: styles.labelLarge.copyWith(
                                color: onContainer,
                              ),
                            ),
                            if (message != null)
                              Text(
                                message!,
                                style: styles.bodySmall.copyWith(
                                  color: onContainer,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (actionLabel != null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: onAction,
                            style: ButtonStyle(
                              foregroundColor: WidgetStatePropertyAll(
                                onContainer,
                              ),
                              // The state layers of the token file, in the
                              // colour of the text.
                              overlayColor: WidgetStateProperty.resolveWith((
                                states,
                              ) {
                                if (states.contains(WidgetState.pressed)) {
                                  return onContainer.withValues(
                                    alpha: DoxoraStateLayer.pressed,
                                  );
                                }
                                if (states.contains(WidgetState.focused)) {
                                  return onContainer.withValues(
                                    alpha: DoxoraStateLayer.focus,
                                  );
                                }
                                if (states.contains(WidgetState.hovered)) {
                                  return onContainer.withValues(
                                    alpha: DoxoraStateLayer.hover,
                                  );
                                }
                                return null;
                              }),
                            ),
                            child: Text(
                              actionLabel!,
                              style: styles.labelLarge.copyWith(
                                color: onContainer,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (onDismiss != null)
                  DoxoraIconButton(
                    icon: DoxoraIcons.close,
                    semanticLabel: dismissLabel!,
                    small: true,
                    onPressed: onDismiss,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

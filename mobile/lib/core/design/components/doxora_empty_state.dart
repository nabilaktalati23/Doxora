import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_arrival.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// What a screen shows when there is nothing to list yet, or nothing was found:
/// an icon on a light Petrol disc, a title, a sentence, and optionally the one
/// action that fills it ("Scan a document").
///
/// It is honest: it says what is missing and what to do, nothing else. The
/// texts come from the caller. The content is centred and at most 360 dp wide;
/// it scrolls when the room is short or the text is large.
class DoxoraEmptyState extends StatelessWidget {
  const DoxoraEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'An action needs both a label and a callback.',
       );

  final DoxoraIconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return _StateLayout(
      icon: icon,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      disc: colors.brandPrimaryContainer,
      glyph: colors.brandOnPrimaryContainer,
      announce: false,
      shake: false,
    );
  }
}

/// What a screen shows when it could not load or do something: the same layout
/// as [DoxoraEmptyState], on a light red disc with the alert icon, and a
/// "Try again" kind of action. It says what went wrong and how to go on; it
/// never blames the person. A screen reader is told when it appears.
class DoxoraErrorState extends StatelessWidget {
  const DoxoraErrorState({
    super.key,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.icon,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'An action needs both a label and a callback.',
       );

  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The alert icon unless another one says it better.
  final DoxoraIconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return _StateLayout(
      icon: icon ?? DoxoraIcons.alert,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      disc: colors.errorContainer,
      glyph: colors.errorSolid,
      announce: true,
      shake: true,
    );
  }
}

class _StateLayout extends StatelessWidget {
  const _StateLayout({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.disc,
    required this.glyph,
    required this.announce,
    required this.shake,
  });

  final DoxoraIconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color disc;
  final Color glyph;
  final bool announce;

  /// Whether the icon makes one small shake when it arrives (a failure).
  final bool shake;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final content = Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: announce,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DoxoraSizes.gutterWide,
          vertical: DoxoraSpacing.s6,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DoxoraSizes.overlayMaxWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Center(
                  child: DoxoraArrival(
                    shake: shake,
                    child: Container(
                      width: DoxoraSizes.stateIconTile,
                      height: DoxoraSizes.stateIconTile,
                      decoration: BoxDecoration(
                        color: disc,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: DoxoraIcon(
                          icon,
                          size: DoxoraSizes.iconLarge,
                          color: glyph,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: DoxoraSpacing.s5),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: styles.headline.copyWith(color: colors.textPrimary),
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: DoxoraSpacing.s2),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: styles.body.copyWith(color: colors.textSecondary),
                ),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: DoxoraSpacing.s6),
                Center(
                  child: DoxoraButton(label: actionLabel!, onPressed: onAction),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    // The whole state fades up as it arrives.
    final arriving = DoxoraAppear(rise: 10, child: content);
    return LayoutBuilder(
      builder: (context, box) {
        // In a list (no height to fill) it is just the content; in a screen it
        // is centred, and scrolls if it is taller than the screen.
        if (!box.hasBoundedHeight) return Center(child: arriving);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Center(child: arriving),
          ),
        );
      },
    );
  }
}

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The four kinds of button of the design.
enum DoxoraButtonKind {
  /// The one main action of a screen: Petrol, white text.
  primary,

  /// A secondary action: the light Petrol container.
  tonal,

  /// The quietest: text only, for Cancel and links.
  text,

  /// A destructive action: the error colour, white text. Only for the
  /// confirmation of a permanent delete.
  danger,
}

/// The sizes of a button: 48 dp, 40 dp, and the 54 dp one that spans a screen.
enum DoxoraButtonSize { regular, small, large }

/// A button of the identity: shape, size, colours and type from the tokens,
/// the press scale of the motion primitives, and an optional icon.
///
/// It is Material's `FilledButton`, `FilledButton.tonal` or `TextButton` with
/// the component theme (`DoxoraComponentThemes`), so a disabled button, the
/// focus ring and the screen reader all behave as Material's. Only the size
/// variants, the exact state layers and the press scale are added here.
///
/// A button with no [onPressed] is disabled and looks it. [label] is the
/// visible text; it comes from the caller, never from here.
class DoxoraButton extends StatelessWidget {
  const DoxoraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = DoxoraButtonKind.primary,
    this.size = DoxoraButtonSize.regular,
    this.icon,
    this.expand = false,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final DoxoraButtonKind kind;
  final DoxoraButtonSize size;

  /// An icon before the label, at the small icon size.
  final DoxoraIconData? icon;

  /// Take the whole width: the wide button at the foot of a screen.
  final bool expand;

  /// Take the focus when it first appears (the safe choice of a dialog).
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final foreground = switch (kind) {
      DoxoraButtonKind.primary => colors.brandOnPrimary,
      DoxoraButtonKind.tonal => colors.brandOnPrimaryContainer,
      DoxoraButtonKind.text => colors.brandPrimary,
      DoxoraButtonKind.danger => colors.errorOnSolid,
    };
    final height = switch (size) {
      DoxoraButtonSize.regular => DoxoraSizes.button,
      DoxoraButtonSize.small => DoxoraSizes.buttonSmall,
      DoxoraButtonSize.large => DoxoraSizes.buttonLarge,
    };
    final padding = switch ((kind, size)) {
      (DoxoraButtonKind.text, _) => DoxoraSizes.buttonTextPadding,
      (_, DoxoraButtonSize.small) => DoxoraSizes.buttonSmallPadding,
      _ => DoxoraSizes.buttonPadding,
    };
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : 0, height),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsetsDirectional.symmetric(horizontal: padding),
      ),
      // A disabled button keeps the quiet look of the theme.
      backgroundColor: kind == DoxoraButtonKind.danger
          ? WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? colors.bgSurfaceAlt
                  : colors.errorSolid,
            )
          : null,
      // The state layers of the token file, in the colour of the content.
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return foreground.withValues(alpha: DoxoraStateLayer.pressed);
        }
        if (states.contains(WidgetState.focused)) {
          return foreground.withValues(alpha: DoxoraStateLayer.focus);
        }
        if (states.contains(WidgetState.hovered)) {
          return foreground.withValues(alpha: DoxoraStateLayer.hover);
        }
        return null;
      }),
    );
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          DoxoraIcon(icon!, size: DoxoraSizes.iconSmall),
          const SizedBox(width: DoxoraSpacing.s2),
        ],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    final button = switch (kind) {
      DoxoraButtonKind.primary || DoxoraButtonKind.danger => FilledButton(
        onPressed: onPressed,
        style: style,
        autofocus: autofocus,
        child: child,
      ),
      DoxoraButtonKind.tonal => FilledButton.tonal(
        onPressed: onPressed,
        style: style,
        autofocus: autofocus,
        child: child,
      ),
      DoxoraButtonKind.text => TextButton(
        onPressed: onPressed,
        style: style,
        autofocus: autofocus,
        child: child,
      ),
    };
    return DoxoraPressFeedback(enabled: onPressed != null, child: button);
  }
}

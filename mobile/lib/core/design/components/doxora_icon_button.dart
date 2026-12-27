import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// A round button that holds one icon, 48 dp or the quieter 40 dp.
///
/// [semanticLabel] is required: an icon alone says nothing to a screen reader.
/// It is also the tooltip, so a long press names the button. The label comes
/// from the caller, in the language of the app.
class DoxoraIconButton extends StatelessWidget {
  const DoxoraIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.small = false,
    this.active = false,
    this.iconSize,
  });

  final DoxoraIconData icon;
  final String semanticLabel;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// The 40 dp button, with the secondary text colour, for dense bars.
  final bool small;

  /// Fills the icon, for the four icons that have an active form.
  final bool active;

  /// The icon's side in dp; the icon size of the theme when null.
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final side = small ? DoxoraSizes.buttonSmall : DoxoraSizes.touchTarget;
    final foreground = small ? colors.textSecondary : colors.textPrimary;
    return DoxoraPressFeedback(
      enabled: onPressed != null,
      child: IconButton(
        onPressed: onPressed,
        tooltip: semanticLabel,
        icon: DoxoraIcon(icon, active: active, size: iconSize),
        style: IconButton.styleFrom(
          foregroundColor: foreground,
          fixedSize: Size.square(side),
          minimumSize: Size.square(side),
          overlayColor: foreground,
        ),
      ),
    );
  }
}

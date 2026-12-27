import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/home/presentation/home_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// One tool of the shortcut row.
class ToolShortcut {
  const ToolShortcut({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final DoxoraIconData icon;

  /// Already in the language of the app.
  final String label;
  final VoidCallback onPressed;
}

/// A row of tools, each a rounded tile with its icon and its name under it.
///
/// The tools share the width equally and their names wrap, so a long name in
/// another language, or a larger text size, makes the row taller instead of
/// being cut. Each tool, tile and name together, is one button.
class ToolShortcutsRow extends StatelessWidget {
  const ToolShortcutsRow({super.key, required this.tools});

  final List<ToolShortcut> tools;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < tools.length; i++) ...[
            if (i > 0) const SizedBox(width: DoxoraSpacing.s2),
            Expanded(child: _ToolShortcutButton(tool: tools[i])),
          ],
        ],
      ),
    );
  }
}

class _ToolShortcutButton extends StatelessWidget {
  const _ToolShortcutButton({required this.tool});

  final ToolShortcut tool;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shape = BorderRadius.circular(DoxoraRadius.md);
    return Semantics(
      button: true,
      label: tool.label,
      excludeSemantics: true,
      onTap: tool.onPressed,
      child: DoxoraPressFeedback(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: tool.onPressed,
            borderRadius: shape,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Ink(
                  width: HomeMetrics.toolTile,
                  height: HomeMetrics.toolTile,
                  decoration: BoxDecoration(
                    color: colors.bgSurface,
                    borderRadius: shape,
                    border: Border.all(
                      color: colors.borderSubtle,
                      width: DoxoraSizes.outlineWidth,
                    ),
                  ),
                  child: Center(
                    child: DoxoraIcon(
                      tool.icon,
                      size: HomeMetrics.toolIcon,
                      color: colors.brandPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: DoxoraSpacing.s2),
                Text(
                  tool.label,
                  textAlign: TextAlign.center,
                  style: styles.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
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

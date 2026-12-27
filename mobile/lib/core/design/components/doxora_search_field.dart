import 'package:document_app/core/design/components/doxora_collapsed_decoration.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The search field of the design: a 52 dp surface with the search icon, the
/// typed text, and a round clear button once there is text. On focus the
/// outline becomes a 2 dp Petrol ring.
///
/// [hint] and [clearLabel] come from the caller, in the language of the app.
/// The clear button is drawn 28 dp wide inside a 48 dp touch target. It empties
/// the field and calls [onChanged] with an empty string, then [onCleared].
class DoxoraSearchField extends StatefulWidget {
  const DoxoraSearchField({
    super.key,
    required this.hint,
    required this.clearLabel,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.autofocus = false,
  });

  final String hint;

  /// What a screen reader says for the clear button.
  final String clearLabel;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCleared;
  final bool autofocus;

  @override
  State<DoxoraSearchField> createState() => _DoxoraSearchFieldState();
}

class _DoxoraSearchFieldState extends State<DoxoraSearchField> {
  TextEditingController? _ownController;
  FocusNode? _ownNode;
  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());
  bool _focused = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_textChanged);
    _node.addListener(_focusChanged);
    _hasText = _controller.text.isNotEmpty;
    _focused = _node.hasFocus;
  }

  @override
  void didUpdateWidget(DoxoraSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownController)?.removeListener(_textChanged);
      _controller.addListener(_textChanged);
      _hasText = _controller.text.isNotEmpty;
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownNode)?.removeListener(_focusChanged);
      _node.addListener(_focusChanged);
      _focused = _node.hasFocus;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_textChanged);
    _node.removeListener(_focusChanged);
    _ownController?.dispose();
    _ownNode?.dispose();
    super.dispose();
  }

  void _textChanged() {
    final hasText = _controller.text.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  void _focusChanged() {
    if (_focused != _node.hasFocus) setState(() => _focused = _node.hasFocus);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onCleared?.call();
    _node.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final shape = BorderRadius.circular(DoxoraRadius.md);
    return AnimatedContainer(
      duration: motion.fast,
      curve: motion.standard,
      height: DoxoraSizes.field,
      padding: const EdgeInsetsDirectional.only(start: DoxoraSpacing.s4),
      decoration: BoxDecoration(color: colors.bgSurface, borderRadius: shape),
      foregroundDecoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(
          color: _focused ? colors.brandPrimary : colors.borderStrong,
          width: _focused ? DoxoraSizes.focusRing : DoxoraSizes.outlineWidth,
        ),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: DoxoraIcon(
              DoxoraIcons.search,
              size: DoxoraSizes.searchIcon,
              color: _focused ? colors.brandPrimary : colors.textSecondary,
            ),
          ),
          const SizedBox(width: DoxoraSpacing.s3),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _node,
              autofocus: widget.autofocus,
              textInputAction: TextInputAction.search,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              cursorColor: colors.brandPrimary,
              style: styles.body.copyWith(color: colors.textPrimary),
              decoration: doxoraCollapsedDecoration(
                hint: widget.hint,
                hintStyle: styles.body.copyWith(color: colors.textTertiary),
              ),
            ),
          ),
          if (_hasText)
            Semantics(
              button: true,
              label: widget.clearLabel,
              excludeSemantics: true,
              onTap: _clear,
              child: InkResponse(
                onTap: _clear,
                radius: DoxoraSizes.touchTarget / 2,
                child: SizedBox(
                  width: DoxoraSizes.touchTarget,
                  height: DoxoraSizes.touchTarget,
                  child: Center(
                    child: Container(
                      width: DoxoraSizes.searchClear,
                      height: DoxoraSizes.searchClear,
                      decoration: BoxDecoration(
                        color: colors.bgSurfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: DoxoraIcon(
                          DoxoraIcons.close,
                          size: DoxoraSizes.clearIcon,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: DoxoraSpacing.s4),
        ],
      ),
    );
  }
}

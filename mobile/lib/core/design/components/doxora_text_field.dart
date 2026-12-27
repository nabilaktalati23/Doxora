import 'package:document_app/core/design/components/doxora_collapsed_decoration.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/services.dart' show TextInputFormatter, TextInputType;
import 'package:material_ui/material_ui.dart';

/// The text field of the design: a surface with its small label above the
/// text, a 1 dp outline that becomes a 2 dp Petrol ring on focus, and a red
/// ring with a message below when [errorText] is set.
///
/// The label and the error text come from the caller. The ring is painted over
/// the field and never moves the text.
class DoxoraTextField extends StatefulWidget {
  const DoxoraTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.obscureText = false,
    this.enabled = true,
    this.maxLines = 1,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final bool enabled;
  final int? maxLines;
  final bool autofocus;

  @override
  State<DoxoraTextField> createState() => _DoxoraTextFieldState();
}

class _DoxoraTextFieldState extends State<DoxoraTextField> {
  FocusNode? _own;
  FocusNode get _node => widget.focusNode ?? (_own ??= FocusNode());
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _node.addListener(_changed);
    _focused = _node.hasFocus;
  }

  @override
  void didUpdateWidget(DoxoraTextField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _own)?.removeListener(_changed);
      _node.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  void _changed() {
    if (_focused != _node.hasFocus) setState(() => _focused = _node.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final hasError = widget.errorText != null;
    final ringColor = hasError
        ? colors.errorSolid
        : _focused
        ? colors.brandPrimary
        : colors.borderStrong;
    final ringWidth = _focused
        ? DoxoraSizes.focusRing
        : DoxoraSizes.outlineWidth;
    final shape = BorderRadius.circular(DoxoraRadius.md);
    final enabled = widget.enabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _node.requestFocus : null,
          child: AnimatedContainer(
            duration: motion.fast,
            curve: motion.standard,
            padding: const EdgeInsetsDirectional.fromSTEB(
              DoxoraSpacing.s4,
              DoxoraSizes.fieldPaddingTop,
              DoxoraSpacing.s4,
              DoxoraSizes.fieldPaddingBottom,
            ),
            decoration: BoxDecoration(
              color: enabled ? colors.bgSurface : colors.bgSurfaceAlt,
              borderRadius: shape,
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: shape,
              border: Border.all(
                color: enabled ? ringColor : colors.borderSubtle,
                width: ringWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    widget.label,
                    style: styles.caption.copyWith(
                      color: _focused && !hasError
                          ? colors.brandPrimary
                          : colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: DoxoraSizes.fieldLabelGap),
                Semantics(
                  label: widget.label,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _node,
                    enabled: enabled,
                    autofocus: widget.autofocus,
                    obscureText: widget.obscureText,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    inputFormatters: widget.inputFormatters,
                    maxLines: widget.maxLines,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: colors.brandPrimary,
                    style: styles.body.copyWith(
                      color: enabled ? colors.textPrimary : colors.textTertiary,
                    ),
                    decoration: doxoraCollapsedDecoration(
                      hint: widget.hint,
                      hintStyle: styles.body.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: DoxoraSpacing.s1,
              start: DoxoraSpacing.s4,
            ),
            child: Text(
              widget.errorText!,
              style: styles.caption.copyWith(color: colors.errorSolid),
            ),
          ),
      ],
    );
  }
}

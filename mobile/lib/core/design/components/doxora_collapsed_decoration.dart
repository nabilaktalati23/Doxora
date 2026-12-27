import 'package:material_ui/material_ui.dart';

/// The decoration of a bare text input inside the design's own field frame.
///
/// The frame (surface, outline, ring) is drawn by the component, so the input
/// must add nothing of its own: no fill, no border in any state (the theme
/// gives Material's text fields their outline, and a collapsed decoration
/// would otherwise pick it up) and no padding.
InputDecoration doxoraCollapsedDecoration({
  required String? hint,
  required TextStyle hintStyle,
}) {
  return InputDecoration(
    isCollapsed: true,
    filled: false,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    contentPadding: EdgeInsets.zero,
    hintText: hint,
    hintStyle: hintStyle,
  );
}

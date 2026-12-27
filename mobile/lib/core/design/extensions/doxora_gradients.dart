import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The gradients of the identity. Petrol only, built from the palette: a lighter
/// start (the brand colour with a little of its light tint), the brand colour in
/// the middle and a deeper end. It is the same in light and dark mode, because a
/// fill with white on it needs the same contrast in both.
abstract final class DoxoraGradients {
  /// The brand gradient of the main actions, badges and the person's bubble.
  static final LinearGradient brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.lerp(DoxoraPalette.petrol700, DoxoraPalette.petrol300, 0.2)!,
      DoxoraPalette.petrol700,
      Color.lerp(DoxoraPalette.petrol700, DoxoraPalette.petrol800, 0.7)!,
    ],
    stops: const [0, 0.55, 1],
  );

  /// The soft shadow under something filled with the brand gradient.
  static List<BoxShadow> get brandLift => [
    BoxShadow(
      color: DoxoraPalette.petrol700.withValues(alpha: 0.22),
      blurRadius: 16,
      offset: const Offset(0, 7),
      spreadRadius: -5,
    ),
  ];
}

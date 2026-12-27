import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_gradients.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// How a notice, a status or a problem looks: the same four tones everywhere in
/// the assistant, so that a network problem never looks like a server problem.
enum AssistantTone {
  /// Everything is fine (connected, ready).
  ok,

  /// Something to know or do, nothing broken (an access code to enter).
  info,

  /// The way to the service is down; it may come back (no connection).
  warning,

  /// The service or the document failed.
  error,
}

/// The look of the assistant screens: a navy ink for the text that matters, the
/// Petrol of the brand for fills, Amber only to mark a moment (a spark, a step in
/// progress), soft cards and one calm gradient. Every colour comes from the
/// design tokens or is a shade of them, and each has a dark-mode pair.
@immutable
class AssistantStyle {
  const AssistantStyle._({required this.dark, required this.colors});

  factory AssistantStyle.of(BuildContext context) => AssistantStyle._(
    dark: Theme.of(context).brightness == Brightness.dark,
    colors: DoxoraColorsTheme.of(context),
  );

  final bool dark;
  final DoxoraColorSet colors;

  // ---- text --------------------------------------------------------------

  /// Headings and the words that carry the meaning: navy in light mode.
  Color get ink => dark ? colors.textPrimary : const Color(0xFF0F2742);

  Color get textSecondary => colors.textSecondary;
  Color get textTertiary => colors.textTertiary;

  // ---- brand -------------------------------------------------------------

  /// The brand colour as a fill, the same in both modes.
  Color get petrol => DoxoraPalette.petrol700;

  /// The brand colour as ink on the canvas (lighter in dark mode).
  Color get petrolInk => colors.brandPrimary;

  /// A quiet Petrol tint for chips, tiles and the bubble of the person.
  Color get petrolSoft => dark
      ? DoxoraPalette.petrol300.withValues(alpha: 0.14)
      : DoxoraPalette.petrol100;

  /// The marker colour. Used only to mark a moment: a spark, the step that is
  /// being done, the burst of a success. Never for text or large surfaces.
  Color get amber => DoxoraPalette.marker500;

  // ---- surfaces ----------------------------------------------------------

  Color get canvas => colors.bgCanvas;
  Color get surface => colors.bgSurface;
  Color get surfaceStrong => colors.bgSurfaceStrong;
  Color get border => colors.borderSubtle;

  /// The Petrol gradient of the main actions, the person's bubble and the badges.
  LinearGradient get primaryGradient => DoxoraGradients.brand;

  /// The gradient under everything: a cool Petrol tint at the top that fades into
  /// the canvas.
  LinearGradient get backdropGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      dark ? const Color(0xFF0E3238) : const Color(0xFFD9EDEF),
      dark ? const Color(0xFF0B1B1E) : const Color(0xFFEAF4F4),
      colors.bgCanvas,
    ],
    stops: const [0, 0.38, 0.78],
  );

  /// The soft shadow of a card: a long Petrol-tinted one and a short neutral one.
  List<BoxShadow> get cardShadow => dark
      ? const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 26,
            offset: Offset(0, 10),
            spreadRadius: -6,
          ),
        ]
      : [
          BoxShadow(
            color: DoxoraPalette.petrol700.withValues(alpha: 0.11),
            blurRadius: 30,
            offset: const Offset(0, 12),
            spreadRadius: -8,
          ),
          const BoxShadow(
            color: Color(0x0A0F2742),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ];

  /// A lighter shadow for small things (a button, a bubble).
  List<BoxShadow> get liftShadow => dark
      ? const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 14,
            offset: Offset(0, 6),
            spreadRadius: -4,
          ),
        ]
      : [
          BoxShadow(
            color: DoxoraPalette.petrol700.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 7),
            spreadRadius: -5,
          ),
        ];

  /// A white (or night) card with a hairline and the soft shadow.
  BoxDecoration card({double radius = 24, Color? color}) => BoxDecoration(
    color: color ?? surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
    boxShadow: cardShadow,
  );

  // ---- tones -------------------------------------------------------------

  /// The three colours of a [tone]: the soft background, the ink on it, and the
  /// solid accent (an icon, a dot).
  ({Color background, Color ink, Color accent}) tone(AssistantTone tone) =>
      switch (tone) {
        AssistantTone.ok => (
          background: colors.successContainer,
          ink: colors.successOnContainer,
          accent: colors.successSolid,
        ),
        AssistantTone.info => (
          background: colors.infoContainer,
          ink: colors.infoOnContainer,
          accent: colors.infoSolid,
        ),
        AssistantTone.warning => (
          background: colors.warningContainer,
          ink: colors.warningOnContainer,
          accent: colors.warningSolid,
        ),
        AssistantTone.error => (
          background: colors.errorContainer,
          ink: colors.errorOnContainer,
          accent: colors.errorSolid,
        ),
      };
}

/// The calm gradient behind an assistant screen.
class AssistantBackdrop extends StatelessWidget {
  const AssistantBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: style.backdropGradient),
      child: child,
    );
  }
}

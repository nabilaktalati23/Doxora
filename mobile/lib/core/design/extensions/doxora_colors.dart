import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// Every semantic colour of Doxora for the current mode, through the theme.
///
/// Material's [ColorScheme] has no place for several of them (the Amber
/// accent, the status colours, the camera chrome, the border levels), so they
/// are read from here: `DoxoraColorsTheme.of(context).accentMarker`.
@immutable
final class DoxoraColorsTheme extends ThemeExtension<DoxoraColorsTheme> {
  const DoxoraColorsTheme(this.colors);

  final DoxoraColorSet colors;

  /// The colours of the theme above [context].
  static DoxoraColorSet of(BuildContext context) {
    final extension = Theme.of(context).extension<DoxoraColorsTheme>();
    assert(extension != null, 'The theme has no DoxoraColorsTheme.');
    return extension!.colors;
  }

  @override
  DoxoraColorsTheme copyWith({DoxoraColorSet? colors}) =>
      DoxoraColorsTheme(colors ?? this.colors);

  @override
  DoxoraColorsTheme lerp(DoxoraColorsTheme? other, double t) {
    if (other == null) return this;
    return DoxoraColorsTheme(_lerp(colors, other.colors, t));
  }

  // Written out in full on purpose: a colour added to the token file makes
  // this fail to compile until it is listed here.
  static DoxoraColorSet _lerp(DoxoraColorSet a, DoxoraColorSet b, double t) {
    return DoxoraColorSet(
      bgCanvas: Color.lerp(a.bgCanvas, b.bgCanvas, t)!,
      bgSurface: Color.lerp(a.bgSurface, b.bgSurface, t)!,
      bgSurfaceAlt: Color.lerp(a.bgSurfaceAlt, b.bgSurfaceAlt, t)!,
      bgSurfaceStrong: Color.lerp(a.bgSurfaceStrong, b.bgSurfaceStrong, t)!,
      borderStrong: Color.lerp(a.borderStrong, b.borderStrong, t)!,
      borderDefault: Color.lerp(a.borderDefault, b.borderDefault, t)!,
      borderSubtle: Color.lerp(a.borderSubtle, b.borderSubtle, t)!,
      textPrimary: Color.lerp(a.textPrimary, b.textPrimary, t)!,
      textSecondary: Color.lerp(a.textSecondary, b.textSecondary, t)!,
      textTertiary: Color.lerp(a.textTertiary, b.textTertiary, t)!,
      brandPrimary: Color.lerp(a.brandPrimary, b.brandPrimary, t)!,
      brandOnPrimary: Color.lerp(a.brandOnPrimary, b.brandOnPrimary, t)!,
      brandPrimaryContainer: Color.lerp(
        a.brandPrimaryContainer,
        b.brandPrimaryContainer,
        t,
      )!,
      brandOnPrimaryContainer: Color.lerp(
        a.brandOnPrimaryContainer,
        b.brandOnPrimaryContainer,
        t,
      )!,
      brandHero: Color.lerp(a.brandHero, b.brandHero, t)!,
      brandOnHero: Color.lerp(a.brandOnHero, b.brandOnHero, t)!,
      accentMarker: Color.lerp(a.accentMarker, b.accentMarker, t)!,
      accentOnMarker: Color.lerp(a.accentOnMarker, b.accentOnMarker, t)!,
      accentMarkerContainer: Color.lerp(
        a.accentMarkerContainer,
        b.accentMarkerContainer,
        t,
      )!,
      accentOnMarkerContainer: Color.lerp(
        a.accentOnMarkerContainer,
        b.accentOnMarkerContainer,
        t,
      )!,
      accentMarkerInk: Color.lerp(a.accentMarkerInk, b.accentMarkerInk, t)!,
      successSolid: Color.lerp(a.successSolid, b.successSolid, t)!,
      successOnSolid: Color.lerp(a.successOnSolid, b.successOnSolid, t)!,
      successContainer: Color.lerp(a.successContainer, b.successContainer, t)!,
      successOnContainer: Color.lerp(
        a.successOnContainer,
        b.successOnContainer,
        t,
      )!,
      warningSolid: Color.lerp(a.warningSolid, b.warningSolid, t)!,
      warningOnSolid: Color.lerp(a.warningOnSolid, b.warningOnSolid, t)!,
      warningContainer: Color.lerp(a.warningContainer, b.warningContainer, t)!,
      warningOnContainer: Color.lerp(
        a.warningOnContainer,
        b.warningOnContainer,
        t,
      )!,
      errorSolid: Color.lerp(a.errorSolid, b.errorSolid, t)!,
      errorOnSolid: Color.lerp(a.errorOnSolid, b.errorOnSolid, t)!,
      errorContainer: Color.lerp(a.errorContainer, b.errorContainer, t)!,
      errorOnContainer: Color.lerp(a.errorOnContainer, b.errorOnContainer, t)!,
      infoSolid: Color.lerp(a.infoSolid, b.infoSolid, t)!,
      infoOnSolid: Color.lerp(a.infoOnSolid, b.infoOnSolid, t)!,
      infoContainer: Color.lerp(a.infoContainer, b.infoContainer, t)!,
      infoOnContainer: Color.lerp(a.infoOnContainer, b.infoOnContainer, t)!,
      scannerChrome: Color.lerp(a.scannerChrome, b.scannerChrome, t)!,
      scannerOnChrome: Color.lerp(a.scannerOnChrome, b.scannerOnChrome, t)!,
      scannerFrame: Color.lerp(a.scannerFrame, b.scannerFrame, t)!,
      scannerFrameLocked: Color.lerp(
        a.scannerFrameLocked,
        b.scannerFrameLocked,
        t,
      )!,
      scannerScrim: Color.lerp(a.scannerScrim, b.scannerScrim, t)!,
      overlayScrim: Color.lerp(a.overlayScrim, b.overlayScrim, t)!,
    );
  }
}

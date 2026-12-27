import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The shadows of the current mode, through the theme:
/// `DoxoraElevationTheme.of(context).floating`.
///
/// Doxora separates surfaces by tone and a 1 dp outline; the levels here are
/// for the few things that float (the token file says which).
@immutable
final class DoxoraElevationTheme extends ThemeExtension<DoxoraElevationTheme> {
  const DoxoraElevationTheme(this.shadows);

  final DoxoraElevationSet shadows;

  /// The shadows of the theme above [context].
  static DoxoraElevationSet of(BuildContext context) {
    final extension = Theme.of(context).extension<DoxoraElevationTheme>();
    assert(extension != null, 'The theme has no DoxoraElevationTheme.');
    return extension!.shadows;
  }

  @override
  DoxoraElevationTheme copyWith({DoxoraElevationSet? shadows}) =>
      DoxoraElevationTheme(shadows ?? this.shadows);

  @override
  DoxoraElevationTheme lerp(DoxoraElevationTheme? other, double t) {
    if (other == null) return this;
    List<BoxShadow> blend(List<BoxShadow> a, List<BoxShadow> b) =>
        BoxShadow.lerpList(a, b, t) ?? const <BoxShadow>[];
    return DoxoraElevationTheme(
      DoxoraElevationSet(
        flat: blend(shadows.flat, other.shadows.flat),
        raised: blend(shadows.raised, other.shadows.raised),
        floating: blend(shadows.floating, other.shadows.floating),
        modal: blend(shadows.modal, other.shadows.modal),
        sheetUp: blend(shadows.sheetUp, other.shadows.sheetUp),
      ),
    );
  }
}

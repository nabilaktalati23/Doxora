import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// Corner radii in dp, through the theme: `DoxoraRadiusTheme.of(context).md`.
///
/// The values are the design tokens and do not change with the mode or the
/// language, so each is read straight from the token class.
@immutable
final class DoxoraRadiusTheme extends ThemeExtension<DoxoraRadiusTheme> {
  const DoxoraRadiusTheme();

  /// The radii of the theme above [context].
  static DoxoraRadiusTheme of(BuildContext context) {
    final extension = Theme.of(context).extension<DoxoraRadiusTheme>();
    assert(extension != null, 'The theme has no DoxoraRadiusTheme.');
    return extension!;
  }

  double get xs => DoxoraRadius.xs;
  double get sm => DoxoraRadius.sm;
  double get md => DoxoraRadius.md;
  double get lg => DoxoraRadius.lg;
  double get xl => DoxoraRadius.xl;
  double get full => DoxoraRadius.full;

  @override
  DoxoraRadiusTheme copyWith() => this;

  @override
  DoxoraRadiusTheme lerp(DoxoraRadiusTheme? other, double t) => this;
}

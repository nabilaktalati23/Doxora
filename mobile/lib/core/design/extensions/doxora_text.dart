import 'package:document_app/core/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// The Doxora type scale for the language of the theme, through the theme.
///
/// Material's [TextTheme] has fifteen slots and Doxora has nine steps, so the
/// scale is also kept whole here, with `reading` (recognised text) that
/// Material has no slot for: `DoxoraTextTheme.of(context).reading`.
@immutable
final class DoxoraTextTheme extends ThemeExtension<DoxoraTextTheme> {
  const DoxoraTextTheme(this.styles);

  final DoxoraTextStyles styles;

  /// The text styles of the theme above [context]. They carry no colour: set
  /// it where the text is drawn, or use the colours of the theme.
  static DoxoraTextStyles of(BuildContext context) {
    final extension = Theme.of(context).extension<DoxoraTextTheme>();
    assert(extension != null, 'The theme has no DoxoraTextTheme.');
    return extension!.styles;
  }

  @override
  DoxoraTextTheme copyWith({DoxoraTextStyles? styles}) =>
      DoxoraTextTheme(styles ?? this.styles);

  /// The styles do not change between light and dark, and a change of
  /// language builds a new theme, so there is nothing to blend.
  @override
  DoxoraTextTheme lerp(DoxoraTextTheme? other, double t) {
    if (other == null) return this;
    return t < 0.5 ? this : other;
  }
}

/// The sizes of the Home screen that come from the approved preview
/// (`design-preview/assets/doxora.css`, the `.hero`, `.q` and `.pv` rules) and
/// are not in the token file yet. They are in dp.
///
/// Everything else on Home (colours, type, radii, gutters, icons) is read from
/// the tokens; when these join the token file, this file is what goes away.
abstract final class HomeMetrics {
  /// The scan card is at least this tall and grows with its text.
  static const double heroMinHeight = 124;

  /// The amber button on the scan card.
  static const double heroButton = 64;
  static const double heroButtonIcon = 30;

  /// The tile of a tool shortcut, and its icon.
  static const double toolTile = 54;
  static const double toolIcon = 26;

  /// The picture of a recent document, and the width of its card.
  static const double recentWidth = 112;
  static const double recentHeight = 146;

  /// The brand mark in the app bar.
  static const double brandMark = 30;
}

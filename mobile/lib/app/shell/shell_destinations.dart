import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/l10n/app_localizations.dart';

/// The three places of the app shell, in the order the navigation shows them.
/// Scanning is an action on Desk and Files, never a tab.
enum ShellDestination {
  desk,
  files,
  tools;

  DoxoraIconData get icon => switch (this) {
    desk => DoxoraIcons.home,
    files => DoxoraIcons.folder,
    tools => DoxoraIcons.tools,
  };

  /// The name in the language of the app: the label under the icon.
  String label(AppLocalizations l10n) => switch (this) {
    desk => l10n.navDesk,
    files => l10n.navFiles,
    tools => l10n.navTools,
  };
}

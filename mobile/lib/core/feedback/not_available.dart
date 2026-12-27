import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Says, for a moment, that what was just pressed is not built yet.
///
/// A button that leads somewhere that does not exist yet is not hidden and does
/// not pretend: it answers with this message. The message is a snackbar, which
/// goes by itself after its time (`motion.timing.snackbar`, 4 s) and is
/// replaced, not stacked, by the next one. Needs a `ScaffoldMessenger` above
/// [context], as `MaterialApp` provides.
void showNotAvailable(BuildContext context) {
  showDoxoraSnackbar(
    context,
    message: AppLocalizations.of(context).notAvailableYet,
  );
}

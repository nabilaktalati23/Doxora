import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/features/scanner/presentation/scanner_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// What the scanner says when the camera is not available: the person said no,
/// the phone no longer asks, there is no camera, or it failed to start. It is an
/// ordinary page of the app (the theme's colours), not the dark camera chrome,
/// because there is no picture to judge against a neutral frame.
///
/// Every state says what is wrong and what to do; where asking again can help
/// there is a button for it. The "blocked" state cannot be fixed by the app (no
/// link to the phone's Settings is used, so nothing is added that is not needed)
/// and so explains the path in words.
class ScannerStatusView extends StatelessWidget {
  const ScannerStatusView({
    super.key,
    required this.stage,
    required this.onRetry,
    required this.onClose,
  });

  final ScannerStage stage;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, message, action) = switch (stage) {
      ScannerStage.denied => (
        l10n.scannerDeniedTitle,
        l10n.scannerDeniedMessage,
        l10n.scannerAllowCamera,
      ),
      ScannerStage.blocked => (
        l10n.scannerBlockedTitle,
        l10n.scannerBlockedMessage,
        l10n.scannerTryAgain,
      ),
      ScannerStage.noCamera => (
        l10n.scannerNoCameraTitle,
        l10n.scannerNoCameraMessage,
        null,
      ),
      _ => (
        l10n.scannerFailedTitle,
        l10n.scannerFailedMessage,
        l10n.scannerTryAgain,
      ),
    };
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: DoxoraIconButton(
          icon: DoxoraIcons.close,
          semanticLabel: l10n.scannerClose,
          onPressed: onClose,
        ),
      ),
      body: DoxoraEmptyState(
        icon: DoxoraIcons.camera,
        title: title,
        message: message,
        actionLabel: action,
        onAction: action == null ? null : onRetry,
      ),
    );
  }
}

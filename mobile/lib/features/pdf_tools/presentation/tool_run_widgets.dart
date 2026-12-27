import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_arrival.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_password_form.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The words of a yes or no question a running tool asks.
class ToolConfirmTexts {
  const ToolConfirmTexts({
    required this.title,
    required this.body,
    required this.continueLabel,
  });

  final String title;
  final String body;
  final String continueLabel;
}

/// What every screen that runs a PDF tool does with what the run asks: the
/// password sheet, the yes or no question, and the message after a Cancel. The
/// screen says which words to use; the way of asking is the same for all.
///
/// The password goes from the person to the run and stays nowhere else.
mixin ToolRunPromptsMixin<T extends StatefulWidget> on State<T> {
  /// The run whose questions this screen answers.
  ToolRunController get promptRun;

  /// What is said after the person cancelled the run.
  String cancelledMessage(AppLocalizations l10n);

  /// The words of the question [request] asks.
  ToolConfirmTexts confirmTexts(
    AppLocalizations l10n,
    ToolConfirmRequest request,
  );

  bool _asking = false;
  bool _confirming = false;

  /// Starts listening; call it in `initState`.
  void startPrompts() => promptRun.addListener(_onPromptRun);

  /// Stops listening; call it in `dispose`.
  void stopPrompts() => promptRun.removeListener(_onPromptRun);

  void _onPromptRun() {
    final run = promptRun;
    final l10n = AppLocalizations.of(context);
    if (run.notice == ToolNotice.cancelled) {
      run.clearNotice();
      showDoxoraSnackbar(context, message: cancelledMessage(l10n));
    }
    final request = run.passwordRequest;
    if (request != null && !_asking) {
      _asking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final password = await showDoxoraBottomSheet<String>(
          context,
          title: l10n.viewerPasswordTitle,
          builder: (_) =>
              PdfPasswordForm(title: request.title, wrong: request.wrong),
        );
        _asking = false;
        if (password == null) {
          run.cancelPassword();
        } else {
          run.submitPassword(password);
        }
      });
    }
    final question = run.confirmRequest;
    if (question != null && !_confirming) {
      _confirming = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final texts = confirmTexts(l10n, question);
        final yes = await showDoxoraBottomSheet<bool>(
          context,
          title: texts.title,
          builder: (_) => ToolConfirmBody(
            message: texts.body,
            continueLabel: texts.continueLabel,
          ),
        );
        _confirming = false;
        run.answerConfirm(yes ?? false);
      });
    }
  }
}

/// The body of the sheet that asks a yes or no question before a tool goes on:
/// the message, Cancel and the button that agrees. It returns true or false.
class ToolConfirmBody extends StatelessWidget {
  const ToolConfirmBody({
    super.key,
    required this.message,
    required this.continueLabel,
  });

  final String message;
  final String continueLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutterWide),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: styles.body.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: DoxoraSpacing.s2,
            runSpacing: DoxoraSpacing.s2,
            children: [
              DoxoraButton(
                label: l10n.actionCancel,
                kind: DoxoraButtonKind.text,
                onPressed: () => Navigator.of(context).pop(false),
              ),
              DoxoraButton(
                label: continueLabel,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A tool at work: a line that says what it is doing, Cancel, and a bar that
/// shows how far it is, or a bar that only moves when the step cannot say.
class ToolRunningView extends StatelessWidget {
  const ToolRunningView({
    super.key,
    required this.label,
    required this.fraction,
    required this.indeterminate,
    required this.cancelLabel,
    required this.onCancel,
  });

  final String label;

  /// How far the run is, 0 to 1.
  final double fraction;

  /// True while the step in hand cannot show its progress.
  final bool indeterminate;
  final String cancelLabel;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DoxoraSizes.gutterWide),
      child: Center(
        child: DoxoraProgress(
          // A step that cannot say how far it is shows a light that runs.
          value: indeterminate ? null : fraction,
          label: label,
          cancelLabel: cancelLabel,
          onCancel: onCancel,
        ),
      ),
    );
  }
}

/// A tool that failed: what happened, Retry, and the way back to the options.
class ToolErrorView extends StatelessWidget {
  const ToolErrorView({
    super.key,
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    required this.backLabel,
    required this.onBack,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;
  final String backLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DoxoraSizes.gutterWide),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              // The icon shakes once as the failure arrives.
              child: DoxoraArrival(
                shake: true,
                child: DoxoraIcon(
                  DoxoraIcons.alert,
                  size: 40,
                  color: colors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: DoxoraSpacing.s4),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: styles.title.copyWith(color: colors.textPrimary),
              ),
            ),
            const SizedBox(height: DoxoraSpacing.s2),
            Text(
              message,
              textAlign: TextAlign.center,
              style: styles.body.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: DoxoraSpacing.s6),
            DoxoraButton(
              label: retryLabel,
              kind: DoxoraButtonKind.tonal,
              onPressed: onRetry,
            ),
            const SizedBox(height: DoxoraSpacing.s2),
            DoxoraButton(
              label: backLabel,
              kind: DoxoraButtonKind.text,
              onPressed: onBack,
            ),
          ],
        ),
      ),
    );
  }
}

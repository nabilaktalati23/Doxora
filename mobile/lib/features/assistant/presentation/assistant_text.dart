import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_widgets.dart';
import 'package:document_app/l10n/app_localizations.dart';

/// The name of the service that answers, as it is shown to the person.
const String assistantServiceName = 'Gemini';

/// An answer cleaned for a plain text screen. The service is asked for plain
/// text; if some Markdown still comes through, its marks are dropped: `**bold**`
/// and `__bold__` lose their marks, a `#` heading loses its hashes, a line that
/// starts with `* ` becomes `- `, and backticks go.
String plainAnswer(String text) {
  final lines = text.replaceAll('\r\n', '\n').split('\n').map((line) {
    var l = line.replaceAll('**', '').replaceAll('__', '').replaceAll('`', '');
    l = l.replaceFirst(RegExp(r'^\s*#{1,6}\s+'), '');
    l = l.replaceFirstMapped(RegExp(r'^(\s*)\*\s+'), (m) => '${m[1]}- ');
    return l;
  });
  return lines.join('\n').trim();
}

/// What the person is told when a step fails.
String assistantProblemText(AppLocalizations l10n, AssistantProblem p) =>
    switch (p) {
      AssistantProblem.passwordProtected => l10n.assistantErrorPassword,
      AssistantProblem.unreadable => l10n.assistantErrorUnreadable,
      AssistantProblem.noText => l10n.assistantErrorNoText,
      AssistantProblem.readingFailed => l10n.assistantErrorReading,
      AssistantProblem.badAddress => l10n.assistantErrorBadAddress,
      AssistantProblem.noConnection => l10n.assistantErrorNoConnection,
      AssistantProblem.unauthorized => l10n.assistantErrorUnauthorized,
      AssistantProblem.timeout => l10n.assistantErrorTimeout,
      AssistantProblem.notConfigured => l10n.assistantErrorNotConfigured(
        assistantServiceName,
      ),
      AssistantProblem.busy => l10n.assistantErrorBusy,
      AssistantProblem.tooLarge => l10n.assistantErrorTooLarge,
      AssistantProblem.blocked => l10n.assistantErrorBlocked,
      AssistantProblem.emptyAnswer => l10n.assistantErrorEmpty,
      AssistantProblem.server => l10n.assistantErrorServer,
    };

/// The problems no retry can mend: another document has to be chosen.
const Set<AssistantProblem> assistantDocumentProblems = {
  AssistantProblem.passwordProtected,
  AssistantProblem.unreadable,
  AssistantProblem.noText,
  AssistantProblem.tooLarge,
  AssistantProblem.blocked,
};

/// The heading of a kind of trouble.
String assistantProblemHeading(
  AppLocalizations l10n,
  AssistantProblemKind kind,
) => switch (kind) {
  AssistantProblemKind.network => l10n.assistantProblemNetwork,
  AssistantProblemKind.service => l10n.assistantProblemService,
  AssistantProblemKind.access => l10n.assistantProblemAccess,
  AssistantProblemKind.document => l10n.assistantProblemDocument,
};

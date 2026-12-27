import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/l10n/app_localizations.dart';

/// What to tell the person after an import: the reason when one file failed,
/// otherwise how many were imported, were already there, or failed.
String importSummary(AppLocalizations l10n, ImportReport report) {
  if (report.outcomes.length == 1 && report.failures.length == 1) {
    return switch (report.failures.single.reason) {
      ImportFailure.unsupportedType ||
      ImportFailure.typeMismatch => l10n.filesImportUnsupported,
      ImportFailure.corrupt || ImportFailure.empty => l10n.filesImportDamaged,
      ImportFailure.notFound ||
      ImportFailure.unreadable => l10n.filesImportUnreadable,
      ImportFailure.copyFailed ||
      ImportFailure.saveFailed => l10n.filesImportNotSaved,
    };
  }
  return [
    if (report.imported.isNotEmpty)
      l10n.filesImportedCount(report.imported.length),
    if (report.duplicates.isNotEmpty)
      l10n.filesImportDuplicates(report.duplicates.length),
    if (report.failures.isNotEmpty)
      l10n.filesImportFailures(report.failures.length),
  ].join('. ');
}

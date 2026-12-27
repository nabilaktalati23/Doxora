import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

/// The size of a file for a person: bytes below 1 KB, then KB, MB and GB with
/// 1,024 to a step. A value under 10 has one decimal, otherwise none. The
/// decimal mark is a comma in Turkish and a point elsewhere; the unit comes from
/// the translations, so Arabic can keep number and unit in order.
String formatFileSize(int bytes, AppLocalizations l10n, String languageCode) {
  String number(double value) {
    final text = value < 10
        ? value.toStringAsFixed(1)
        : value.round().toString();
    return languageCode == 'tr' ? text.replaceAll('.', ',') : text;
  }

  if (bytes < 1024) return l10n.fileSizeBytes(bytes.toString());
  final kilobytes = bytes / 1024;
  if (kilobytes < 1024) return l10n.fileSizeKilobytes(number(kilobytes));
  final megabytes = kilobytes / 1024;
  if (megabytes < 1024) return l10n.fileSizeMegabytes(number(megabytes));
  return l10n.fileSizeGigabytes(number(megabytes / 1024));
}

/// The date of a document: "Today", "Yesterday", or the date in the language of
/// the app. [now] is for tests.
String formatDocumentDate(
  BuildContext context,
  DateTime time, {
  DateTime? now,
}) {
  final l10n = AppLocalizations.of(context);
  final local = time.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  if (sameDay(local, today)) return l10n.dateToday;
  if (sameDay(local, today.subtract(const Duration(days: 1)))) {
    return l10n.dateYesterday;
  }
  // The date symbols of the language are loaded by the Material localizations.
  return DateFormat.yMMMd(Localizations.localeOf(context).toString())
      .format(local);
}

/// The format of a document as a short label: its extension in capitals.
String formatLabel(Document document) => document.extension.toUpperCase();

/// The name of a category, as a chip says it.
String categoryLabel(AppLocalizations l10n, DocumentKind kind) =>
    switch (kind) {
      DocumentKind.pdf => l10n.filesCategoryPdf,
      DocumentKind.image => l10n.filesCategoryImages,
      DocumentKind.word => l10n.filesCategoryWord,
      DocumentKind.spreadsheet => l10n.filesCategorySpreadsheets,
      DocumentKind.presentation => l10n.filesCategoryPresentations,
      DocumentKind.text => l10n.filesCategoryText,
    };

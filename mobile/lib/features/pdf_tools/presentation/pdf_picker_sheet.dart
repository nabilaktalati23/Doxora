import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_document_row.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Asks which of [candidates] (PDFs not in the merge yet) to add, at most
/// [room] of them. Returns the chosen documents, in the order they were
/// chosen, or null if the person leaves without adding.
///
/// With [single] the list chooses one file: pressing a row returns it at once
/// (a list of one), and there is no Add button. [title] replaces the default
/// title of the sheet, and [emptyMessage] the default text shown when there is
/// nothing to choose from.
Future<List<Document>?> showPdfPickerSheet(
  BuildContext context, {
  required List<Document> candidates,
  required int room,
  bool single = false,
  String? title,
  String? emptyMessage,
}) {
  final l10n = AppLocalizations.of(context);
  return showDoxoraBottomSheet<List<Document>>(
    context,
    title: title ?? (single ? l10n.splitPickerTitle : l10n.mergePickerTitle),
    builder: (_) => _PdfPicker(
      candidates: candidates,
      room: room,
      single: single,
      emptyMessage: emptyMessage,
    ),
  );
}

class _PdfPicker extends StatefulWidget {
  const _PdfPicker({
    required this.candidates,
    required this.room,
    required this.single,
    this.emptyMessage,
  });

  final List<Document> candidates;
  final int room;
  final bool single;
  final String? emptyMessage;

  @override
  State<_PdfPicker> createState() => _PdfPickerState();
}

class _PdfPickerState extends State<_PdfPicker> {
  final List<Document> _chosen = [];

  void _toggle(Document document) {
    if (widget.single) {
      Navigator.of(context).pop([document]);
      return;
    }
    setState(() {
      if (!_chosen.remove(document)) {
        if (_chosen.length < widget.room) _chosen.add(document);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final height = MediaQuery.sizeOf(context).height;
    if (widget.candidates.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DoxoraSizes.gutterWide,
          vertical: DoxoraSpacing.s4,
        ),
        child: Text(
          widget.emptyMessage ?? l10n.mergePickerEmpty,
          style: styles.body.copyWith(color: colors.textSecondary),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.single) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DoxoraSizes.gutterWide,
            ),
            child: Text(
              l10n.mergePickerRoom(widget.room - _chosen.length),
              style: styles.bodySmall.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
        ],
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: height * 0.5),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: widget.candidates.length,
            itemBuilder: (context, index) {
              final document = widget.candidates[index];
              return DoxoraDocumentRow(
                title: document.title,
                meta: [formatFileSize(document.sizeBytes, l10n, language)],
                selected: _chosen.contains(document),
                onTap: () => _toggle(document),
              );
            },
          ),
        ),
        if (!widget.single)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DoxoraSizes.gutterWide,
              DoxoraSpacing.s3,
              DoxoraSizes.gutterWide,
              DoxoraSpacing.s2,
            ),
            child: DoxoraButton(
              label: l10n.mergePickerAdd(_chosen.length),
              onPressed: _chosen.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(List<Document>.of(_chosen)),
            ),
          ),
      ],
    );
  }
}

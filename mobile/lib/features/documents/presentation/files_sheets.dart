import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/documents/presentation/files_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// One line of a sheet of choices: an icon (or an empty space the size of one),
/// the text, and a check when it is the chosen one.
class _SheetTile extends StatelessWidget {
  const _SheetTile({
    required this.label,
    required this.onTap,
    this.icon,
    this.checked = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final DoxoraIconData? icon;
  final bool checked;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final color = destructive ? colors.errorSolid : colors.textPrimary;
    return Semantics(
      button: true,
      selected: checked,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: DoxoraSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DoxoraSizes.gutterWide,
              vertical: DoxoraSpacing.s2,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  DoxoraIcon(icon!, size: DoxoraSizes.rowIcon, color: color),
                  const SizedBox(width: DoxoraSizes.listGap),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: styles.labelLarge.copyWith(color: color),
                  ),
                ),
                if (checked)
                  DoxoraIcon(
                    DoxoraIcons.check,
                    size: DoxoraSizes.rowIcon,
                    color: colors.brandPrimary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A thing a sheet can offer: what it does, how it is called, its icon.
class SheetAction<T> {
  const SheetAction(
    this.value,
    this.label,
    this.icon, {
    this.destructive = false,
  });

  final T value;
  final String label;
  final DoxoraIconData icon;
  final bool destructive;
}

/// A sheet with a title and one line for each action. Completes with the one
/// pressed, or null if the sheet is dismissed.
Future<T?> showActionsSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetAction<T>> actions,
}) => showDoxoraBottomSheet<T>(
  context,
  title: title,
  builder: (sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final action in actions)
        _SheetTile(
          label: action.label,
          icon: action.icon,
          destructive: action.destructive,
          onTap: () => Navigator.of(sheetContext).pop(action.value),
        ),
    ],
  ),
);

/// The sheet that chooses the order of the list.
Future<FilesSort?> showSortSheet(BuildContext context, FilesSort current) {
  final l10n = AppLocalizations.of(context);
  final labels = {
    FilesSort.newest: l10n.filesSortNewest,
    FilesSort.oldest: l10n.filesSortOldest,
    FilesSort.nameAscending: l10n.filesSortNameAsc,
    FilesSort.nameDescending: l10n.filesSortNameDesc,
    FilesSort.largest: l10n.filesSortLargest,
    FilesSort.smallest: l10n.filesSortSmallest,
  };
  return showDoxoraBottomSheet<FilesSort>(
    context,
    title: l10n.filesSortTitle,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final entry in labels.entries)
          _SheetTile(
            label: entry.value,
            checked: entry.key == current,
            onTap: () => Navigator.of(sheetContext).pop(entry.key),
          ),
      ],
    ),
  );
}

/// The sheet that renames a document. Completes with the new name (not yet
/// trimmed by the repository, but never blank or too long), or null when
/// cancelled or when the name did not change.
Future<String?> showRenameSheet(BuildContext context, Document document) =>
    showDoxoraBottomSheet<String>(
      context,
      title: AppLocalizations.of(context).filesRenameTitle,
      builder: (sheetContext) => _RenameForm(document: document),
    );

class _RenameForm extends StatefulWidget {
  const _RenameForm({required this.document});

  final Document document;

  @override
  State<_RenameForm> createState() => _RenameFormState();
}

class _RenameFormState extends State<_RenameForm> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.document.title,
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l10n.filesRenameBlank);
      return;
    }
    if (name.runes.length > maxDocumentTitleLength) {
      setState(() => _error = l10n.filesRenameTooLong(maxDocumentTitleLength));
      return;
    }
    Navigator.of(context).pop(name == widget.document.title ? null : name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: DoxoraSizes.gutterWide,
        right: DoxoraSizes.gutterWide,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DoxoraTextField(
            label: l10n.filesRenameLabel,
            controller: _controller,
            errorText: _error,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              DoxoraButton(
                label: l10n.actionCancel,
                kind: DoxoraButtonKind.text,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: DoxoraSpacing.s2),
              DoxoraButton(label: l10n.actionSave, onPressed: _save),
            ],
          ),
        ],
      ),
    );
  }
}

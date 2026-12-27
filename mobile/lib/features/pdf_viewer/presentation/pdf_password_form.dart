import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The password question, in the body of a bottom sheet: the person types the
/// password and it goes back to the screen that asked (the viewer, a PDF tool)
/// and nowhere else; it is never kept or logged. The sheet returns the password,
/// or null when the person gives up.
class PdfPasswordForm extends StatefulWidget {
  const PdfPasswordForm({super.key, required this.title, required this.wrong});

  final String title;
  final bool wrong;

  @override
  State<PdfPasswordForm> createState() => _PdfPasswordFormState();
}

class _PdfPasswordFormState extends State<PdfPasswordForm> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open() {
    if (_controller.text.isEmpty) return;
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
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
          Text(
            l10n.viewerPasswordNote(widget.title),
            style: styles.body.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          DoxoraTextField(
            label: l10n.viewerPasswordLabel,
            controller: _controller,
            obscureText: true,
            autofocus: true,
            errorText: widget.wrong ? l10n.viewerPasswordWrong : null,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _open(),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          // A Wrap, so that two buttons at a large text size go on two lines.
          Wrap(
            alignment: WrapAlignment.end,
            spacing: DoxoraSpacing.s2,
            runSpacing: DoxoraSpacing.s2,
            children: [
              DoxoraButton(
                label: l10n.actionCancel,
                kind: DoxoraButtonKind.text,
                onPressed: () => Navigator.of(context).pop(),
              ),
              DoxoraButton(label: l10n.viewerPasswordOpen, onPressed: _open),
            ],
          ),
        ],
      ),
    );
  }
}

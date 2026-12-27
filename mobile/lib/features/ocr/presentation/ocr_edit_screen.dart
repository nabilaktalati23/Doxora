import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/ocr/text_layout.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The page where the text of one page is corrected by hand.
///
/// It starts from the text shown (the organised one, or the earlier correction),
/// and gives back the new text with [Navigator.pop]; closing it or going back
/// gives null and changes nothing. The text as the engine read it is not touched
/// by this: it is kept apart and can be seen from the page of the text.
class OcrEditScreen extends StatefulWidget {
  const OcrEditScreen({
    super.key,
    required this.pageNumber,
    required this.initialText,
  });

  final int pageNumber;
  final String initialText;

  @override
  State<OcrEditScreen> createState() => _OcrEditScreenState();
}

class _OcrEditScreenState extends State<OcrEditScreen> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Scaffold(
      backgroundColor: colors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: DoxoraSizes.appBar),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: DoxoraSpacing.s2,
              ),
              child: Row(
                children: [
                  DoxoraIconButton(
                    icon: DoxoraIcons.close,
                    semanticLabel: l10n.actionCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: DoxoraSpacing.s2),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.ocrEditTitle(widget.pageNumber),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.headline.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DoxoraSpacing.s4,
                ),
                // The field follows the letters it holds: an Arabic page is
                // typed right to left whatever the language of the interface.
                child: ListenableBuilder(
                  listenable: _text,
                  builder: (context, _) => Directionality(
                    textDirection: directionOf(_text.text),
                    child: TextField(
                      controller: _text,
                      autofocus: true,
                      expands: true,
                      maxLines: null,
                      minLines: null,
                      textAlignVertical: TextAlignVertical.top,
                      keyboardType: TextInputType.multiline,
                      style: styles.reading.copyWith(color: colors.textPrimary),
                      decoration: InputDecoration(
                        labelText: l10n.ocrEditHint,
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(DoxoraSpacing.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.ocrEditNote,
                    style: styles.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: DoxoraSpacing.s3),
                  DoxoraButton(
                    label: l10n.actionSave,
                    icon: DoxoraIcons.check,
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(_text.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

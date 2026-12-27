import 'package:document_app/core/design/components/doxora_tick.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Lists the supported languages. Choosing one switches the whole app at once.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key, required this.localeController});

  final LocaleController localeController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).languageSetting)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: localeController,
          builder: (context, _) {
            return ListView(
              children: [
                for (var i = 0; i < kAppLanguages.length; i++)
                  DoxoraAppear(
                    index: i,
                    child: _LanguageRow(
                      language: kAppLanguages[i],
                      selected:
                          kAppLanguages[i].locale == localeController.locale,
                      onTap: () =>
                          localeController.setLocale(kAppLanguages[i].locale),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(language.nativeName, locale: language.locale),
      // The tick pops in when the language is chosen.
      trailing: DoxoraTick(selected: selected),
      selected: selected,
      onTap: onTap,
    );
  }
}

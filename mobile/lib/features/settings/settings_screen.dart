import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_scope.dart';
import 'package:document_app/features/settings/language_screen.dart';
import 'package:document_app/features/settings/theme_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Temporary settings screen with the language and theme options. The real
/// Settings arrives in Phase 3.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.localeController});

  final LocaleController localeController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).settingsTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: localeController,
          builder: (context, _) {
            final l10n = AppLocalizations.of(context);
            final current = kAppLanguages.firstWhere(
              (language) => language.locale == localeController.locale,
            );
            return ListView(
              children: [
                DoxoraAppear(
                  index: 0,
                  child: ListTile(
                    leading: const Icon(Icons.language),
                    title: Text(l10n.languageSetting),
                    subtitle: Text(current.nativeName, locale: current.locale),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            LanguageScreen(localeController: localeController),
                      ),
                    ),
                  ),
                ),
                DoxoraAppear(
                  index: 1,
                  child: ListTile(
                    leading: const Icon(Icons.brightness_6),
                    title: Text(l10n.themeSetting),
                    subtitle: Text(
                      themeModeLabel(l10n, ThemeModeScope.of(context).mode),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ThemeScreen(),
                      ),
                    ),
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

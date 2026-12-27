import 'package:document_app/core/design/components/doxora_tick.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/theme/theme_mode_scope.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The words for an appearance option, in the interface language.
String themeModeLabel(AppLocalizations l10n, ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => l10n.themeSystem,
    ThemeMode.light => l10n.themeLight,
    ThemeMode.dark => l10n.themeDark,
  };
}

/// Lists the appearance options. Choosing one switches the whole app at once
/// and is remembered.
class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = ThemeModeScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.themeSetting)),
      body: SafeArea(
        child: ListView(
          children: [
            for (var i = 0; i < ThemeMode.values.length; i++)
              DoxoraAppear(
                index: i,
                child: ListTile(
                  title: Text(themeModeLabel(l10n, ThemeMode.values[i])),
                  // The tick pops in when the appearance is chosen.
                  trailing: DoxoraTick(
                    selected: ThemeMode.values[i] == controller.mode,
                  ),
                  selected: ThemeMode.values[i] == controller.mode,
                  onTap: () => controller.setMode(ThemeMode.values[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

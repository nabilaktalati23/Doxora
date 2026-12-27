import 'package:document_app/app/shell/app_shell.dart';
import 'package:document_app/core/brand/brand.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:document_app/core/theme/theme_mode_scope.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The root widget. It rebuilds when the language or the appearance changes,
/// so the switch is immediate and needs no restart.
///
/// The two choices are held by separate controllers that know nothing of each
/// other; only this widget puts them together: the language decides which text
/// scale the theme uses, and the appearance decides light, dark or the system.
class DoxoraApp extends StatelessWidget {
  const DoxoraApp({
    super.key,
    required this.localeController,
    required this.themeModeController,
    this.library,
  });

  final LocaleController localeController;
  final ThemeModeController themeModeController;

  /// The documents of the app; see [AppShell.library].
  final DocumentLibrary? library;

  @override
  Widget build(BuildContext context) {
    return ThemeModeScope(
      controller: themeModeController,
      child: ListenableBuilder(
        listenable: Listenable.merge([localeController, themeModeController]),
        builder: (context, _) {
          final locale = localeController.locale;
          return MaterialApp(
            title: kBrandName,
            locale: locale,
            theme: DoxoraTheme.light(locale),
            darkTheme: DoxoraTheme.dark(locale),
            themeMode: themeModeController.mode,
            // A change of theme fades over `slow`, the token the file names for
            // it. (With "Remove animations" on, Flutter shortens it to a blink.)
            themeAnimationDuration: DoxoraDurations.slow,
            themeAnimationCurve: DoxoraEasing.standard,
            supportedLocales: AppLocalizations.supportedLocales,
            // The Material, Cupertino and Widgets delegates come from
            // material_ui. The generated AppLocalizations.localizationsDelegates
            // list is not used: it pairs the app with the deprecated SDK delegate.
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: AppShell(
              localeController: localeController,
              library: library,
            ),
          );
        },
      ),
    );
  }
}

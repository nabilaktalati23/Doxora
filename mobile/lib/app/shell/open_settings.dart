import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Opens Settings over the whole shell, navigation included, as Home's own
/// settings button does. Back returns to the tab that was open.
void openSettings(BuildContext context, LocaleController localeController) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(localeController: localeController),
    ),
  );
}

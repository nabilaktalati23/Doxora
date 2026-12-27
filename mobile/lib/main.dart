import 'package:document_app/app/app.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final localeController = await LocaleController.load(
    preferences,
    binding.platformDispatcher.locales,
  );
  final themeModeController = await ThemeModeController.load(preferences);
  // The documents open in the background: the first screen never waits for the
  // database, and a failure to open it becomes a state of the Files tab.
  final library = DocumentLibrary(() => DocumentStorage.open())..start();
  runApp(
    DoxoraApp(
      localeController: localeController,
      themeModeController: themeModeController,
      library: library,
    ),
  );
}

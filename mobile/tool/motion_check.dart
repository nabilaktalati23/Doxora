// Runs the real app with every animation slowed down, to look at the screen
// transitions on a phone one frame at a time (with screenshots). A developer
// tool, not part of the app: nothing imports it and it adds no screen.
//
//   flutter run -t tool/motion_check.dart -d <device>
//
// It uses the same screens, the same stored language and appearance, and the
// same theme as the app, so what it shows is what the app does, only slower.
// The factor below is for looking, not a design value.
import 'package:document_app/app/app.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How many times slower every animation runs.
const double _slowerBy = 8;

Future<void> main() async {
  timeDilation = _slowerBy;
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final localeController = await LocaleController.load(
    preferences,
    binding.platformDispatcher.locales,
  );
  final themeModeController = await ThemeModeController.load(preferences);
  runApp(
    DoxoraApp(
      localeController: localeController,
      themeModeController: themeModeController,
    ),
  );
}

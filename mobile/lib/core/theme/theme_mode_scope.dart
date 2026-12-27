import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Makes the [ThemeModeController] reachable from any screen below the app,
/// and rebuilds the widgets that read it when the appearance changes.
class ThemeModeScope extends InheritedNotifier<ThemeModeController> {
  const ThemeModeScope({
    super.key,
    required ThemeModeController controller,
    required super.child,
  }) : super(notifier: controller);

  /// The controller, registering [context] to rebuild when it changes.
  static ThemeModeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(scope != null, 'No ThemeModeScope above this context.');
    return scope!.notifier!;
  }
}

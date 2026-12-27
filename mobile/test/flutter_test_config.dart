import 'dart:async';

import 'package:document_app/core/design/motion/doxora_ambient.dart';

/// Runs before the tests of every file. The robot of the assistant breathes for ever
/// in the app; in the tests it rests, so that `pumpAndSettle` can finish on a
/// screen that shows it (Home). The tests of the robot itself move it again.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  DoxoraAmbient.enabled = false;
  await testMain();
}

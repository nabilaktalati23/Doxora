import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  final cams = await availableCameras();
  final c = CameraController(cams.first, ResolutionPreset.max, enableAudio: false);
  await c.initialize();
  final f = await c.takePicture();
  runApp(Text(f.path, textDirection: TextDirection.ltr));
}

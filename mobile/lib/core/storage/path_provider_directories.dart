import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:path_provider/path_provider.dart';

/// The app-private storage of the phone: the application documents directory,
/// which on Android is inside the app's own data and cannot be read by other
/// apps or by the person's file manager.
class PathProviderAppDirectories implements AppDirectories {
  const PathProviderAppDirectories();

  @override
  Future<Directory> root() => getApplicationDocumentsDirectory();
}

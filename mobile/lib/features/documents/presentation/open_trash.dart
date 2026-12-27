import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/trash_controller.dart';
import 'package:document_app/features/documents/presentation/trash_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the trash of the library.
Future<void> openTrash(
  BuildContext context, {
  required DocumentLibrary library,
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final controller = TrashController(
    trash: storage.trash,
    fileOf: (document) => document.kind == DocumentKind.image
        ? storage.storage.resolve(
            document.thumbnailPath ?? document.relativePath,
          )
        : null,
  );
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TrashScreen(controller: controller),
      ),
    );
  } finally {
    controller.dispose();
  }
}

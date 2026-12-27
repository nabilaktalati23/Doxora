import 'package:document_app/features/documents/data/import_format.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:file_picker/file_picker.dart';

/// The system's file picker, asked for PDF and image files only.
///
/// On Android this is the Storage Access Framework (`OPEN_DOCUMENT` or
/// `GET_CONTENT`): the person picks files in a screen of the system and the
/// app is handed only those, so no storage permission is requested (decision
/// D-17). What comes back is read through [ImportSource.openRead]; the files
/// stay where they are until the importer copies them.
class FilePickerDocumentPicker implements DocumentPicker {
  const FilePickerDocumentPicker();

  @override
  Future<List<ImportSource>> pickDocuments() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ImportFormat.allExtensions,
    );
    return [for (final file in picked) _PickedFile(file)];
  }

  @override
  Future<void> releaseTemporaryFiles() => FilePicker.clearTemporaryFiles();
}

class _PickedFile implements ImportSource {
  _PickedFile(this._file);

  final PlatformFile _file;

  @override
  String get name => _file.name;

  @override
  String? get mimeType => _file.xFile.mimeType;

  @override
  Future<int?> length() => _file.length();

  @override
  Stream<List<int>> openRead() => _file.readAsByteStream();
}

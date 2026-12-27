import 'dart:typed_data';

import 'package:document_app/features/export/domain/export_models.dart';
import 'package:file_picker/file_picker.dart';

/// Saves a copy through the system's save dialog (`file_picker`, which streams
/// the file in chunks, so a large PDF is never held in memory).
class FilePickerPhoneFileSaver implements PhoneFileSaver {
  const FilePickerPhoneFileSaver();

  @override
  Future<bool> savePdf({
    required String fileName,
    required Stream<List<int>> data,
  }) async {
    final saved = await FilePicker.saveFileFromStream(
      fileName: fileName,
      mimeType: 'application/pdf',
      data: data.map(
        (chunk) => chunk is Uint8List ? chunk : Uint8List.fromList(chunk),
      ),
    );
    return saved != null;
  }
}

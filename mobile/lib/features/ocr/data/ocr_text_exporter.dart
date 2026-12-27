import 'dart:convert';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/share_plus_document_sharer.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:share_plus/share_plus.dart';

/// Sends recognised text to another app as a plain text file named after the
/// document (`<title>.txt`, UTF-8, so Arabic and Turkish are kept).
///
/// The file is written in `exports/<id>/`, handed to the share sheet and
/// deleted afterwards; the text in the library is not changed.
class OcrTextExporter {
  OcrTextExporter({
    required this.storage,
    Future<void> Function(ShareParams params)? send,
    String Function()? newId,
  }) : _send = send ?? _sharePlus,
       _newId = newId ?? DocumentId.generate;

  final AppStorage storage;
  final Future<void> Function(ShareParams params) _send;
  final String Function() _newId;

  static Future<void> _sharePlus(ShareParams params) async {
    await SharePlus.instance.share(params);
  }

  /// Offers [text] as `<title>.txt`. Throws if it cannot be written or shared.
  Future<void> share(String title, String text) async {
    final directory = '${AppStorage.exportsName}/${_newId()}';
    final name = SharePlusDocumentSharer.fileNameFor(title, 'txt');
    final relative = '$directory/$name';
    try {
      await storage.writeAtomic(relative, utf8.encode(text));
      await _send(
        ShareParams(
          files: [
            XFile(
              storage.resolve(relative).path,
              mimeType: 'text/plain',
              name: name,
            ),
          ],
        ),
      );
    } finally {
      try {
        await storage.deleteDirectory(directory);
      } catch (_) {}
    }
  }
}

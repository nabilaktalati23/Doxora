import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:share_plus/share_plus.dart';

/// Shares documents with the share sheet of the system (`share_plus`).
///
/// A stored file is named by an id, not by what the person calls the document,
/// so each one is first copied to `exports/<exportId>/<title>.<extension>` and
/// that copy is what is shared; the copy is deleted when the share sheet has
/// taken it (the plugin makes its own for the receiving app). The stored
/// original is never given out. Two documents with the same title in one share
/// get `(2)`, `(3)`… so none replaces another.
class SharePlusDocumentSharer implements DocumentSharer {
  SharePlusDocumentSharer({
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

  @override
  Future<void> share(List<Document> documents) async {
    if (documents.isEmpty) return;
    final directory = '${AppStorage.exportsName}/${_newId()}';
    try {
      final used = <String>{};
      final files = <XFile>[];
      for (final document in documents) {
        if (!storage.exists(document.relativePath)) {
          throw DocumentShareException(
            'the file of ${document.id} is not in the storage',
          );
        }
        final name = _uniqueName(
          fileNameFor(document.title, document.extension),
          used,
        );
        final relative = '$directory/$name';
        await storage.writeAtomicFromStream(
          relative,
          storage.openRead(document.relativePath),
        );
        files.add(
          XFile(
            storage.resolve(relative).path,
            mimeType: document.mimeType,
            name: name,
          ),
        );
      }
      await _send(ShareParams(files: files));
    } on DocumentShareException {
      rethrow;
    } catch (error) {
      throw DocumentShareException('$error');
    } finally {
      try {
        await storage.deleteDirectory(directory);
      } catch (_) {}
    }
  }

  /// A file name from a title: the characters a file system or an app may
  /// refuse become `_`, no dots or spaces at the ends, at most 100 characters
  /// before the extension, and `document` if nothing is left.
  static String fileNameFor(String title, String extension) {
    var base = String.fromCharCodes(
      title.runes.map(
        (r) =>
            r < 0x20 ||
                r == 0x7F ||
                r'\/:*?"<>|'.contains(String.fromCharCode(r))
            ? 0x5F
            : r,
      ),
    );
    base = base.replaceAll(RegExp(r'^[\s.]+|[\s.]+$'), '');
    final runes = base.runes.toList();
    if (runes.length > 100) base = String.fromCharCodes(runes.take(100));
    base = base.replaceAll(RegExp(r'[\s.]+$'), '');
    if (base.isEmpty) base = 'document';
    return extension.isEmpty ? base : '$base.$extension';
  }

  static String _uniqueName(String name, Set<String> used) {
    var candidate = name;
    var n = 2;
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final ext = dot > 0 ? name.substring(dot) : '';
    while (!used.add(candidate.toLowerCase())) {
      candidate = '$stem ($n)$ext';
      n++;
    }
    return candidate;
  }
}

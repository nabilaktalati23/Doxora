// What the tests of the document screens share: a real library on a database in
// memory and a temporary folder, and documents to put in it.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _DirectoryAt implements AppDirectories {
  _DirectoryAt(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

/// An open library, and what is needed to clean it up. Make it inside
/// `tester.runAsync` in a widget test, because it uses the real disk.
class TestLibrary {
  TestLibrary._(this.directory, this.storage)
    : library = DocumentLibrary.ready(storage);

  final Directory directory;
  final DocumentStorage storage;
  final DocumentLibrary library;

  static Future<TestLibrary> open({DateTime Function()? clock}) async {
    final directory = await Directory.systemTemp.createTemp('doxora_screen_');
    final storage = await DocumentStorage.withExecutor(
      directories: _DirectoryAt(directory),
      executor: NativeDatabase.memory(),
      clock: clock,
    );
    return TestLibrary._(directory, storage);
  }

  /// Puts a document in the library, with a file of [bytes] if it has any.
  Future<Document> add({
    String title = 'Rental agreement',
    DocumentKind kind = DocumentKind.pdf,
    String extension = 'pdf',
    int sizeBytes = 2048,
    DateTime? updatedAt,
    List<int>? bytes,
    String? originalFileName,
  }) async {
    final id = DocumentId.generate();
    final relativePath = AppStorage.originalPagePath(
      id,
      DocumentId.generate(),
      extension,
    );
    if (bytes != null) await storage.storage.writeAtomic(relativePath, bytes);
    final time = updatedAt ?? DateTime.utc(2026, 12, 7, 10);
    final document = Document(
      id: id,
      title: title,
      originalFileName: originalFileName ?? '$title.$extension',
      kind: kind,
      mimeType: 'application/octet-stream',
      source: DocumentSource.import,
      sizeBytes: bytes?.length ?? sizeBytes,
      pageCount: kind == DocumentKind.image ? 1 : null,
      relativePath: relativePath,
      createdAt: time,
      updatedAt: time,
    );
    await storage.documents.create(document);
    return document;
  }

  /// Removes the folder. The database is in memory and is not closed here: a
  /// widget test tears its tree down after this, and closing a database that
  /// a screen is still watching waits for the screen.
  Future<void> dispose() async {
    // On Windows a picture that was being read a moment ago can still hold its
    // file; try again for a second, and leave the temporary folder to the
    // system if it will not go.
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        if (directory.existsSync()) await directory.delete(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }
}

/// A widget test that takes its screen down before it ends. Drift schedules a
/// timer when a watched query is cancelled, and a test fails if one is pending
/// when it finishes, so the tree is removed and the timer let run first.
void screenTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}

/// A file made of bytes in memory, to import.
class MemoryImportSource implements ImportSource {
  MemoryImportSource(this.name, this.bytes, {this.mimeType});

  @override
  final String name;

  @override
  final String? mimeType;

  final List<int> bytes;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Stream<List<int>> openRead() => Stream.value(bytes);
}

/// A PDF, as far as the importer looks.
List<int> pdfBytes([int extra = 300, int seed = 1]) => [
  ...'%PDF-1.7\n'.codeUnits,
  for (var i = 0; i < extra; i++) (i * 7 + seed) % 256,
];

/// A PNG, as far as the importer looks.
List<int> pngBytes([int extra = 200]) => [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  for (var i = 0; i < extra; i++) i % 256,
];

/// A picker that offers what the test gives it.
class FakePicker implements DocumentPicker {
  FakePicker([this.sources = const []]);

  List<ImportSource> sources;
  int opened = 0;
  int released = 0;

  @override
  Future<List<ImportSource>> pickDocuments() async {
    opened++;
    return sources;
  }

  @override
  Future<void> releaseTemporaryFiles() async => released++;
}

/// A sharer that remembers what it was asked to share.
class FakeSharer implements DocumentSharer {
  final List<List<Document>> shared = [];
  Object? failWith;

  @override
  Future<void> share(List<Document> documents) async {
    if (failWith != null) throw failWith!;
    shared.add(documents);
  }
}

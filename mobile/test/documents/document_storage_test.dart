// The opened foundation (lib/features/documents/data/document_storage.dart):
// the folders, the database file in them, and a restart.
//
// AppDatabase.open uses drift_flutter, which asks path_provider for the
// temporary directory, so the platform channel is answered here with a
// temporary directory of the test.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _DirectoryAt implements AppDirectories {
  _DirectoryAt(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

Document _document(String id) => Document(
  id: id,
  title: 'Residence permit',
  originalFileName: 'permit.jpg',
  kind: DocumentKind.image,
  mimeType: 'image/jpeg',
  source: DocumentSource.import,
  sizeBytes: 3,
  relativePath: AppStorage.originalPagePath(id, id, 'jpg'),
  createdAt: DateTime.utc(2026, 12, 7),
  updatedAt: DateTime.utc(2026, 12, 7),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('doxora_foundation_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => temp.path,
        );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  test('open makes the folders and a usable repository', () async {
    final foundation = await DocumentStorage.open(
      directories: _DirectoryAt(temp),
    );
    addTearDown(foundation.close);
    for (final name in ['pages', 'exports', 'trash']) {
      expect(
        Directory('${temp.path}${Platform.pathSeparator}$name').existsSync(),
        isTrue,
        reason: name,
      );
    }
    final id = DocumentId.generate();
    await foundation.documents.create(_document(id));
    expect((await foundation.documents.get(id))!.title, 'Residence permit');
    expect(
      foundation.storage.databaseFile.existsSync(),
      isTrue,
      reason: 'doxora.db is in the private storage',
    );
  });

  test('the bytes are in a file and the facts are in the database', () async {
    final foundation = await DocumentStorage.open(
      directories: _DirectoryAt(temp),
    );
    addTearDown(foundation.close);
    final id = DocumentId.generate();
    final doc = _document(id);
    await foundation.storage.writeAtomic(doc.relativePath, [7, 8, 9]);
    await foundation.documents.create(doc);

    expect(await foundation.storage.resolve(doc.relativePath).readAsBytes(), [
      7,
      8,
      9,
    ]);
    // The row says how big the file is; it does not hold the file.
    expect((await foundation.documents.get(id))!.sizeBytes, 3);
    final dbBytes = await foundation.storage.databaseFile.readAsBytes();
    expect(dbBytes.length, lessThan(200 * 1024));
  });

  test('closing and opening again keeps documents and files', () async {
    var foundation = await DocumentStorage.open(
      directories: _DirectoryAt(temp),
    );
    final id = DocumentId.generate();
    final doc = _document(id);
    await foundation.storage.writeAtomic(doc.relativePath, [1, 2, 3]);
    await foundation.documents.create(doc);
    await foundation.documents.softDelete(id);
    await foundation.close();

    foundation = await DocumentStorage.open(directories: _DirectoryAt(temp));
    addTearDown(foundation.close);
    expect(await foundation.documents.get(id), isNull);
    expect(
      (await foundation.documents.listDeleted()).single.id,
      id,
      reason: 'the trash survives a restart',
    );
    await foundation.documents.restore(id);
    expect(await foundation.documents.get(id), isNotNull);
    expect(foundation.storage.exists(doc.relativePath), isTrue);
  });

  test('opening twice in a row does not touch what is there', () async {
    var foundation = await DocumentStorage.open(
      directories: _DirectoryAt(temp),
    );
    await foundation.close();
    foundation = await DocumentStorage.open(directories: _DirectoryAt(temp));
    addTearDown(foundation.close);
    expect(await foundation.documents.list(), isEmpty);
  });
}

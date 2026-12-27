// The app-private storage (lib/core/storage/app_storage.dart): the layout, the
// refusal of paths that leave the root, and the atomic write.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _DirectoryAt implements AppDirectories {
  _DirectoryAt(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

const _doc = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const _page = '0a1b2c3d-4e5f-4a6b-9c7d-8e9f0a1b2c3d';

void main() {
  late Directory temp;
  late AppStorage storage;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('doxora_storage_');
    storage = AppStorage(_DirectoryAt(temp));
  });

  tearDown(() async {
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  group('layout', () {
    test('ensureLayout creates the folders of roadmap section 8.4', () async {
      await storage.ensureLayout();
      for (final name in ['pages', 'exports', 'trash']) {
        expect(
          Directory('${temp.path}${Platform.pathSeparator}$name').existsSync(),
          isTrue,
          reason: name,
        );
      }
    });

    test('ensureLayout twice keeps what is already there', () async {
      await storage.ensureLayout();
      await storage.writeAtomic('trash/keep.bin', [1, 2, 3]);
      await storage.ensureLayout();
      expect(await storage.resolve('trash/keep.bin').readAsBytes(), [1, 2, 3]);
    });

    test('the database file is doxora.db at the root', () async {
      await storage.ensureLayout();
      expect(
        storage.databaseFile.path,
        endsWith('${Platform.pathSeparator}doxora.db'),
      );
      expect(storage.databaseFile.parent.path, temp.path);
    });

    test('exports and trash are under the root', () async {
      await storage.ensureLayout();
      expect(storage.exportsDirectory.path, startsWith(temp.path));
      expect(storage.trashDirectory.path, startsWith(temp.path));
    });

    test('asking for a path before the layout exists is an error', () {
      expect(() => storage.databaseFile, throwsStateError);
      expect(() => storage.resolve('trash/a'), throwsStateError);
    });

    test('page paths follow the layout', () {
      expect(
        AppStorage.originalPagePath(_doc, _page, 'jpg'),
        'pages/$_doc/original/$_page.jpg',
      );
      expect(
        AppStorage.thumbnailPath(_doc, _page),
        'pages/$_doc/thumb/$_page.jpg',
      );
    });

    test('page paths refuse an id or an extension that is not plain', () {
      expect(
        () => AppStorage.originalPagePath('../x', _page, 'jpg'),
        throwsArgumentError,
      );
      expect(
        () => AppStorage.originalPagePath(_doc, _page, 'JPG'),
        throwsArgumentError,
      );
      expect(
        () => AppStorage.originalPagePath(_doc, _page, 'a/b'),
        throwsArgumentError,
      );
      expect(() => AppStorage.thumbnailPath(_doc, ''), throwsArgumentError);
    });
  });

  group('relative paths', () {
    test('accepts paths that stay inside', () {
      for (final path in [
        'doxora.db',
        'pages/$_doc/original/$_page.jpg',
        'trash/a.bin',
        'exports/x/y.pdf',
        'pages/ملف/صفحة.jpg',
      ]) {
        expect(AppStorage.isSafeRelativePath(path), isTrue, reason: path);
      }
    });

    test('refuses everything that could leave the root', () {
      for (final path in [
        '',
        '/etc/passwd',
        '../outside',
        'pages/../../outside',
        'pages/..',
        './a',
        'a/./b',
        'a//b',
        'a/',
        r'a\b',
        r'..\outside',
        r'C:\Windows',
        'C:/Windows',
        'a\u0000b',
      ]) {
        expect(AppStorage.isSafeRelativePath(path), isFalse, reason: path);
      }
    });

    test(
      'resolve throws for an unsafe path and stays under the root',
      () async {
        await storage.ensureLayout();
        expect(() => storage.resolve('../x'), throwsArgumentError);
        expect(() => storage.resolve('/x'), throwsArgumentError);
        final file = storage.resolve('pages/$_doc/original/$_page.jpg');
        expect(file.path, startsWith(temp.path));
      },
    );
  });

  group('writeAtomic', () {
    setUp(() => storage.ensureLayout());

    test('writes the bytes, creating the folders', () async {
      final path = 'pages/$_doc/original/$_page.jpg';
      await storage.writeAtomic(path, [9, 8, 7]);
      expect(storage.exists(path), isTrue);
      expect(await storage.length(path), 3);
      expect(await storage.resolve(path).readAsBytes(), [9, 8, 7]);
    });

    test('replaces an existing file whole', () async {
      await storage.writeAtomic('trash/a.bin', List.filled(1000, 1));
      await storage.writeAtomic('trash/a.bin', [5, 6]);
      expect(await storage.resolve('trash/a.bin').readAsBytes(), [5, 6]);
    });

    test('writes an empty file', () async {
      await storage.writeAtomic('trash/empty.bin', const []);
      expect(await storage.length('trash/empty.bin'), 0);
    });

    test('leaves no temporary file behind', () async {
      await storage.writeAtomic('trash/a.bin', [1]);
      final names = storage.trashDirectory
          .listSync()
          .map((e) => e.path.split(Platform.pathSeparator).last)
          .toList();
      expect(names, ['a.bin']);
    });

    test(
      'a failed write removes its temporary file and keeps the old one',
      () async {
        await storage.writeAtomic('trash/a.bin', [1, 2, 3]);
        // The target is turned into a folder, so the final rename must fail.
        await storage.resolve('trash/a.bin').delete();
        await Directory(storage.resolve('trash/a.bin').path).create();
        await expectLater(
          storage.writeAtomic('trash/a.bin', [4, 5, 6]),
          throwsA(isA<FileSystemException>()),
        );
        final leftovers = storage.trashDirectory
            .listSync()
            .where((e) => e.path.endsWith('.tmp'))
            .toList();
        expect(leftovers, isEmpty);
        expect(
          Directory(storage.resolve('trash/a.bin').path).existsSync(),
          isTrue,
        );
      },
    );

    test('refuses a path outside the root without writing anything', () async {
      await expectLater(
        storage.writeAtomic('../escape.bin', [1]),
        throwsArgumentError,
      );
      expect(
        File('${temp.parent.path}${Platform.pathSeparator}escape.bin')
            .existsSync(),
        isFalse,
      );
    });

    test('two writes at once to different files both land', () async {
      await Future.wait([
        storage.writeAtomic('trash/a.bin', [1]),
        storage.writeAtomic('trash/b.bin', [2]),
      ]);
      expect(await storage.resolve('trash/a.bin').readAsBytes(), [1]);
      expect(await storage.resolve('trash/b.bin').readAsBytes(), [2]);
    });
  });

  group('streams and deletion', () {
    setUp(() => storage.ensureLayout());

    test('writeAtomicFromStream writes what arrives and counts it', () async {
      final chunks = Stream<List<int>>.fromIterable([
        [1, 2],
        [3],
        [4, 5, 6],
      ]);
      final written = await storage.writeAtomicFromStream(
        'trash/s.bin',
        chunks,
      );
      expect(written, 6);
      expect(await storage.resolve('trash/s.bin').readAsBytes(), [
        1,
        2,
        3,
        4,
        5,
        6,
      ]);
    });

    test(
      'a stream that fails half way leaves no file and keeps the old one',
      () async {
        await storage.writeAtomic('trash/s.bin', [9, 9]);
        Stream<List<int>> failing() async* {
          yield [1, 2, 3];
          throw const FileSystemException('boom');
        }

        await expectLater(
          storage.writeAtomicFromStream('trash/s.bin', failing()),
          throwsA(isA<FileSystemException>()),
        );
        expect(await storage.resolve('trash/s.bin').readAsBytes(), [9, 9]);
        final names = storage.trashDirectory
            .listSync()
            .map((e) => e.path.split(Platform.pathSeparator).last)
            .toList();
        expect(names, ['s.bin']);
      },
    );

    test('openRead reads a stored file', () async {
      await storage.writeAtomic('trash/r.bin', [4, 5]);
      final read = await storage
          .openRead('trash/r.bin')
          .expand((c) => c)
          .toList();
      expect(read, [4, 5]);
    });

    test(
      'deleteFile removes a file, and a missing one is not an error',
      () async {
        await storage.writeAtomic('trash/d.bin', [1]);
        expect(await storage.deleteFile('trash/d.bin'), isTrue);
        expect(storage.exists('trash/d.bin'), isFalse);
        expect(await storage.deleteFile('trash/d.bin'), isFalse);
      },
    );

    test('deleteDirectory removes a folder with everything in it', () async {
      await storage.writeAtomic('pages/$_doc/original/a.jpg', [1]);
      await storage.writeAtomic('pages/$_doc/thumb/a.jpg', [2]);
      expect(await storage.deleteDirectory('pages/$_doc'), isTrue);
      expect(
        Directory(storage.resolve('pages/$_doc').path).existsSync(),
        isFalse,
      );
      expect(
        Directory('${temp.path}${Platform.pathSeparator}pages').existsSync(),
        isTrue,
      );
      expect(await storage.deleteDirectory('pages/$_doc'), isFalse);
    });

    test(
      'deleting refuses a path outside the root and never the root itself',
      () async {
        expect(() => storage.deleteDirectory(''), throwsArgumentError);
        expect(() => storage.deleteDirectory('..'), throwsArgumentError);
        expect(() => storage.deleteDirectory('/'), throwsArgumentError);
        expect(() => storage.deleteFile('../x'), throwsArgumentError);
        expect(temp.existsSync(), isTrue);
      },
    );
  });
}

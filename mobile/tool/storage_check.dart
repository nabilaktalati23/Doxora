// A check of the local data foundation on a real phone (P5-T1 to T3).
//
// Build and install it as its own app:
//   flutter build apk --debug -t tool/storage_check.dart
// It opens the real app-private storage, runs the operations of the
// repository against the real SQLite library of the phone, closes and opens
// again to prove persistence, writes one line per step to the log
// (`DOXORA_STORAGE_CHECK`) and on screen, and cleans up after itself so that
// no test document stays in the library.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const _CheckApp());

class _CheckApp extends StatefulWidget {
  const _CheckApp();

  @override
  State<_CheckApp> createState() => _CheckAppState();
}

class _CheckAppState extends State<_CheckApp> {
  final List<String> _lines = [];

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _say(String line) {
    debugPrint('DOXORA_STORAGE_CHECK $line');
    if (mounted) setState(() => _lines.add(line));
  }

  Future<void> _run() async {
    var failed = 0;
    void check(String name, bool ok, [Object? detail]) {
      if (!ok) failed++;
      _say(
        '${ok ? 'PASS' : 'FAIL'} $name${detail == null ? '' : ' ($detail)'}',
      );
    }

    try {
      var foundation = await DocumentStorage.open();
      final root = foundation.storage.databaseFile.parent.path;
      _say('INFO root $root');
      check('root is app-private', root.contains('com.doxora.app'), root);
      for (final name in ['pages', 'exports', 'trash']) {
        check('folder $name exists', Directory('$root/$name').existsSync());
      }
      final version = await foundation.database
          .customSelect('PRAGMA user_version')
          .getSingle();
      check('schema user_version is 1', version.read<int>('user_version') == 1);
      // Drift opens the file on the first query, so it exists only now.
      check('doxora.db exists', foundation.storage.databaseFile.existsSync());
      final sqlite = await foundation.database
          .customSelect('SELECT sqlite_version() AS v')
          .getSingle();
      _say('INFO sqlite ${sqlite.read<String>('v')}');

      final id = DocumentId.generate();
      final relative = AppStorage.originalPagePath(id, id, 'jpg');
      final document = Document(
        id: id,
        title: 'فاتورة Atlas Market İı',
        originalFileName: 'scan.jpg',
        kind: DocumentKind.image,
        mimeType: 'image/jpeg',
        source: DocumentSource.import,
        sizeBytes: 5,
        relativePath: relative,
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      );
      await foundation.storage.writeAtomic(relative, [1, 2, 3, 4, 5]);
      await foundation.documents.create(document);
      check('file bytes written', foundation.storage.exists(relative));
      final read = await foundation.documents.get(id);
      check('document read back', read?.title == document.title);

      final renamed = await foundation.documents.rename(id, ' Renamed ');
      check('rename trims', renamed.title == 'Renamed');
      await foundation.documents.softDelete(id);
      check('soft delete hides it', await foundation.documents.get(id) == null);
      check('soft delete keeps the file', foundation.storage.exists(relative));
      await foundation.documents.restore(id);
      check('undo restores it', await foundation.documents.get(id) != null);

      await foundation.close();
      foundation = await DocumentStorage.open();
      final again = await foundation.documents.get(id);
      check('survives closing and opening', again?.title == 'Renamed');
      check('file survives too', foundation.storage.exists(relative));

      // Clean up: no test document stays on the phone.
      await foundation.database.delete(foundation.database.documents).go();
      await Directory('$root/pages/$id').delete(recursive: true);
      final left = await foundation.documents.list();
      check(
        'cleaned up',
        left.isEmpty && !Directory('$root/pages/$id').existsSync(),
      );
      await foundation.close();
      await File('$root/doxora.db').delete();
    } catch (error, stack) {
      failed++;
      _say('FAIL exception $error');
      debugPrint('$stack');
    }
    _say(failed == 0 ? 'DONE ALL PASSED' : 'DONE $failed FAILED');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('Storage check')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final line in _lines) Text(line)],
        ),
      ),
    );
  }
}

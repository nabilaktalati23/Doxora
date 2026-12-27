// A check of the page store on a real phone (roadmap P6-T0, decision D-35).
//
// Build and install it as its own app:
//   flutter build apk --debug -t tool/pages_check.dart
// It opens the real storage (which migrates a version 1 database to version 2
// the first time), makes a scanned document of its own with pages and capture
// files, edits, reorders, replaces, deletes and restores them, checks that every
// original is byte for byte what was written and that the documents of the
// person are untouched, writes one line per step to the log
// (`DOXORA_PAGES_CHECK`) and on screen, and removes only what it made.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_document.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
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
    debugPrint('DOXORA_PAGES_CHECK $line');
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

    DocumentStorage? foundation;
    String? docId;
    try {
      foundation = await DocumentStorage.open();
      final storage = foundation.storage;
      final version =
          (await foundation.database
                  .customSelect('PRAGMA user_version')
                  .getSingle())
              .read<int>('user_version');
      check('schema user_version is 2', version == 2, version);
      final tables =
          (await foundation.database
                  .customSelect(
                    "SELECT name FROM sqlite_master WHERE type = 'table' "
                    "AND name NOT LIKE 'sqlite_%'",
                  )
                  .get())
              .map((r) => r.read<String>('name'))
              .toSet();
      check(
        'documents and pages tables exist',
        tables.containsAll({'documents', 'pages'}),
        tables,
      );

      // What the person already has, to prove it is not touched.
      final before = [
        ...await foundation.documents.list(),
        ...await foundation.documents.listDeleted(),
      ];
      _say('INFO documents of the person before: ${before.length}');
      final beforeIds = before.map((d) => d.id).toSet();

      docId = DocumentId.generate();
      await foundation.documents.create(
        ScanDocument.create(
          id: docId,
          title: 'Pages check',
          now: DateTime.now(),
        ),
      );
      final pages = foundation.pages;

      NewPage capture(String id) => NewPage(
        id: id,
        documentId: docId!,
        originalPath: AppStorage.originalPagePath(docId, id, 'jpg'),
        originalSizeBytes: 3000,
        originalWidth: 3000,
        originalHeight: 4000,
      );

      // Five captures with real files of 3,000 bytes each.
      final originals = <String, List<int>>{};
      final added = <ScanPage>[];
      for (var i = 0; i < 5; i++) {
        final id = DocumentId.generate();
        final bytes = List.generate(3000, (n) => (n * (i + 7)) % 256);
        final page = capture(id);
        await storage.writeAtomic(page.originalPath, bytes);
        originals[page.originalPath] = bytes;
        added.add(await pages.add(page));
      }
      check(
        'five pages added in order',
        added.map((p) => p.position).join() == '01234',
      );
      check(
        'the page count of the document is 5',
        (await foundation.documents.get(docId))!.pageCount == 5,
      );

      // Edit: a processed picture each, in its own folder.
      for (final page in added) {
        final processed = AppStorage.processedPagePath(docId, page.id);
        await storage.writeAtomic(processed, [1, 2, 3]);
        await pages.setProcessed(
          page.id,
          processedPath: processed,
          parameters: PageParameters(
            corners: [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9],
            filter: PageFilter.blackWhite,
            contrast: 0.4,
          ),
        );
      }
      final edited = await pages.pagesOf(docId);
      check(
        'every page has a processed picture apart from the original',
        edited.every(
          (p) => p.hasProcessed && p.processedPath != p.originalPath,
        ),
      );

      // Reset one, reorder, update, replace, delete, restore.
      await pages.resetToOriginal(added[0].id);
      await pages.reorder(
        docId,
        added.map((p) => p.id).toList().reversed.toList(),
      );
      await pages.updateParameters(
        added[1].id,
        PageParameters(quarterTurns: 2, sharpness: 0.5),
      );
      final replacement = capture(DocumentId.generate());
      await storage.writeAtomic(replacement.originalPath, [7, 7]);
      await pages.replace(added[2].id, replacement);
      await pages.softDelete(added[3].id);
      await pages.restore(added[3].id);
      await pages.softDelete(added[4].id);
      final alive = await pages.pagesOf(docId);
      check(
        'four pages are left after the replace and one delete',
        alive.length == 4,
        alive.length,
      );
      check(
        'positions are 0 to 3 with no gap',
        alive.map((p) => p.position).join() == '0123',
      );
      check(
        'the page count of the document follows (4)',
        (await foundation.documents.get(docId))!.pageCount == 4,
      );
      check(
        'the deleted pages are kept and can be listed',
        (await pages.deletedPagesOf(docId)).length == 2,
      );

      // The originals.
      var same = true;
      for (final entry in originals.entries) {
        final file = storage.resolve(entry.key);
        if (!file.existsSync() ||
            !_equal(await file.readAsBytes(), entry.value)) {
          same = false;
        }
      }
      check('every original is still there, byte for byte', same);

      // The documents of the person.
      final after = [
        ...await foundation.documents.list(),
        ...await foundation.documents.listDeleted(),
      ].where((d) => d.id != docId).toList();
      check(
        'the documents of the person are untouched',
        after.length == before.length &&
            after.every((d) => beforeIds.contains(d.id)),
        after.length,
      );
    } catch (error, stack) {
      failed++;
      _say('FAIL exception $error');
      debugPrint('$stack');
    } finally {
      // Remove only what this check made.
      final f = foundation;
      final id = docId;
      if (f != null && id != null) {
        try {
          await f.database.customStatement(
            'DELETE FROM pages WHERE document_id = ?',
            [id],
          );
          await f.database.customStatement(
            'DELETE FROM documents WHERE id = ?',
            [id],
          );
          await f.storage.deleteDirectory('pages/$id');
          final folder = Directory(
            '${f.storage.databaseFile.parent.path}/pages/$id',
          );
          _say(
            folder.existsSync()
                ? 'FAIL clean-up left a folder'
                : 'PASS cleaned up',
          );
          if (folder.existsSync()) failed++;
        } catch (error) {
          failed++;
          _say('FAIL clean-up $error');
        }
      }
    }
    _say(failed == 0 ? 'DONE ALL PASSED' : 'DONE $failed FAILED');
  }

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('Pages check')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final line in _lines) Text(line)],
        ),
      ),
    );
  }
}

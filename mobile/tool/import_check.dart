// A check of the import pipeline on a real phone (P5, the import task).
//
// Build and install it as its own app:
//   flutter build apk --debug -t tool/import_check.dart
// At start it makes small PDF, JPEG, PNG and WebP files, a text file and a
// fake PDF in the cache, imports them into the real app-private storage, and
// writes one line per step to the log (`DOXORA_IMPORT_CHECK`) and on screen.
// Then it removes every test document and file it made.
//
// The button opens the real system picker. Whatever is chosen is imported into
// the private storage and listed; "Remove test imports" deletes it again.
import 'dart:io';

import 'package:document_app/features/documents/data/document_importer.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/data/file_picker_document_picker.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'sample_files.dart';

void main() => runApp(const _CheckApp());

class _CheckApp extends StatefulWidget {
  const _CheckApp();

  @override
  State<_CheckApp> createState() => _CheckAppState();
}

class _CheckAppState extends State<_CheckApp> {
  final List<String> _lines = [];
  DocumentStorage? _foundation;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _say(String line) {
    debugPrint('DOXORA_IMPORT_CHECK $line');
    if (mounted) setState(() => _lines.add(line));
  }

  List<int> _pdf(int seed) => [
    ...'%PDF-1.7\n'.codeUnits,
    for (var i = 0; i < 4000; i++) (i * 7 + seed) % 256,
    ...'\n%%EOF'.codeUnits,
  ];

  List<int> _jpeg() => [
    0xFF,
    0xD8,
    0xFF,
    0xE0,
    for (var i = 0; i < 900; i++) i % 256,
    0xFF,
    0xD9,
  ];

  List<int> _png() => [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    for (var i = 0; i < 700; i++) i % 256,
  ];

  List<int> _webp() => [
    ...'RIFF'.codeUnits,
    1,
    2,
    3,
    4,
    ...'WEBP'.codeUnits,
    for (var i = 0; i < 500; i++) i % 256,
  ];

  Future<void> _removeAllDocuments(DocumentStorage foundation) async {
    final all = [
      ...await foundation.documents.list(),
      ...await foundation.documents.listDeleted(),
    ];
    await foundation.database.delete(foundation.database.documents).go();
    for (final d in all) {
      await foundation.storage.deleteDirectory('pages/${d.id}');
    }
  }

  Future<void> _run() async {
    var failed = 0;
    void check(String name, bool ok, [Object? detail]) {
      if (!ok) failed++;
      _say(
        '${ok ? 'PASS' : 'FAIL'} $name${detail == null ? '' : ' ($detail)'}',
      );
    }

    Directory? samples;
    try {
      final foundation = await DocumentStorage.open();
      _foundation = foundation;
      final cache = await getTemporaryDirectory();
      samples = await Directory('${cache.path}/import_check').create();

      Future<File> sample(String name, List<int> bytes) async {
        final file = File('${samples!.path}/$name');
        await file.writeAsBytes(bytes);
        return file;
      }

      // One file of every supported format, then what must be refused.
      final supported = <String, List<int>>{
        'Rental agreement.pdf': _pdf(1),
        'photo.jpg': _jpeg(),
        'scan.jpeg': [..._jpeg(), 1],
        'فاتورة.png': _png(),
        'web.webp': _webp(),
        'letter.doc': buildDoc(),
        'letter.docx': buildDocx(),
        'letter.odt': buildOdt(),
        'letter.rtf': buildRtf(),
        'budget.xls': buildXls(),
        'budget.xlsx': buildXlsx(),
        'table.csv': buildCsv(),
        'budget.ods': buildOds(),
        'slides.ppt': buildPpt(),
        'slides.pptx': buildPptx(),
        'slides.odp': buildOdp(),
        'notes.txt': buildText('Hello from Doxora\n'),
        'readme.md': buildMarkdown(),
      };
      final sources = <ImportSource>[];
      for (final entry in supported.entries) {
        sources.add(FileImportSource(await sample(entry.key, entry.value)));
      }
      final pdfAgain = await sample('Same file.pdf', _pdf(1));
      sources.add(FileImportSource(pdfAgain));
      sources.add(
        FileImportSource(await sample('notes.xyz', buildText('x\n'))),
      );
      sources.add(FileImportSource(await sample('fake.docx', buildXlsx())));
      sources.add(
        FileImportSource(await sample('fake.pdf', buildText('not a pdf'))),
      );
      sources.add(FileImportSource(File('${samples.path}/gone.pdf')));

      final progress = <ImportProgress>[];
      final report = await foundation.importer.importAll(
        sources,
        onProgress: progress.add,
      );

      check(
        '18 formats imported',
        report.imported.length == 18,
        report.imported.length,
      );
      check('1 duplicate found', report.duplicates.length == 1);
      check(
        '4 files refused with the right reasons',
        report.failures.map((f) => f.reason.name).join(',') ==
            'unsupportedType,corrupt,corrupt,notFound',
        report.failures.map((f) => f.reason.name).join(','),
      );
      check(
        'progress was reported',
        progress.isNotEmpty && progress.last.fileCount == sources.length,
      );

      final listed = await foundation.documents.list();
      check('18 documents in the database', listed.length == 18, listed.length);
      var disk = true;
      for (final d in listed) {
        final onDisk = foundation.storage.exists(d.relativePath);
        final size = onDisk
            ? await foundation.storage.length(d.relativePath)
            : -1;
        if (!onDisk || size != d.sizeBytes) disk = false;
      }
      check('every record has its file, with the same size', disk);
      final pages = Directory(
        '${foundation.storage.databaseFile.parent.path}/pages',
      );
      final folders = pages.listSync().whereType<Directory>().length;
      check(
        '18 document folders, none left by the refused files',
        folders == 18,
        folders,
      );
      final counts = {
        for (final kind in DocumentKind.values)
          kind.name: listed.where((d) => d.kind == kind).length,
      };
      check(
        'categories',
        counts.toString() == '{pdf: 1, image: 4, word: 4, spreadsheet: 4, presentation: 3, text: 2}',
        counts,
      );
      check(
        'extensions kept',
        listed.map((d) => d.extension).toSet().length == 17,
        (listed.map((d) => d.extension).toList()..sort()).join(','),
      );
      check(
        'Arabic file name kept',
        listed.where((d) => d.originalFileName == 'فاتورة.png').length == 1,
      );
      var same = true;
      for (final d in listed) {
        final stored = await foundation.storage
            .resolve(d.relativePath)
            .readAsBytes();
        final source = supported[d.originalFileName];
        if (source != null && stored.length != source.length) same = false;
      }
      check('stored bytes have the size of the originals', same);

      await _removeAllDocuments(foundation);
      check(
        'cleaned up',
        (await foundation.documents.list()).isEmpty && pages.listSync().isEmpty,
      );
      await samples.delete(recursive: true);
    } catch (error, stack) {
      failed++;
      _say('FAIL exception $error');
      debugPrint('$stack');
    }
    _say(failed == 0 ? 'DONE ALL PASSED' : 'DONE $failed FAILED');
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pick() async {
    final foundation = _foundation;
    if (foundation == null) return;
    setState(() => _busy = true);
    try {
      const picker = FilePickerDocumentPicker();
      final chosen = await picker.pickDocuments();
      _say('PICKER chosen ${chosen.length}');
      final report = await foundation.importer.importAll(chosen);
      for (final outcome in report.outcomes) {
        _say(switch (outcome) {
          ImportSucceeded(:final document) =>
            'PICKER imported ${outcome.name} (${document.sizeBytes} bytes, ${document.kind.name})',
          ImportDuplicate() => 'PICKER duplicate ${outcome.name}',
          ImportFailed(:final reason) =>
            'PICKER refused ${outcome.name}: ${reason.name}',
        });
      }
      await picker.releaseTemporaryFiles();
    } catch (error) {
      _say('PICKER error $error');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _removeTestImports() async {
    final foundation = _foundation;
    if (foundation == null) return;
    await _removeAllDocuments(foundation);
    _say('PICKER removed every test import');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('Import check')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    key: const Key('pick'),
                    onPressed: _busy ? null : _pick,
                    child: const Text('Choose files'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : _removeTestImports,
                    child: const Text('Remove test imports'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [for (final line in _lines) Text(line)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// A check of the text reading (roadmap Phase 9) on a real phone, with the
// production code: the Tesseract engine, the picture and PDF page sources, the
// stored text and the search.
//
// Build it as its own app, in release mode, and install it over the app:
//   flutter build apk --release --target-platform android-arm64 -t tool/ocr_check.dart
// It reads the pictures (`NAME.jpg`) and their text (`NAME.txt`) from `ocr_corpus/`
// in the app's external files folder (pushed there with adb) and writes one line
// per measurement to the log (`DOXORA_OCR`), to `ocr_check_results.txt` and to
// the screen. It never touches the documents of the person: the text goes to a
// database in memory and the PDFs to `ocr_work/`.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/ocr/tesseract_engine.dart';
import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:document_app/features/ocr/data/drift_ocr_text_repository.dart';
import 'package:document_app/features/ocr/data/file_ocr_page_sources.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const _App());

class _App extends StatefulWidget {
  const _App();

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  final List<String> _lines = [];
  File? _out;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _say(String line) {
    debugPrint('DOXORA_OCR $line');
    _out?.writeAsStringSync(
      '$line${Platform.lineTerminator}',
      mode: FileMode.append,
      flush: true,
    );
    if (mounted) setState(() => _lines.add(line));
  }

  static String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(0);

  /// The languages each page is read in.
  static Set<OcrLanguage> _languagesOf(String name) {
    if (name.startsWith('ar')) {
      return {OcrLanguage.arabic, OcrLanguage.english};
    }
    if (name.startsWith('tr')) return {OcrLanguage.turkish};
    if (name == 'mx1') return {OcrLanguage.turkish, OcrLanguage.arabic};
    if (name == 'mx2') return {OcrLanguage.arabic, OcrLanguage.english};
    return {OcrLanguage.english};
  }

  Future<void> _run() async {
    final dir = (await getExternalStorageDirectory())!;
    // The second, independent set of degraded pages (`mode_candidates_b`) has its
    // own folder, work folder and results file, apart from the first set.
    final second =
        File('${dir.path}/mode_candidates_b').existsSync() ||
        File('${dir.path}/mode_auto_b').existsSync();
    final suffix = second ? '_b' : '';
    _out = File('${dir.path}/ocr_check_results$suffix.txt');
    if (_out!.existsSync()) _out!.deleteSync();
    final corpus = Directory('${dir.path}/ocr_corpus$suffix');
    if (!corpus.existsSync()) {
      _say('NO CORPUS in ${corpus.path}');
      return;
    }
    final work = Directory('${dir.path}/ocr_work$suffix')
      ..createSync(recursive: true);
    const engine = TesseractEngine();
    final names = [
      for (final f in corpus.listSync())
        if (f is File &&
            f.path.endsWith('.txt') &&
            (second || File(f.path.replaceAll('.txt', '.jpg')).existsSync()))
          f.uri.pathSegments.last.replaceAll('.txt', ''),
    ]..sort();
    _say('START ${names.length} pages, rss ${_mb(ProcessInfo.currentRss)} MB');
    if (File('${dir.path}/mode_auto').existsSync() ||
        File('${dir.path}/mode_auto_b').existsSync()) {
      await _auto(
        corpus,
        work,
        names,
        engine,
        variants: second ? const ['_b1', '_b2', '_b3'] : const ['', '_photo'],
      );
      _say('END peak rss ${_mb(ProcessInfo.maxRss)} MB');
      return;
    }
    if (second) {
      await _candidates(
        corpus,
        work,
        names,
        engine,
        variants: const ['_b1', '_b2', '_b3'],
      );
      _say('END peak rss ${_mb(ProcessInfo.maxRss)} MB');
      return;
    }
    if (File('${dir.path}/mode_candidates').existsSync()) {
      await _candidates(corpus, work, names, engine);
      _say('END peak rss ${_mb(ProcessInfo.maxRss)} MB');
      return;
    }
    if (File('${dir.path}/mode_experiments').existsSync()) {
      await _experiments(corpus, work, names, engine);
      _say('END peak rss ${_mb(ProcessInfo.maxRss)} MB');
      return;
    }
    if (File('${dir.path}/mode_languages').existsSync()) {
      await _compareLanguages(corpus, work, names, engine);
      _say('END peak rss ${_mb(ProcessInfo.maxRss)} MB');
      return;
    }

    // 1. Every picture, clean and as a photo.
    final read = <String, String>{};
    var peak = 0;
    for (final name in names) {
      for (final variant in ['', '_photo']) {
        final file = File('${corpus.path}/$name$variant.jpg');
        if (!file.existsSync()) continue;
        final source = PictureOcrPageSource([file]);
        final sw = Stopwatch()..start();
        final image = await source.imageOf(0);
        final decodeMs = sw.elapsedMilliseconds;
        sw.reset();
        try {
          final result = await engine.recognize(image, _languagesOf(name));
          final truth = File('${corpus.path}/$name.txt').readAsStringSync();
          final cer = _cer(truth, result.text);
          if (variant.isEmpty) read[name] = result.text;
          peak = math.max(peak, ProcessInfo.maxRss);
          _say(
            'PAGE $name$variant ${image.width}x${image.height} decode $decodeMs ms '
            'read ${sw.elapsedMilliseconds} ms cer ${cer.toStringAsFixed(1)} '
            'conf ${result.confidence.toStringAsFixed(0)} rss ${_mb(ProcessInfo.currentRss)} MB',
          );
        } catch (e) {
          _say('PAGE $name$variant FAILED $e');
        }
      }
    }
    await engine.close();

    // 2. A multi-page PDF made of the clean pages, read through PDFium.
    final pdfNames = [
      for (final n in names)
        if (!n.endsWith('_photo')) n,
    ];
    final pdf = '${work.path}/corpus.pdf';
    await const FilePdfEngine().imagesToPdf(
      PdfJob(
        pages: [
          for (final n in pdfNames) PdfPageInput(path: '${corpus.path}/$n.jpg'),
        ],
        outputPath: pdf,
        layout: const PdfLayout.a4(),
      ),
    );
    final pdfRead = <String>[];
    final pdfSource = await PdfOcrPageSource.open(pdf);
    _say('PDF ${pdfSource.pageCount} pages, ${File(pdf).lengthSync()} bytes');
    final rssBefore = ProcessInfo.currentRss;
    final pdfWatch = Stopwatch()..start();
    for (var i = 0; i < pdfSource.pageCount; i++) {
      final sw = Stopwatch()..start();
      final image = await pdfSource.imageOf(i);
      final renderMs = sw.elapsedMilliseconds;
      sw.reset();
      final result = await engine.recognize(image, _languagesOf(pdfNames[i]));
      pdfRead.add(result.text);
      final truth = File('${corpus.path}/${pdfNames[i]}.txt')
          .readAsStringSync();
      peak = math.max(peak, ProcessInfo.maxRss);
      _say(
        'PDFPAGE ${i + 1} ${pdfNames[i]} ${image.width}x${image.height} '
        'render $renderMs ms read ${sw.elapsedMilliseconds} ms '
        'cer ${_cer(truth, result.text).toStringAsFixed(1)} rss ${_mb(ProcessInfo.currentRss)} MB',
      );
    }
    _say(
      'PDFTOTAL ${pdfWatch.elapsedMilliseconds} ms, rss ${_mb(rssBefore)} -> '
      '${_mb(ProcessInfo.currentRss)} MB',
    );
    await pdfSource.dispose();
    await engine.close();

    // 3. Cancel: stop a dense page after 300 ms and time the stop.
    if (names.contains('ar4')) {
      final source = PictureOcrPageSource([File('${corpus.path}/ar4.jpg')]);
      final image = await source.imageOf(0);
      final sw = Stopwatch()..start();
      final run = engine.recognize(image, {OcrLanguage.arabic});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final cancelAt = sw.elapsedMilliseconds;
      unawaited(engine.cancel());
      String outcome;
      try {
        await run;
        outcome = 'finished before the stop';
      } on OcrException catch (e) {
        outcome = e.code.name;
      }
      _say(
        'CANCEL asked at $cancelAt ms, answer "$outcome" after '
        '${sw.elapsedMilliseconds - cancelAt} ms',
      );
      // And a new read works straight afterwards (it waits behind the page
      // that was stopped, so its time shows what the person would wait).
      final again0 = sw.elapsedMilliseconds;
      final again = await engine.recognize(image, {OcrLanguage.arabic});
      _say(
        'CANCEL then read again: ${again.text.length} characters, '
        'started at ${again0 - cancelAt} ms after the answer, '
        'done ${sw.elapsedMilliseconds - again0} ms later',
      );
      await engine.close();
    }

    // 4. Search in the stored text: words of every page, in three spellings.
    final db = AppDatabase.forExecutor(NativeDatabase.memory());
    final documents = DriftDocumentRepository(db);
    final texts = DriftOcrTextRepository(db);
    final ids = <String, String>{};
    for (final name in pdfNames) {
      final id = DocumentId.generate();
      ids[name] = id;
      await documents.create(
        Document(
          id: id,
          title: name,
          originalFileName: '$name.pdf',
          kind: DocumentKind.pdf,
          mimeType: 'application/pdf',
          source: DocumentSource.import,
          sizeBytes: 1,
          relativePath: 'pages/$id/original/p.pdf',
          createdAt: DateTime.now().toUtc(),
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      await texts.replaceDocument(id, [
        OcrPage(
          documentId: id,
          pageNumber: 1,
          language: 'x',
          text: pdfRead[pdfNames.indexOf(name)],
          confidence: 0,
        ),
      ]);
    }
    var asked = 0;
    var found = 0;
    final misses = <String>[];
    final watch = Stopwatch()..start();
    for (final name in pdfNames) {
      final truth = File('${corpus.path}/$name.txt').readAsStringSync();
      final words = truth
          .split(RegExp(r'\s+'))
          .where((w) => w.runes.length >= 4 && !RegExp(r'[0-9@/:]').hasMatch(w))
          .map((w) => w.replaceAll(RegExp(r'[^\p{L}\p{M}]', unicode: true), ''))
          .where((w) => w.runes.length >= 4)
          .toList();
      if (words.length < 3) continue;
      final picks = {
        words[words.length ~/ 5],
        words[words.length ~/ 2],
        words[words.length * 4 ~/ 5],
      };
      var variant = 0;
      for (final word in picks) {
        final query = switch (variant++ % 3) {
          0 => word,
          1 => word.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase(),
          _ => normalizeForSearch(word),
        };
        asked++;
        final hits = await texts.search(searchTerms(query));
        if (hits.any((h) => h.documentId == ids[name])) {
          found++;
        } else {
          misses.add('$name:$query');
        }
      }
    }
    _say(
      'SEARCH $found of $asked found the right document '
      '(${(100 * found / math.max(1, asked)).toStringAsFixed(0)} %), '
      '${watch.elapsedMilliseconds} ms in all; misses ${misses.join(' ')}',
    );
    await db.close();

    _say('END peak rss ${_mb(math.max(peak, ProcessInfo.maxRss))} MB');
  }

  /// The reading of the app itself (`recognize`, with the choice of the
  /// preparation it makes by itself) on every picture, one line each (`AUTO`):
  /// the check that what the app does is what the measurements said.
  Future<void> _auto(
    Directory corpus,
    Directory work,
    List<String> names,
    TesseractEngine engine, {
    List<String> variants = const ['', '_photo'],
  }) async {
    await engine.keepAwake(true);
    final saved = Directory('${work.path}/auto')..createSync(recursive: true);
    final warmed = <String>{};
    for (final name in names) {
      for (final variant in variants) {
        final file = File('${corpus.path}/$name$variant.jpg');
        if (!file.existsSync()) continue;
        final languages = _languagesOf(name);
        final image = await PictureOcrPageSource([file]).imageOf(0);
        if (warmed.add(ocrLanguageCode(languages))) {
          await engine.recognize(image, languages);
        }
        final truth = File('${corpus.path}/$name.txt').readAsStringSync();
        final sw = Stopwatch()..start();
        final result = await engine.recognize(image, languages);
        File('${saved.path}/AUTO__$name$variant.txt')
            .writeAsStringSync(result.text);
        _say(
          'AUTO $name$variant read ${sw.elapsedMilliseconds} ms '
          'cer ${_cer(truth, result.text).toStringAsFixed(2)} '
          'conf ${result.confidence.toStringAsFixed(0)} '
          'rss ${_mb(ProcessInfo.currentRss)} MB',
        );
      }
    }
    await engine.close();
    await engine.keepAwake(false);
  }

  /// The second round of the accuracy study (roadmap AC1): the candidates of the
  /// first round (page segmentation 6, sharpening, background normalisation) and
  /// their pairs, read again next to the baseline in the same run, with the
  /// confidence of the engine and the memory of the process on each line
  /// (`CAND`). The texts are kept in `cand/` and the score is the same `_cer`.
  Future<void> _candidates(
    Directory corpus,
    Directory work,
    List<String> names,
    TesseractEngine engine, {
    List<String> variants = const ['', '_photo'],
  }) async {
    await engine.keepAwake(true);
    final saved = Directory('${work.path}/cand')..createSync(recursive: true);
    String safe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
    final settings = <String, ({int psm, String prep})>{
      'base': (psm: 3, prep: 'none'),
      'psm6': (psm: 6, prep: 'none'),
      'unsharp': (psm: 3, prep: 'unsharp'),
      'bgnorm': (psm: 3, prep: 'bgnorm'),
      'psm6+unsharp': (psm: 6, prep: 'unsharp'),
      'psm6+bgnorm': (psm: 6, prep: 'bgnorm'),
      'bgnorm+unsharp': (psm: 3, prep: 'bgnorm+unsharp'),
    };
    final pages = <(String, File)>[
      for (final name in names)
        for (final variant in variants)
          if (File('${corpus.path}/$name$variant.jpg').existsSync())
            ('$name$variant', File('${corpus.path}/$name$variant.jpg')),
    ];
    String baseOf(String page) =>
        page.replaceAll('_photo', '').replaceAll(RegExp(r'_b\d$'), '');
    for (final entry in settings.entries) {
      final warmed = <String>{};
      for (final (page, file) in pages) {
        final languages = _languagesOf(baseOf(page));
        final image = await PictureOcrPageSource([file]).imageOf(0);
        if (warmed.add(ocrLanguageCode(languages))) {
          await engine.recognizeTuned(
            image,
            languages,
            psm: entry.value.psm,
            prep: entry.value.prep,
          );
        }
        final truth = File('${corpus.path}/${baseOf(page)}.txt')
            .readAsStringSync();
        final sw = Stopwatch()..start();
        final result = await engine.recognizeTuned(
          image,
          languages,
          psm: entry.value.psm,
          prep: entry.value.prep,
        );
        File('${saved.path}/CAND__${safe(entry.key)}__$page.txt')
            .writeAsStringSync(result.text);
        _say(
          'CAND ${entry.key} $page read ${sw.elapsedMilliseconds} ms '
          'cer ${_cer(truth, result.text).toStringAsFixed(2)} '
          'conf ${result.confidence.toStringAsFixed(0)} '
          'rss ${_mb(ProcessInfo.currentRss)} MB',
        );
      }
      await engine.close();
    }
    await engine.keepAwake(false);
  }

  /// The accuracy study of the Arabic reading (roadmap AC1): the same pages, the
  /// same languages for each page as the first check, read with several settings
  /// of Tesseract and of the preparation of the picture, and with the filters of
  /// the scanner of the app (P7-T9). The score is the same `_cer` as always. One
  /// line for each page and setting (`EXP`, `FILTER`); a setting runs all pages
  /// in a row, after an untimed read of the first page of each language set (it
  /// loads the language data), so the times do not include loading.
  Future<void> _experiments(
    Directory corpus,
    Directory work,
    List<String> names,
    TesseractEngine engine,
  ) async {
    await engine.keepAwake(true);
    // The text of every read is kept (`study/<kind>__<setting>__<page>.txt`), so
    // that the word error rate and the examples can be worked out afterwards from
    // exactly what the engine returned. The CER on the lines is computed as always.
    final study = Directory('${work.path}/study')..createSync(recursive: true);
    String safe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
    final settings = <String, ({int psm, double scale, String prep})>{
      'base': (psm: 3, scale: 1, prep: 'none'),
      'psm6': (psm: 6, scale: 1, prep: 'none'),
      'psm4': (psm: 4, scale: 1, prep: 'none'),
      'scale1.5': (psm: 3, scale: 1.5, prep: 'none'),
      'bgnorm': (psm: 3, scale: 1, prep: 'bgnorm'),
      'otsu': (psm: 3, scale: 1, prep: 'otsu'),
      'bgnorm+otsu': (psm: 3, scale: 1, prep: 'bgnorm+otsu'),
      'unsharp': (psm: 3, scale: 1, prep: 'unsharp'),
      'psm6+scale1.5': (psm: 6, scale: 1.5, prep: 'none'),
    };
    final pages = <(String, File)>[
      for (final name in names)
        for (final variant in ['', '_photo'])
          if (File('${corpus.path}/$name$variant.jpg').existsSync())
            ('$name$variant', File('${corpus.path}/$name$variant.jpg')),
    ];
    String baseOf(String page) => page.replaceAll('_photo', '');
    for (final entry in settings.entries) {
      final cfg = entry.value;
      final warmed = <String>{};
      for (final (page, file) in pages) {
        final languages = _languagesOf(baseOf(page));
        final key = ocrLanguageCode(languages);
        final image = await PictureOcrPageSource([file]).imageOf(0);
        if (warmed.add(key)) {
          await engine.recognizeTuned(
            image,
            languages,
            psm: cfg.psm,
            scale: cfg.scale,
            prep: cfg.prep,
          );
        }
        final truth = File('${corpus.path}/${baseOf(page)}.txt')
            .readAsStringSync();
        final sw = Stopwatch()..start();
        final result = await engine.recognizeTuned(
          image,
          languages,
          psm: cfg.psm,
          scale: cfg.scale,
          prep: cfg.prep,
        );
        File('${study.path}/EXP__${safe(entry.key)}__$page.txt')
            .writeAsStringSync(result.text);
        _say(
          'EXP ${entry.key} $page read ${sw.elapsedMilliseconds} ms '
          'cer ${_cer(truth, result.text).toStringAsFixed(2)}',
        );
      }
      await engine.close();
    }

    // The filters of the scanner of the app on the pictures, then the plain read.
    const processor = DartImageProcessor();
    final filters = {
      'grayscale': RenderFilter.grayscale,
      'blackWhite': RenderFilter.blackWhite,
      'magicColor': RenderFilter.magicColor,
    };
    final out = Directory('${work.path}/filtered')..createSync(recursive: true);
    for (final entry in filters.entries) {
      final warmed = <String>{};
      for (final (page, file) in pages) {
        if (!page.endsWith('_photo') && !baseOf(page).startsWith('ar')) {
          continue; // clean Arabic pages and every photograph
        }
        final languages = _languagesOf(baseOf(page));
        final key = ocrLanguageCode(languages);
        final target = '${out.path}/${entry.key}_$page.jpg';
        try {
          await processor.renderPage(
            sourcePath: file.path,
            parameters: RenderParameters(filter: entry.value),
            outputPath: target,
          );
        } catch (e) {
          _say('FILTER ${entry.key} $page FAILED $e');
          continue;
        }
        final image = await PictureOcrPageSource([File(target)]).imageOf(0);
        if (warmed.add(key)) await engine.recognize(image, languages);
        final truth = File('${corpus.path}/${baseOf(page)}.txt')
            .readAsStringSync();
        final sw = Stopwatch()..start();
        final result = await engine.recognize(image, languages);
        File('${study.path}/FILTER__${safe(entry.key)}__$page.txt')
            .writeAsStringSync(result.text);
        _say(
          'FILTER ${entry.key} $page read ${sw.elapsedMilliseconds} ms '
          'cer ${_cer(truth, result.text).toStringAsFixed(2)}',
        );
        File(target).deleteSync();
      }
      await engine.close();
    }
    await engine.keepAwake(false);
  }

  /// Every page, clean and photographed, read with Arabic alone and with Arabic
  /// and English, by the same code and against the same text. One line for each
  /// page and setting (`LANG`), and the text itself in `ocr_work/lang_compare/`.
  /// A setting is run for all pages in a row, after one read that is not counted
  /// (it loads the language data), so the times do not include loading.
  Future<void> _compareLanguages(
    Directory corpus,
    Directory work,
    List<String> names,
    TesseractEngine engine,
  ) async {
    final out = Directory('${work.path}/lang_compare')
      ..createSync(recursive: true);
    final settings = <String, Set<OcrLanguage>>{
      'ara': {OcrLanguage.arabic},
      'ara+eng': {OcrLanguage.arabic, OcrLanguage.english},
    };
    final tokens = RegExp(r'[A-Za-z0-9][A-Za-z0-9@./:\-]{2,}');
    for (final setting in settings.entries) {
      final warm = PictureOcrPageSource([File('${corpus.path}/en2.jpg')]);
      await engine.recognize(await warm.imageOf(0), setting.value);
      for (final name in names) {
        for (final variant in ['', '_photo']) {
          final file = File('${corpus.path}/$name$variant.jpg');
          if (!file.existsSync()) continue;
          final truth = File('${corpus.path}/$name.txt').readAsStringSync();
          final image = await PictureOcrPageSource([file]).imageOf(0);
          final sw = Stopwatch()..start();
          final result = await engine.recognize(image, setting.value);
          final ms = sw.elapsedMilliseconds;
          File(
            '${out.path}/$name${variant}__${setting.key.replaceAll('+', '_')}.txt',
          ).writeAsStringSync(result.text);
          // Latin words in the result that the page does not have: Arabic
          // read as Latin letters.
          final truthLatin = {
            for (final m in RegExp(r'[A-Za-z]{2,}').allMatches(truth))
              m.group(0)!.toLowerCase(),
          };
          final alien = [
            for (final m in RegExp(r'[A-Za-z]{2,}').allMatches(result.text))
              if (!truthLatin.contains(m.group(0)!.toLowerCase())) m.group(0)!,
          ];
          // Codes, numbers, addresses and Latin words of the page that came
          // out exactly as written.
          final wanted = {
            for (final m in tokens.allMatches(truth)) m.group(0)!,
          };
          final got = wanted.where(result.text.contains).length;
          _say(
            'LANG ${setting.key} $name$variant read $ms ms '
            'cer ${_cer(truth, result.text).toStringAsFixed(1)} '
            'alienLatin ${alien.length} codes $got/${wanted.length}',
          );
        }
      }
      await engine.close();
    }
  }

  /// The character error rate, in percent, after the same neutral clean-up on
  /// both sides: marks, tatweel and bidi controls removed, white space merged.
  static double _cer(String truth, String read) {
    final a = _clean(truth);
    final b = _clean(read);
    if (a.isEmpty) return b.isEmpty ? 0 : 100;
    final x = a.runes.toList();
    final y = b.runes.toList();
    var previous = List<int>.generate(y.length + 1, (i) => i);
    for (var i = 1; i <= x.length; i++) {
      final current = List<int>.filled(y.length + 1, 0)..[0] = i;
      for (var j = 1; j <= y.length; j++) {
        current[j] = math.min(
          math.min(current[j - 1] + 1, previous[j] + 1),
          previous[j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1),
        );
      }
      previous = current;
    }
    return 100 * previous[y.length] / x.length;
  }

  static String _c(int code) => String.fromCharCode(code);

  // Arabic marks and tatweel, bidi controls, and the dash styles.
  static final RegExp _marks = RegExp(
    '[${_c(0x64B)}-${_c(0x65F)}${_c(0x670)}${_c(0x640)}'
    '${_c(0x200E)}${_c(0x200F)}${_c(0x202A)}-${_c(0x202E)}]',
  );
  static final RegExp _dashes = RegExp('[${_c(0x2010)}-${_c(0x2015)}]');

  static String _clean(String text) => text
      .replaceAll(_marks, '')
      .replaceAll(_dashes, '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(8),
          children: [
            for (final line in _lines)
              Text(line, style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    ),
  );
}

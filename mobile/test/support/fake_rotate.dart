import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_page_thumbnails.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// What one file is, for [FakeRotateWorld].
class FakeRotateFile {
  FakeRotateFile({
    this.pages = 12,
    List<int>? turns,
    this.outline = 3,
    this.password,
    this.signed = false,
    this.failWith,
    List<String>? shapes,
    List<String>? texts,
  }) : turns = turns ?? List.filled(pages, 0),
       // The text of each page, which a reordering can be followed by.
       texts =
           texts ?? [for (var i = 0; i < pages; i++) 'text of page ${i + 1}'],
       // Pages of different sizes, so that a reordering can be followed.
       shapes = shapes ?? [for (var i = 0; i < pages; i++) '${100 + i}x200'];

  final int pages;

  /// The rotation each page already has (quarter turns, 0 to 3).
  final List<int> turns;

  /// How many nodes its outline has.
  final int outline;

  /// The size of each page, as text.
  final List<String> shapes;

  /// The text of each page.
  final List<String> texts;

  /// If set, the file is protected and this is the password.
  final String? password;

  final bool signed;

  /// If set, opening fails with this.
  final PdfOpenErrorCode? failWith;
}

/// An open file of [FakeRotateWorld]: its pages, rotations and outline, which
/// the "save" changes in memory just as PDFium does.
class FakeRotateOpened implements OpenedPdf {
  FakeRotateOpened(this.path, this.file, {required this.wasProtected})
    : turns = List.of(file.turns),
      shapes = List.of(file.shapes),
      texts = List.of(file.texts),
      outline = file.outline;

  final String path;
  final FakeRotateFile file;

  @override
  final bool wasProtected;

  final List<int> turns;
  final List<String> shapes;
  final List<String> texts;
  int outline;
  bool disposed = false;

  @override
  int get pageCount => file.pages;

  @override
  void dispose() => disposed = true;
}

/// One object that is the opener, the assembler and the signature detector of
/// a rotation test, so that what "save" writes is what "open" reads back.
class FakeRotateWorld
    implements PdfOpener, PdfPageAssembler, PdfSignatureDetector {
  FakeRotateWorld(this.pdf);

  /// The bytes every saved file has (a valid PDF for the runner's check).
  final Uint8List pdf;

  /// The files by path (the sources and, after a save, the results).
  final Map<String, FakeRotateFile> files = {};

  /// What was asked: path and password of every open, in order.
  final List<(String path, String? password)> opens = [];
  final List<FakeRotateOpened> opened = [];

  /// Every save: the turns asked for and whether it was incremental.
  final List<(List<int> turns, bool incremental)> saves = [];
  final List<String> signatureChecks = [];

  /// Every `savePages`: the pages asked for, in order.
  final List<List<int>> reorders = [];

  /// Faults for the tests: what the "save" does wrong.
  bool dropProtection = false;
  int? wrongTurnOnPage; // 0-based page whose result has the wrong rotation
  bool swapFirstTwoInResult = false; // a reordering that puts the wrong pages
  bool keepSourceOrder = false; // the engine's no-op: the order does not change
  int outlineLost = 0;
  int? pagesInResult;
  Object? saveFailure;
  int writtenAtEnd = 0;

  /// If set, the save waits for this before it writes.
  Completer<void>? gate;

  /// Called when a save starts (to cancel from inside, for example).
  void Function()? onSaveStart;

  @override
  Future<OpenedPdf> open(String path, {String? password}) async {
    opens.add((path, password));
    final file = files[path] ?? FakeRotateFile();
    final failure = file.failWith;
    if (failure != null) throw PdfOpenException(failure);
    final required = file.password;
    if (required != null) {
      if (password == null) {
        throw const PdfOpenException(PdfOpenErrorCode.passwordRequired);
      }
      if (password != required) {
        throw const PdfOpenException(PdfOpenErrorCode.wrongPassword);
      }
    }
    final result = FakeRotateOpened(path, file, wasProtected: required != null);
    opened.add(result);
    return result;
  }

  @override
  Future<bool> isSigned(File file) async {
    signatureChecks.add(file.path);
    return files[file.path]?.signed ?? false;
  }

  @override
  Future<void> saveRotated(
    OpenedPdf source,
    List<int> quarterTurns,
    File output, {
    required CancelToken cancel,
    bool incremental = false,
    void Function(int bytesWritten)? onWritten,
  }) async {
    final from = source as FakeRotateOpened;
    saves.add((List.of(quarterTurns), incremental));
    onSaveStart?.call();
    final wait = gate;
    if (wait != null) await wait.future;
    if (cancel.isCancelled) throw const ToolCancelled();
    final failure = saveFailure;
    if (failure != null) throw failure;
    // PDFium turns the pages of the open document itself.
    for (var i = 0; i < quarterTurns.length; i++) {
      from.turns[i] = (from.turns[i] + quarterTurns[i]) & 3;
    }
    final resultTurns = List.of(from.turns);
    final wrong = wrongTurnOnPage;
    if (wrong != null) resultTurns[wrong] = (resultTurns[wrong] + 1) & 3;
    output.writeAsBytesSync(pdf);
    onWritten?.call(pdf.length ~/ 2);
    onWritten?.call(pdf.length);
    files[output.path] = FakeRotateFile(
      pages: pagesInResult ?? from.file.pages,
      turns: resultTurns,
      outline: from.file.outline - outlineLost,
      password: dropProtection ? null : from.file.password,
      signed: from.file.signed,
    );
  }

  @override
  Future<PdfFacts> factsOf(OpenedPdf pdf) async {
    final from = pdf as FakeRotateOpened;
    return PdfFacts(
      quarterTurns: List.of(from.turns),
      outlineNodes: from.outline,
      pageShapes: List.of(from.shapes),
    );
  }

  /// Every `saveDocument`.
  int documentSaves = 0;

  @override
  Future<void> saveDocument(
    OpenedPdf source,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) async {
    final from = source as FakeRotateOpened;
    documentSaves++;
    onSaveStart?.call();
    final wait = gate;
    if (wait != null) await wait.future;
    if (cancel.isCancelled) throw const ToolCancelled();
    final failure = saveFailure;
    if (failure != null) throw failure;
    // The document is written as it is (the compressor changed its images in
    // memory; the fake pages are not changed by that).
    final resultTurns = List.of(from.turns);
    final wrong = wrongTurnOnPage;
    if (wrong != null) resultTurns[wrong] = (resultTurns[wrong] + 1) & 3;
    final shapes = List.of(from.shapes);
    final texts = List.of(from.texts);
    if (swapFirstTwoInResult) {
      final shape = shapes[0];
      shapes[0] = shapes[1];
      shapes[1] = shape;
      final text = texts[0];
      texts[0] = texts[1];
      texts[1] = text;
    }
    output.writeAsBytesSync(pdf);
    onWritten?.call(pdf.length ~/ 2);
    onWritten?.call(pdf.length);
    files[output.path] = FakeRotateFile(
      pages: pagesInResult ?? from.file.pages,
      turns: resultTurns,
      shapes: shapes,
      texts: texts,
      outline: from.file.outline - outlineLost,
      password: from.file.password,
      signed: from.file.signed,
    );
  }

  @override
  Future<List<String>> pageTexts(OpenedPdf pdf) async =>
      List.of((pdf as FakeRotateOpened).texts);

  @override
  Future<void> save(
    List<OpenedPdf> sources,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) => throw UnimplementedError();

  @override
  Future<void> savePages(
    OpenedPdf source,
    List<int> pages,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) async {
    final from = source as FakeRotateOpened;
    reorders.add(List.of(pages));
    onSaveStart?.call();
    final wait = gate;
    if (wait != null) await wait.future;
    if (cancel.isCancelled) throw const ToolCancelled();
    final failure = saveFailure;
    if (failure != null) throw failure;
    // The pages are imported into a new document, in this order; what the new
    // document does not carry over is the outline and the protection.
    final order = keepSourceOrder
        ? [for (var i = 1; i <= from.file.pages; i++) i]
        : pages;
    final shapes = [for (final n in order) from.shapes[n - 1]];
    final texts = [for (final n in order) from.texts[n - 1]];
    if (swapFirstTwoInResult) {
      final shape = shapes[0];
      shapes[0] = shapes[1];
      shapes[1] = shape;
      final text = texts[0];
      texts[0] = texts[1];
      texts[1] = text;
    }
    output.writeAsBytesSync(pdf);
    onWritten?.call(pdf.length ~/ 2);
    onWritten?.call(pdf.length);
    files[output.path] = FakeRotateFile(
      pages: pagesInResult ?? order.length,
      turns: [for (final n in order) from.turns[n - 1]],
      shapes: shapes,
      texts: texts,
      outline: 0,
    );
  }

  @override
  Future<int> countPages(File file) => throw UnimplementedError();
}

/// Thumbnails that paint a plain box with the number of the page.
class FakePageThumbnails implements PdfPageThumbnails {
  const FakePageThumbnails();

  @override
  Widget build(BuildContext context, OpenedPdf pdf, int pageNumber) =>
      ColoredBox(
        color: const Color(0xFFEEEEEE),
        child: Center(child: Text('thumb $pageNumber')),
      );
}

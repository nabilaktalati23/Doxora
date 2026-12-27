import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

import 'fake_pdf_viewer.dart';

/// What one file is, for [FakeMergeOpener].
class FakeSource {
  FakeSource({this.pages = 3, this.password, this.failWith});

  final int pages;

  /// If set, the file is protected and this is the password.
  final String? password;

  /// If set, opening fails with this.
  final PdfOpenErrorCode? failWith;
}

/// An opener whose files each have their own page count, password or failure.
class FakeMergeOpener implements PdfOpener {
  FakeMergeOpener(this.sources);

  /// By file path.
  final Map<String, FakeSource> sources;

  /// What was asked, in order: the path and the password given.
  final List<(String path, String? password)> calls = [];
  final List<FakeOpened> opened = [];

  @override
  Future<OpenedPdf> open(String path, {String? password}) async {
    calls.add((path, password));
    final source = sources[path] ?? FakeSource();
    final failure = source.failWith;
    if (failure != null) throw PdfOpenException(failure);
    final required = source.password;
    if (required != null) {
      if (password == null) {
        throw const PdfOpenException(PdfOpenErrorCode.passwordRequired);
      }
      if (password != required) {
        throw const PdfOpenException(PdfOpenErrorCode.wrongPassword);
      }
    }
    final pdf = FakeOpened(source.pages, wasProtected: required != null);
    opened.add(pdf);
    return pdf;
  }
}

/// An assembler that writes a given valid PDF and counts what it was given.
class FakeAssembler implements PdfPageAssembler {
  FakeAssembler(this.pdf);

  /// The bytes of the result (a valid PDF).
  final Uint8List pdf;

  /// The page count `countPages` reports; null: the sum of the sources.
  int? reportedPages;

  /// Throws this instead of saving.
  Object? failWith;

  /// If set, the save waits for it (to cancel in the middle).
  Completer<void>? gate;

  /// Writes this many bytes through `onWritten` in steps, before it ends.
  int writtenSteps = 0;

  int saves = 0;
  List<OpenedPdf> lastSources = const [];
  int _expected = 0;

  @override
  Future<void> save(
    List<OpenedPdf> sources,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) async {
    saves++;
    lastSources = List.of(sources);
    _expected = sources.fold<int>(0, (a, s) => a + s.pageCount);
    final held = gate;
    if (held != null) await held.future;
    if (cancel.isCancelled) throw const ToolCancelled();
    final error = failWith;
    if (error != null) throw error;
    output.writeAsBytesSync(pdf);
    for (var i = 1; i <= writtenSteps; i++) {
      onWritten?.call(pdf.length * i ~/ writtenSteps);
    }
  }

  /// Every `savePages` call, in order: the pages asked for.
  final List<List<int>> savedParts = [];

  /// Makes the bytes of part [index] (0-based) with these [pages]; null writes
  /// [pdf] each time.
  Uint8List Function(int index, List<int> pages)? partMaker;

  /// Throws this on the part with this number (1-based) instead of saving.
  int? failOnPart;
  Object? partFailure;

  /// Waits for this before saving the part with this number (1-based).
  int? gateOnPart;
  Completer<void>? partGate;

  /// A page count to report for the part with this number (1-based).
  final Map<int, int> pageCountForPart = {};

  final Map<String, int> _partPages = {};

  @override
  Future<void> savePages(
    OpenedPdf source,
    List<int> pages,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) async {
    savedParts.add(List.of(pages));
    final number = savedParts.length;
    if (gateOnPart == number) await partGate!.future;
    if (cancel.isCancelled) throw const ToolCancelled();
    if (failOnPart == number) throw partFailure ?? StateError('part $number');
    output.writeAsBytesSync(partMaker?.call(number - 1, pages) ?? pdf);
    _partPages[output.path] = pageCountForPart[number] ?? pages.length;
  }

  @override
  Future<void> saveRotated(
    OpenedPdf source,
    List<int> quarterTurns,
    File output, {
    required CancelToken cancel,
    bool incremental = false,
    void Function(int bytesWritten)? onWritten,
  }) => throw UnimplementedError('rotation is tested with FakeRotateWorld');

  @override
  Future<void> saveDocument(
    OpenedPdf source,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) => throw UnimplementedError('compression is tested with FakeRotateWorld');

  @override
  Future<List<String>> pageTexts(OpenedPdf pdf) =>
      throw UnimplementedError('reordering is tested with FakeRotateWorld');

  @override
  Future<PdfFacts> factsOf(OpenedPdf pdf) =>
      throw UnimplementedError('rotation is tested with FakeRotateWorld');

  @override
  Future<int> countPages(File file) async =>
      _partPages[file.path] ?? reportedPages ?? _expected;
}

/// A device that has what the test says.
class FakeResources implements DeviceResources {
  FakeResources({
    this.freeBytes = 1 << 40,
    this.availableMemoryBytes = 1 << 40,
    this.thresholdBytes = 0,
    this.lowMemory = false,
  });

  int freeBytes;
  int availableMemoryBytes;
  int thresholdBytes;
  bool lowMemory;
  Object? failWith;
  final List<String> paths = [];

  @override
  Future<ResourceSnapshot> read(String path) async {
    paths.add(path);
    final error = failWith;
    if (error != null) throw error;
    return ResourceSnapshot(
      freeBytes: freeBytes,
      availableMemoryBytes: availableMemoryBytes,
      memoryThresholdBytes: thresholdBytes,
      lowMemory: lowMemory,
    );
  }
}

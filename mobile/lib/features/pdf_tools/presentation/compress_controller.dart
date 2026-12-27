import 'dart:async';
import 'dart:io';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// Why Compress is off.
enum CompressBlock {
  /// Nothing: Compress can be pressed.
  none,

  /// The file is not read yet.
  notReady,

  /// The name cannot be used.
  badName,

  /// The free space and the memory are being read.
  checking,

  /// The file is bigger than the tool takes.
  tooLarge,

  /// Not enough free space for this file.
  notEnoughSpace,

  /// Not enough available memory for this file.
  notEnoughMemory,

  /// The phone could not be asked what it has.
  resourcesUnknown,
}

/// What the compress screen knows before it runs: the file (how many pages, if
/// it is protected or signed), the level chosen, the name of the new file and
/// whether the phone has what the file needs (the check the tool makes again,
/// so the screen can say why Compress is off before it is pressed).
///
/// The file is opened here only to read those things and is let go of at once:
/// the tool opens it again, so the memory of a compression is that of one
/// document. **A protected file is not taken:** the controller stops at once
/// ([isProtected], phase [RotatePhase.failed]) and asks for no password. The
/// phases are those of [RotateController]. Nothing here writes a file.
class CompressController extends ChangeNotifier {
  CompressController({
    required this.document,
    required this.file,
    required this.opener,
    required this.resources,
    required this.resourcePath,
    required this.signatures,
  }) : _name = ExportName.suggest('${document.title} - Compressed');

  /// Whether [document] can be used: a PDF that has a file.
  static bool isUsable(Document document) =>
      document.kind == DocumentKind.pdf && !document.isScanWithoutPdf;

  final Document document;
  final File file;
  final PdfOpener opener;
  final DeviceResources resources;

  /// A path on the volume of the library, for the free space.
  final String resourcePath;
  final PdfSignatureDetector signatures;

  RotatePhase _phase = RotatePhase.opening;
  PdfOpenErrorCode? _failure;
  int _attempt = 0;
  int _pageCount = 0;
  bool? _signed;
  CompressLevel _level = CompressLevel.balanced;
  String _name;
  MergeResourceVerdict? _verdict;
  bool _resourcesFailed = false;
  bool _checking = false;
  int _check = 0;
  bool _disposed = false;

  RotatePhase get phase => _phase;
  PdfOpenErrorCode? get failure => _failure;

  /// The file is protected, so it cannot be compressed.
  bool get isProtected =>
      _phase == RotatePhase.failed &&
      (_failure == PdfOpenErrorCode.passwordRequired ||
          _failure == PdfOpenErrorCode.wrongPassword);

  int get pageCount => _pageCount;

  /// Whether the file carries a digital signature; null until it was read.
  bool? get signed => _signed;

  CompressLevel get level => _level;
  String get name => _name;
  String get title => ExportName.clean(_name);
  ExportNameProblem? get nameProblem => ExportName.problemOf(_name);
  MergeResourceVerdict? get verdict => _verdict;

  /// The size of the file now (what the screen shows as "before").
  int get sizeBytes => document.sizeBytes;

  CompressBlock get block {
    if (_phase != RotatePhase.ready || _signed == null) {
      return CompressBlock.notReady;
    }
    if (CompressResourceCheck.tooLarge(sizeBytes)) {
      return CompressBlock.tooLarge;
    }
    if (nameProblem != null) return CompressBlock.badName;
    if (_checking) return CompressBlock.checking;
    if (_resourcesFailed) return CompressBlock.resourcesUnknown;
    final verdict = _verdict;
    if (verdict == null) return CompressBlock.checking;
    return switch (verdict.kind) {
      MergeResourceVerdictKind.ok => CompressBlock.none,
      MergeResourceVerdictKind.notEnoughSpace => CompressBlock.notEnoughSpace,
      MergeResourceVerdictKind.notEnoughMemory => CompressBlock.notEnoughMemory,
    };
  }

  bool get canCompress => block == CompressBlock.none;

  // Reading the file.

  Future<void> open() => _open();

  /// Reads the file again after a failure.
  Future<void> retry() {
    if (_phase != RotatePhase.failed) return Future.value();
    return _open();
  }

  Future<void> _open() async {
    final attempt = ++_attempt;
    _phase = RotatePhase.opening;
    _failure = null;
    _notify();
    final OpenedPdf opened;
    try {
      opened = await opener.open(file.path);
    } on PdfOpenException catch (e) {
      if (_disposed || attempt != _attempt) return;
      _failure = e.code;
      _phase = RotatePhase.failed;
      _notify();
      return;
    } catch (_) {
      if (_disposed || attempt != _attempt) return;
      _failure = PdfOpenErrorCode.damaged;
      _phase = RotatePhase.failed;
      _notify();
      return;
    }
    final pages = opened.pageCount;
    // Let go of it at once: the tool opens it again.
    opened.dispose();
    if (_disposed || attempt != _attempt) return;
    try {
      _signed ??= await signatures.isSigned(file);
    } catch (_) {
      if (_disposed || attempt != _attempt) return;
      _failure = PdfOpenErrorCode.unreadable;
      _phase = RotatePhase.failed;
      _notify();
      return;
    }
    if (_disposed || attempt != _attempt) return;
    _pageCount = pages;
    _phase = RotatePhase.ready;
    _notify();
    unawaited(refreshResources());
  }

  // The choices.

  void setLevel(CompressLevel value) {
    if (value == _level) return;
    _level = value;
    notifyListeners();
  }

  /// The person typed a name: it is theirs from now on.
  void setName(String value) {
    _name = value;
    _notify();
  }

  // The resources.

  /// Reads the free space and the memory again and judges the file.
  Future<void> refreshResources() async {
    final run = ++_check;
    _checking = true;
    _notify();
    try {
      final snapshot = await resources.read(resourcePath);
      if (run != _check) return;
      _verdict = CompressResourceCheck.evaluate(document.sizeBytes, snapshot);
      _resourcesFailed = false;
    } catch (_) {
      if (run != _check) return;
      _verdict = null;
      _resourcesFailed = true;
    }
    _checking = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:material_ui/material_ui.dart';

/// A document record that needs no storage: for the lists of a merge.
Document makeDoc(
  String title, {
  int size = 1024 * 1024,
  DocumentKind kind = DocumentKind.pdf,
  DocumentSource source = DocumentSource.import,
  int? pages,
}) {
  final id = DocumentId.generate();
  return Document(
    id: id,
    title: title,
    originalFileName: '$title.pdf',
    kind: kind,
    mimeType: 'application/pdf',
    source: source,
    sizeBytes: size,
    relativePath: AppStorage.generatedPdfPath(id),
    createdAt: DateTime.utc(2026, 12, 10),
    updatedAt: DateTime.utc(2026, 12, 10),
    pageCount: pages,
  );
}

/// A run controller the test drives by hand: the state a screen reads, and a
/// record of what the screen asked.
class FakeRunController extends ChangeNotifier implements ToolRunController {
  ToolPhase _phase = ToolPhase.idle;
  ToolProgress? _progress;
  ToolResult? _result;
  ToolErrorCode? _error;
  int? _errorInput;
  int? _errorNeeded;
  int? _errorAvailable;
  ToolNotice? _notice;
  ToolPasswordRequest? _passwordRequest;
  ToolConfirmRequest? _confirmRequest;

  PdfToolOperation? startedWith;
  List<String> startedIds = const [];
  int retries = 0;
  int cancels = 0;
  int backs = 0;
  final List<String?> passwords = [];
  final List<bool> confirms = [];

  void set({
    ToolPhase? phase,
    ToolProgress? progress,
    ToolResult? result,
    ToolErrorCode? error,
    int? errorInput,
    int? errorNeeded,
    int? errorAvailable,
    ToolNotice? notice,
    ToolPasswordRequest? passwordRequest,
    ToolConfirmRequest? confirmRequest,
    bool clearRequests = false,
  }) {
    if (phase != null) _phase = phase;
    _progress = progress ?? _progress;
    _result = result ?? _result;
    _error = error ?? _error;
    _errorInput = errorInput ?? _errorInput;
    _errorNeeded = errorNeeded ?? _errorNeeded;
    _errorAvailable = errorAvailable ?? _errorAvailable;
    _notice = notice ?? _notice;
    if (clearRequests) {
      _passwordRequest = null;
      _confirmRequest = null;
    }
    _passwordRequest = passwordRequest ?? _passwordRequest;
    _confirmRequest = confirmRequest ?? _confirmRequest;
    notifyListeners();
  }

  bool _discarded = false;
  int discards = 0;
  int restores = 0;
  Object? discardFailure;

  @override
  bool get resultDiscarded => _discarded;

  @override
  Future<void> discardResult() async {
    discards++;
    final error = discardFailure;
    if (error != null) throw error;
    _discarded = true;
    notifyListeners();
  }

  @override
  Future<void> restoreResult() async {
    restores++;
    _discarded = false;
    notifyListeners();
  }

  @override
  PdfToolRunner get runner => throw UnimplementedError();

  @override
  ToolPhase get phase => _phase;

  @override
  ToolProgress? get progress => _progress;

  @override
  ToolResult? get result => _result;

  @override
  ToolErrorCode? get error => _error;

  @override
  int? get errorInput => _errorInput;

  @override
  int? get errorNeeded => _errorNeeded;

  @override
  int? get errorAvailable => _errorAvailable;

  @override
  ToolNotice? get notice => _notice;

  @override
  ToolPasswordRequest? get passwordRequest => _passwordRequest;

  @override
  ToolConfirmRequest? get confirmRequest => _confirmRequest;

  @override
  void clearNotice() => _notice = null;

  @override
  Future<void> start(PdfToolOperation operation, List<String> documentIds) {
    startedWith = operation;
    startedIds = documentIds;
    _phase = ToolPhase.running;
    notifyListeners();
    return Future.value();
  }

  @override
  Future<void> retry() {
    retries++;
    return Future.value();
  }

  @override
  void backToOptions() {
    backs++;
    _phase = ToolPhase.idle;
    _error = null;
    notifyListeners();
  }

  @override
  void cancel() {
    cancels++;
    _phase = ToolPhase.idle;
    _notice = ToolNotice.cancelled;
    notifyListeners();
  }

  @override
  void submitPassword(String password) {
    passwords.add(password);
    _passwordRequest = null;
    notifyListeners();
  }

  @override
  void cancelPassword() {
    passwords.add(null);
    _passwordRequest = null;
    notifyListeners();
  }

  @override
  void answerConfirm(bool yes) {
    confirms.add(yes);
    _confirmRequest = null;
    notifyListeners();
  }
}

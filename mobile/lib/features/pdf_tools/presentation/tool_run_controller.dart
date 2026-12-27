import 'dart:async';

import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:material_ui/material_ui.dart';

/// Where a tool run is.
enum ToolPhase { idle, running, done, failed }

/// A password the running tool is waiting for.
class ToolPasswordRequest {
  const ToolPasswordRequest({required this.title, required this.wrong});

  /// The title of the protected document.
  final String title;

  /// Whether the last password tried was wrong.
  final bool wrong;
}

/// A question the running tool waits for the person to answer.
class ToolConfirmRequest {
  const ToolConfirmRequest(this.kind, {this.bytes});

  final ToolConfirmKind kind;

  /// For [ToolConfirmKind.largeResult]: how much the outputs would weigh.
  final int? bytes;
}

/// A one-off message for a snackbar.
enum ToolNotice { cancelled }

/// The state of a screen that runs a PDF tool: progress, Cancel, the result or
/// the error with Retry, and the password question. Every tool screen uses it.
///
/// Cancel gives the screen back at once: the run is told to stop and the screen
/// returns to its options while the work in hand finishes in the background; the
/// next run waits for that to end, so two never overlap. A password is passed
/// from the person to the tool and kept nowhere.
class ToolRunController extends ChangeNotifier {
  ToolRunController({required this.runner});

  final PdfToolRunner runner;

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
  bool _discarded = false;

  PdfToolOperation? _operation;
  List<String> _ids = const [];

  CancelToken? _token;
  Completer<String?>? _passwordAnswer;
  Completer<bool>? _confirmAnswer;
  int _run = 0;
  Future<void> _previous = Future.value();
  bool _disposed = false;

  ToolPhase get phase => _phase;
  ToolProgress? get progress => _progress;
  ToolResult? get result => _result;
  ToolErrorCode? get error => _error;

  /// The document (0-based) the error is about, when there is one.
  int? get errorInput => _errorInput;

  /// For a "not enough space or memory" error: the bytes needed and the bytes
  /// there are.
  int? get errorNeeded => _errorNeeded;
  int? get errorAvailable => _errorAvailable;
  ToolNotice? get notice => _notice;

  /// Set while the tool waits for a password.
  ToolPasswordRequest? get passwordRequest => _passwordRequest;

  /// Set while the tool waits for a yes or no.
  ToolConfirmRequest? get confirmRequest => _confirmRequest;

  /// Whether the outputs of the last run were taken out of the library by
  /// [discardResult] and not yet brought back.
  bool get resultDiscarded => _discarded;

  /// Moves all the outputs of the finished run to the trash, all or none. The
  /// inputs are not touched. Throws if the library cannot do it, and then
  /// nothing was moved.
  Future<void> discardResult() async {
    final result = _result;
    if (result == null || _discarded) return;
    await runner.discard(result.documents);
    _discarded = true;
    if (!_disposed) notifyListeners();
  }

  /// Brings all the outputs back (Undo of [discardResult]).
  Future<void> restoreResult() async {
    final result = _result;
    if (result == null || !_discarded) return;
    await runner.restore(result.documents);
    _discarded = false;
    if (!_disposed) notifyListeners();
  }

  void clearNotice() => _notice = null;

  /// Runs [operation] on the documents [documentIds].
  Future<void> start(PdfToolOperation operation, List<String> documentIds) {
    _operation = operation;
    _ids = List.unmodifiable(documentIds);
    return _start();
  }

  /// Runs the same tool on the same documents again.
  Future<void> retry() => _operation == null ? Future.value() : _start();

  /// Back to the options after a result or an error.
  void backToOptions() {
    if (_phase == ToolPhase.running) return;
    _phase = ToolPhase.idle;
    _result = null;
    _discarded = false;
    _error = null;
    _errorInput = null;
    _errorNeeded = null;
    _errorAvailable = null;
    notifyListeners();
  }

  Future<void> _start() async {
    if (_phase == ToolPhase.running) return;
    final operation = _operation!;
    final ids = _ids;
    final token = CancelToken();
    _token = token;
    final run = ++_run;
    _phase = ToolPhase.running;
    _progress = null;
    _result = null;
    _discarded = false;
    _error = null;
    _errorInput = null;
    _errorNeeded = null;
    _errorAvailable = null;
    notifyListeners();

    final before = _previous;
    final finished = Completer<void>();
    _previous = finished.future;
    try {
      // A cancelled run may still be finishing its page.
      await before;
      if (token.isCancelled) return;
      final result = await runner.run(
        operation,
        ids,
        cancel: token,
        passwordProvider: _ask,
        confirm: _confirm,
        confirmSize: _confirmSize,
        onProgress: (p) {
          if (run != _run || _disposed) return;
          _progress = p;
          notifyListeners();
        },
      );
      if (_disposed) return;
      // It finished although Cancel was pressed at the last moment: what is in
      // the library is what is shown, unless another run has begun.
      if (run != _run && !(run + 1 == _run && _phase == ToolPhase.idle)) {
        return;
      }
      _result = result;
      _phase = ToolPhase.done;
      _notice = null;
    } on ToolCancelled {
      if (run == _run && _phase == ToolPhase.running) {
        _phase = ToolPhase.idle;
        _notice = ToolNotice.cancelled;
      }
    } on ToolException catch (e) {
      if (run == _run) {
        _error = e.code;
        _errorInput = e.inputIndex;
        _errorNeeded = e.needed;
        _errorAvailable = e.available;
        _phase = ToolPhase.failed;
      }
    } catch (_) {
      if (run == _run) {
        _error = ToolErrorCode.unknown;
        _phase = ToolPhase.failed;
      }
    } finally {
      _passwordRequest = null;
      _confirmRequest = null;
      finished.complete();
      if (!_disposed) notifyListeners();
    }
  }

  /// Stops the running tool and gives the screen back at once.
  void cancel() {
    if (_phase != ToolPhase.running) return;
    _token?.cancel();
    _run++;
    _phase = ToolPhase.idle;
    _progress = null;
    _notice = ToolNotice.cancelled;
    _answer(null);
    _confirmAnswerWith(false);
    notifyListeners();
  }

  // The yes or no question.

  Future<bool> _confirm(ToolConfirmKind kind) {
    _confirmAnswerWith(false);
    final answer = Completer<bool>();
    _confirmAnswer = answer;
    _confirmRequest = ToolConfirmRequest(kind);
    notifyListeners();
    return answer.future;
  }

  Future<bool> _confirmSize(int bytes) {
    _confirmAnswerWith(false);
    final answer = Completer<bool>();
    _confirmAnswer = answer;
    _confirmRequest = ToolConfirmRequest(
      ToolConfirmKind.largeResult,
      bytes: bytes,
    );
    notifyListeners();
    return answer.future;
  }

  /// The person answered the question: true goes on, false stops the run.
  void answerConfirm(bool yes) => _confirmAnswerWith(yes);

  void _confirmAnswerWith(bool yes) {
    final answer = _confirmAnswer;
    _confirmAnswer = null;
    if (_confirmRequest != null) {
      _confirmRequest = null;
      if (!_disposed) notifyListeners();
    }
    if (answer != null && !answer.isCompleted) answer.complete(yes);
  }

  // The password question.

  Future<String?> _ask(ToolInput input, {required bool wrong}) {
    _answer(null);
    final answer = Completer<String?>();
    _passwordAnswer = answer;
    _passwordRequest = ToolPasswordRequest(
      title: input.document.title,
      wrong: wrong,
    );
    notifyListeners();
    return answer.future;
  }

  /// The person typed a password. It goes straight to the tool.
  void submitPassword(String password) => _answer(password);

  /// The person gave up the password question: the run stops.
  void cancelPassword() => _answer(null);

  void _answer(String? password) {
    final answer = _passwordAnswer;
    _passwordAnswer = null;
    if (_passwordRequest != null) {
      _passwordRequest = null;
      if (!_disposed) notifyListeners();
    }
    if (answer != null && !answer.isCompleted) answer.complete(password);
  }

  @override
  void dispose() {
    _disposed = true;
    _token?.cancel();
    _answer(null);
    _confirmAnswerWith(false);
    super.dispose();
  }
}

import 'dart:async';

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/assistant/domain/assistant_api.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:flutter/foundation.dart';

/// Where the assistant is.
enum AssistantStage {
  /// No document yet.
  start,

  /// The text of the document is being had (and read, if it is a scan).
  preparing,

  /// The summary is being written.
  summarizing,

  /// The summary is shown and questions can be asked.
  chat,

  /// Preparing or summarizing failed; [AssistantController.problem] says why.
  failed,
}

/// The document assistant (one document at a time): its text, its summary, and
/// the questions about it.
///
/// **Nothing leaves the phone before [grantConsent]**: the screen asks the
/// person, naming the service, and calls it only on a yes. Consent is for the
/// document that is open; a new document asks again.
class AssistantController extends ChangeNotifier {
  AssistantController({
    required this.api,
    required this.texts,
    required this.interfaceLanguage,
    required this.languages,
  });

  final AssistantApi api;
  final DocumentTextProvider texts;

  /// `ar`, `tr` or `en`: the language the answers are asked for by default.
  final String interfaceLanguage;

  /// The languages the pictures of a scan are read in.
  final Set<OcrLanguage> languages;

  Document? _document;
  AssistantStage _stage = AssistantStage.start;
  AssistantProblem? _problem;
  bool _consented = false;
  bool _cancelRequested = false;
  bool _disposed = false;
  int _generation = 0;

  DocumentText? _text;
  String? _summary;
  final List<AssistantMessage> _messages = [];
  bool _asking = false;
  AssistantProblem? _askProblem;

  int _donePages = 0;
  int _totalPages = 0;

  /// Whether the service has its key (null until it was asked).
  bool? serverReady;
  bool serverReachable = true;

  /// Whether the service asks for an access code (known after it was asked).
  bool serverProtected = false;

  /// Whether a request to the service has been waiting for a while: a free host
  /// that was asleep takes up to a minute to wake. The screen says so.
  bool get slowWait => _slowWait;
  bool _slowWait = false;
  Timer? _slowTimer;

  static const Duration _slowAfter = Duration(seconds: 8);

  void _startWaiting() {
    _slowTimer?.cancel();
    _slowWait = false;
    _slowTimer = Timer(_slowAfter, () {
      _slowWait = true;
      _changed();
    });
  }

  void _stopWaiting() {
    _slowTimer?.cancel();
    _slowTimer = null;
    _slowWait = false;
  }

  Document? get document => _document;
  AssistantStage get stage => _stage;
  AssistantProblem? get problem => _problem;
  bool get consented => _consented;
  DocumentText? get documentText => _text;
  String? get summary => _summary;
  List<AssistantMessage> get messages => List.unmodifiable(_messages);
  bool get asking => _asking;
  AssistantProblem? get askProblem => _askProblem;
  int get donePages => _donePages;
  int get totalPages => _totalPages;
  bool get cancelling => _cancelRequested && _stage == AssistantStage.preparing;

  /// Whether the last question failed and can be sent again.
  bool get canRetryAsk =>
      !_asking && _messages.isNotEmpty && _messages.last.failed;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Asks the service how it is, without sending any document.
  Future<void> checkServer() async {
    try {
      final status = await api.status();
      serverReachable = true;
      serverReady = status.configured;
      serverProtected = status.protected;
    } on AssistantException {
      serverReachable = false;
      serverReady = null;
    } catch (_) {
      serverReachable = false;
      serverReady = null;
    }
    _changed();
  }

  /// Makes [document] the one the assistant is about. Nothing is read or sent.
  void selectDocument(Document document) {
    _reset();
    _document = document;
    _changed();
  }

  /// The person agreed to send the text of this document to the service.
  void grantConsent() {
    _consented = true;
  }

  /// Prepares the document and writes its summary. Needs [grantConsent].
  Future<void> begin() async {
    if (_document == null || !_consented) return;
    final generation = ++_generation;
    _problem = null;
    _cancelRequested = false;
    _donePages = 0;
    _totalPages = 0;
    try {
      if (_text == null) {
        _stage = AssistantStage.preparing;
        _changed();
        final text = await texts.load(
          _document!,
          languages: languages,
          onProgress: (done, total) {
            if (generation != _generation) return;
            _donePages = done;
            _totalPages = total;
            _changed();
          },
          isCancelled: () => _cancelRequested || generation != _generation,
        );
        if (generation != _generation) return;
        _text = text;
      }
      _stage = AssistantStage.summarizing;
      _startWaiting();
      _changed();
      final summary = await api.summarize(
        text: _text!.text,
        language: interfaceLanguage,
        title: _document!.title,
      );
      if (generation != _generation) return;
      _stopWaiting();
      _summary = summary;
      _stage = AssistantStage.chat;
    } on DocumentTextCancelled {
      if (generation != _generation) return;
      _reset();
    } on DocumentTextException catch (e) {
      if (generation != _generation) return;
      _fail(e.problem);
    } on AssistantException catch (e) {
      if (generation != _generation) return;
      _fail(e.problem);
    } catch (_) {
      if (generation != _generation) return;
      _fail(AssistantProblem.server);
    }
    _changed();
  }

  void _fail(AssistantProblem problem) {
    _stopWaiting();
    _problem = problem;
    _stage = AssistantStage.failed;
  }

  /// Stops reading the document; the assistant goes back to its start.
  void cancel() {
    if (_stage != AssistantStage.preparing) return;
    _cancelRequested = true;
    _changed();
  }

  /// Asks [question] about the document.
  Future<void> ask(String question) async {
    final q = question.trim();
    if (q.isEmpty || _asking || _stage != AssistantStage.chat) return;
    _messages.add(AssistantMessage(role: AssistantRole.user, text: q));
    await _answer();
  }

  /// Sends the question that failed again.
  Future<void> retryAsk() async {
    if (!canRetryAsk) return;
    _messages[_messages.length - 1] = _messages.last.copyWith(failed: false);
    await _answer();
  }

  Future<void> _answer() async {
    final generation = _generation;
    _asking = true;
    _askProblem = null;
    _startWaiting();
    _changed();
    final question = _messages.last.text;
    final history = [
      for (final m in _messages.take(_messages.length - 1))
        if (!m.failed) m,
    ];
    try {
      final answer = await api.ask(
        text: _text!.text,
        question: question,
        history: history,
        language: interfaceLanguage,
        title: _document?.title,
      );
      if (generation != _generation) return;
      _messages.add(
        AssistantMessage(role: AssistantRole.assistant, text: answer),
      );
    } on AssistantException catch (e) {
      if (generation != _generation) return;
      _failAsk(e.problem);
    } catch (_) {
      if (generation != _generation) return;
      _failAsk(AssistantProblem.server);
    }
    _asking = false;
    _stopWaiting();
    _changed();
  }

  void _failAsk(AssistantProblem problem) {
    _askProblem = problem;
    _messages[_messages.length - 1] = _messages.last.copyWith(failed: true);
  }

  /// Starts the conversation again on the same document: the questions are
  /// gone, the summary stays, and the consent given for this document holds.
  void newChat() {
    if (_stage != AssistantStage.chat) return;
    _generation++;
    _messages.clear();
    _asking = false;
    _askProblem = null;
    _changed();
  }

  /// Forgets the document, its text and the conversation, and the consent.
  void changeDocument() {
    _reset();
    _changed();
  }

  void _reset() {
    _generation++;
    _stopWaiting();
    _document = null;
    _stage = AssistantStage.start;
    _problem = null;
    _consented = false;
    _cancelRequested = false;
    _text = null;
    _summary = null;
    _messages.clear();
    _asking = false;
    _askProblem = null;
    _donePages = 0;
    _totalPages = 0;
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _disposed = true;
    _generation++;
    super.dispose();
  }
}

import 'dart:io';

import 'package:document_app/core/utils/cancel_token.dart';
import 'package:document_app/features/documents/domain/document.dart';

export 'package:document_app/core/utils/cancel_token.dart';

/// Why a PDF tool could not finish. The text for the person comes from this
/// code; [ToolException.detail] is for the log and never holds a password.
enum ToolErrorCode {
  /// No document was given, or fewer or more than the tool takes.
  wrongInputCount,

  /// A document is not there (deleted, in the trash, or its file is gone).
  inputMissing,

  /// A document is not a kind the tool takes.
  inputKind,

  /// A file could not be read as the tool needs.
  inputUnreadable,

  /// A file is protected and no password was given.
  passwordRequired,

  /// A file is protected and the password was wrong.
  wrongPassword,

  /// A file that was to be kept as it is changed while the tool ran.
  inputChanged,

  /// A result failed its check, so nothing was kept.
  outputInvalid,

  /// The storage is full.
  noSpace,

  /// Before the tool started: there is not enough free space for what it
  /// would write. [ToolException.needed] and [ToolException.available] say how
  /// much.
  notEnoughSpace,

  /// Before the tool started: there is not enough available memory for what it
  /// would do. [ToolException.needed] and [ToolException.available] say how
  /// much.
  notEnoughMemory,

  /// The free space and memory of the phone could not be read, so the tool did
  /// not start.
  resourcesUnknown,

  /// A page the person asked for is after the last page of the document.
  /// [ToolException.available] is the number of pages of the document.
  pagesOutOfRange,

  /// The tool would make more outputs than it may. [ToolException.needed] is
  /// how many it would make and [ToolException.available] how many it may.
  tooManyOutputs,

  /// Before the tool started: the file is bigger than the tool is made for.
  /// [ToolException.needed] is the size of the file and
  /// [ToolException.available] the largest size the tool takes.
  tooLarge,

  /// The tool finished its work but the result is not worth keeping (compress:
  /// the new file is not noticeably smaller), so nothing was kept.
  nothingSmaller,

  /// A file could not be written.
  writeFailed,

  /// Anything else.
  unknown,
}

/// A failure the screen can say in words and offer Retry for.
class ToolException implements Exception {
  const ToolException(
    this.code, [
    this.detail = '',
    this.inputIndex,
    this.needed,
    this.available,
  ]);

  final ToolErrorCode code;

  /// For [ToolErrorCode.notEnoughSpace] and [ToolErrorCode.notEnoughMemory]:
  /// the bytes the tool needs and the bytes there are.
  final int? needed;
  final int? available;

  /// For the log, not the person; it never holds a password.
  final String detail;

  /// The document (0-based, in the order given) the failure is about.
  final int? inputIndex;

  @override
  String toString() =>
      'ToolException(${code.name}'
      '${inputIndex == null ? '' : ', input $inputIndex'}): $detail';
}

/// A tool that the person stopped. Nothing of it is kept.
class ToolCancelled implements Exception {
  const ToolCancelled();

  @override
  String toString() => 'ToolCancelled';
}

/// What a tool is doing.
enum ToolStage {
  /// Looking at the documents.
  preparing,

  /// The tool's own work, page by page or file by file.
  working,

  /// Checking what was made.
  checking,

  /// Putting the results into the library.
  saving,
}

/// Where a tool is, for a progress bar.
class ToolProgress {
  const ToolProgress({
    required this.stage,
    required this.done,
    required this.total,
    required this.fraction,
    this.indeterminate = false,
  });

  final ToolStage stage;

  /// Units done in this stage (pages, usually) and the units there are.
  final int done;
  final int total;

  /// The whole run, 0 to 1.
  final double fraction;

  /// True while the tool is in a step that cannot say how far it is (the
  /// bar then does not move, and the screen says the work goes on).
  final bool indeterminate;
}

/// A document a tool reads, with its file. The file is only ever read.
class ToolInput {
  const ToolInput({required this.document, required this.file});

  final Document document;
  final File file;
}

/// A file a tool made, in the work folder, before it is checked and kept.
class ToolOutputFile {
  const ToolOutputFile({
    required this.file,
    required this.title,
    this.pageCount,
  });

  /// A PDF in the run's work folder.
  final File file;

  /// What the new document is called (made unique when it is kept).
  final String title;

  /// How many pages it has, when the tool knows; a check can compare it with
  /// what the file really holds.
  final int? pageCount;
}

/// Asks the person for the password of a protected input. Returns it, or null
/// if the person gave up. [wrong] is true when the last one did not work.
typedef ToolPasswordProvider = Future<String?> Function(
  ToolInput input, {
  required bool wrong,
});

/// Asks the person a yes or no question while a tool runs; true means go on.
/// [ToolConfirmKind] says which question.
typedef ToolConfirmation = Future<bool> Function(ToolConfirmKind kind);

/// Asks the person whether a run may go on although its outputs will weigh
/// [projectedBytes] in all; true means go on.
typedef ToolSizeConfirmation = Future<bool> Function(int projectedBytes);

/// The questions a tool may ask besides a password.
enum ToolConfirmKind {
  /// The result will not be protected although an input was.
  unprotectedResult,

  /// The input carries a digital signature: the result will not be the signed
  /// document, and no signature of it counts as valid.
  signedDocument,

  /// The outputs will be far larger than the input (pages that share a picture
  /// or a font each carry a copy); the size is in the request.
  largeResult,
}

/// What a tool is given while it runs.
abstract interface class ToolContext {
  /// The documents, in the order given.
  List<ToolInput> get inputs;

  /// An empty folder for the tool's results. It is removed when the run ends.
  Directory get workDirectory;

  /// The token to look at between pages and chunks.
  CancelToken get cancel;

  /// Throws [ToolCancelled] if the person stopped the run.
  void throwIfCancelled();

  /// Reports [done] of [total] units of work. [indeterminate] says that the
  /// step in hand cannot show its progress.
  void report(int done, int total, {bool indeterminate = false});

  /// A new file in [workDirectory].
  File newFile(String name);

  /// Asks for the password of input [index]; throws [ToolCancelled] if the
  /// person gives up. The runner never stores or logs what comes back; the tool
  /// uses it and lets it go.
  Future<String> requestPassword(int index, {bool wrong = false});

  /// Asks the person whether the result may be an unprotected PDF (an input
  /// was protected). Throws [ToolCancelled] if the answer is no, and
  /// [ToolException] with [ToolErrorCode.unknown] if there is no way to ask.
  Future<void> confirmUnprotectedResult();

  /// Asks the person to agree that the result of the run is not the signed
  /// document its input is. Throws [ToolCancelled] if the answer is no.
  Future<void> confirmSignedDocument();

  /// Asks the person whether the run may go on although the outputs will weigh
  /// about [projectedBytes] in all. Throws [ToolCancelled] if the answer is no,
  /// and [ToolException] with [ToolErrorCode.unknown] if there is no way to ask.
  Future<void> confirmLargeResult(int projectedBytes);
}

/// One PDF tool: it reads documents, writes new PDFs into the work folder and
/// says what they are. It never changes an input and never writes outside the
/// folder; the runner checks the results and keeps them all or none.
abstract interface class PdfToolOperation {
  /// A short stable name, for logs.
  String get id;

  /// How many documents it takes: at least [minInputs], and at most
  /// [maxInputs] (null: any number).
  int get minInputs;
  int? get maxInputs;

  /// The kinds of document it takes.
  Set<DocumentKind> get inputKinds;

  Future<List<ToolOutputFile>> run(ToolContext context);
}

/// A finished run.
class ToolResult {
  const ToolResult({required this.documents});

  /// The documents that were made, in the order the tool made them.
  final List<Document> documents;
}

/// Checks a result before it is kept.
abstract interface class ToolOutputValidator {
  /// Throws [ToolException] with [ToolErrorCode.outputInvalid] if [output] is
  /// not a PDF as it should be.
  Future<void> validate(ToolOutputFile output);
}

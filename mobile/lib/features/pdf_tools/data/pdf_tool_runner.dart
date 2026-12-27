import 'dart:io';

import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/data/pdf_structure_validator.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/domain/tool_naming.dart';

/// Runs a [PdfToolOperation] on documents of the library: the one way every PDF
/// tool (merge, split, reorder, extract, compress, PDF to images) is run, so that
/// all of them keep the same promises.
///
/// - **Inputs are only read.** Each is looked up, must be a kind the tool takes
///   and have its file; its size and time are noted, and a tool that changed one
///   fails the run (version 1.0 never changes or replaces a document).
/// - **The tool writes into an empty work folder** under `exports/` (on the same
///   storage as the library, so a rename is atomic) and nowhere else.
/// - **Every result is checked**, then **all results are kept or none**: the
///   files are moved into place and the new documents recorded in one database
///   transaction, with the files removed again if anything fails. A failure, a
///   cancel or a crash before the end leaves no document and no partial file.
/// - **Progress and cancellation** are the tool's to honour through
///   [ToolContext]; the runner checks the token before it starts to keep.
/// - **Passwords** are asked for through the caller's provider, handed to the
///   tool and never stored or logged here.
///
/// One run at a time: a second call while one is running is a programming error
/// (the controller makes the next one wait).
class PdfToolRunner {
  PdfToolRunner({
    required this.storage,
    this.validator = const PdfStructureValidator(),
    String Function()? newId,
  }) : _newId = newId ?? DocumentId.generate;

  final DocumentStorage storage;
  final ToolOutputValidator validator;
  final String Function() _newId;

  bool _busy = false;

  /// Whether a run is going.
  bool get isBusy => _busy;

  // How much of the bar each stage takes.
  static const double _preparingEnds = 0.05;
  static const double _workingEnds = 0.85;
  static const double _checkingEnds = 0.92;

  /// Runs [operation] on the documents [documentIds] (in this order). Throws
  /// [ToolCancelled] if [cancel] was used or the person gave up a password
  /// prompt, or a [ToolException]. On any throw nothing was kept.
  Future<ToolResult> run(
    PdfToolOperation operation,
    List<String> documentIds, {
    ToolPasswordProvider? passwordProvider,
    ToolConfirmation? confirm,
    ToolSizeConfirmation? confirmSize,
    void Function(ToolProgress progress)? onProgress,
    CancelToken? cancel,
  }) async {
    if (_busy) throw StateError('a PDF tool is already running');
    _busy = true;
    final token = cancel ?? CancelToken();
    final work = Directory(
      '${storage.storage.exportsDirectory.path}/${_newId()}',
    );
    final movedFolders = <String>[];
    var kept = false;
    var lastFraction = 0.0;

    void say(
      ToolStage stage,
      int done,
      int total,
      double fraction, {
      bool indeterminate = false,
    }) {
      if (fraction < lastFraction) fraction = lastFraction;
      lastFraction = fraction;
      onProgress?.call(
        ToolProgress(
          stage: stage,
          done: done,
          total: total,
          fraction: fraction,
          indeterminate: indeterminate,
        ),
      );
    }

    void throwIfCancelled() {
      if (token.isCancelled) throw const ToolCancelled();
    }

    try {
      say(ToolStage.preparing, 0, documentIds.length, 0);
      final inputs = await _inputsOf(operation, documentIds);
      final before = [for (final input in inputs) await _Stamp.of(input.file)];
      throwIfCancelled();

      await work.create(recursive: true);
      final context = _Context(
        inputs: inputs,
        workDirectory: work,
        cancel: token,
        passwordProvider: passwordProvider,
        confirm: confirm,
        confirmSize: confirmSize,
        onReport: (done, total, indeterminate) => say(
          ToolStage.working,
          done,
          total,
          _preparingEnds +
              (_workingEnds - _preparingEnds) *
                  (total <= 0 ? 1 : (done / total).clamp(0.0, 1.0)),
          indeterminate: indeterminate,
        ),
      );
      say(ToolStage.working, 0, 0, _preparingEnds);
      final outputs = await operation.run(context);
      throwIfCancelled();
      if (outputs.isEmpty) {
        throw const ToolException(ToolErrorCode.outputInvalid, 'no result');
      }

      // Check what was made, and that nothing that must stay was touched.
      for (var i = 0; i < outputs.length; i++) {
        throwIfCancelled();
        final output = outputs[i];
        if (!_isInside(output.file, work)) {
          throw ToolException(
            ToolErrorCode.outputInvalid,
            'result $i is outside the work folder',
          );
        }
        await validator.validate(output);
        say(
          ToolStage.checking,
          i + 1,
          outputs.length,
          _workingEnds +
              (_checkingEnds - _workingEnds) * (i + 1) / outputs.length,
        );
      }
      for (var i = 0; i < inputs.length; i++) {
        if (!(await _Stamp.of(inputs[i].file)).sameAs(before[i])) {
          throw ToolException(
            ToolErrorCode.inputChanged,
            'input $i changed during the run',
            i,
          );
        }
      }

      // Keep: the last point where the person can still stop it.
      throwIfCancelled();
      say(ToolStage.saving, 0, outputs.length, _checkingEnds);
      final documents = await _keep(outputs, movedFolders);
      kept = true;
      say(ToolStage.saving, outputs.length, outputs.length, 1);
      return ToolResult(documents: documents);
    } on ToolCancelled {
      rethrow;
    } on ToolException {
      rethrow;
    } on PdfException catch (e) {
      throw ToolException(switch (e.code) {
        PdfErrorCode.noSpace => ToolErrorCode.noSpace,
        PdfErrorCode.unreadableImage ||
        PdfErrorCode.unsupportedImage => ToolErrorCode.inputUnreadable,
        _ => ToolErrorCode.writeFailed,
      }, e.code.name);
    } on FileSystemException catch (e) {
      throw ToolException(
        _storageFull(e) ? ToolErrorCode.noSpace : ToolErrorCode.writeFailed,
        '${e.message} (${e.path ?? ''})',
      );
    } catch (e) {
      throw ToolException(ToolErrorCode.unknown, '${e.runtimeType}');
    } finally {
      if (!kept) {
        for (final folder in movedFolders) {
          try {
            await storage.storage.deleteDirectory(folder);
          } catch (_) {
            // Left over, and not in the library: cleared by the start-up pass.
          }
        }
      }
      await _delete(work);
      _busy = false;
    }
  }

  // The inputs.

  Future<List<ToolInput>> _inputsOf(
    PdfToolOperation operation,
    List<String> ids,
  ) async {
    final max = operation.maxInputs;
    if (ids.length < operation.minInputs || (max != null && ids.length > max)) {
      throw ToolException(
        ToolErrorCode.wrongInputCount,
        '${operation.id} takes ${operation.minInputs}'
        '${max == null ? ' or more' : ' to $max'}, got ${ids.length}',
      );
    }
    final inputs = <ToolInput>[];
    for (var i = 0; i < ids.length; i++) {
      final document = await storage.documents.get(ids[i]);
      if (document == null) {
        throw ToolException(ToolErrorCode.inputMissing, 'no such document', i);
      }
      if (!operation.inputKinds.contains(document.kind)) {
        throw ToolException(
          ToolErrorCode.inputKind,
          'a ${document.kind.name} document',
          i,
        );
      }
      if (!storage.storage.exists(document.relativePath)) {
        throw ToolException(ToolErrorCode.inputMissing, 'no file', i);
      }
      inputs.add(
        ToolInput(
          document: document,
          file: storage.storage.resolve(document.relativePath),
        ),
      );
    }
    return inputs;
  }

  // Keeping the results.

  Future<List<Document>> _keep(
    List<ToolOutputFile> outputs,
    List<String> movedFolders,
  ) async {
    final taken = {for (final d in await storage.documents.list()) d.title};
    final now = DateTime.now().toUtc();
    final made = <Document>[];
    for (var index = 0; index < outputs.length; index++) {
      final output = outputs[index];
      // The first output is the newest, so that a list that shows the newest
      // first shows the outputs in the order they were made.
      final stamp = now.add(Duration(milliseconds: outputs.length - 1 - index));
      final id = _newId();
      final title = ToolNaming.uniqueTitle(
        ExportName.suggest(output.title),
        taken,
      );
      taken.add(title);
      final relative = AppStorage.generatedPdfPath(id);
      final target = storage.storage.resolve(relative);
      await target.parent.create(recursive: true);
      movedFolders.add('pages/$id');
      await output.file.rename(target.path);
      made.add(
        Document(
          id: id,
          title: title,
          originalFileName: '$title.pdf',
          kind: DocumentKind.pdf,
          mimeType: 'application/pdf',
          source: DocumentSource.generated,
          sizeBytes: await target.length(),
          pageCount: output.pageCount,
          relativePath: relative,
          createdAt: stamp,
          updatedAt: stamp,
        ),
      );
    }
    // All the records or none.
    await storage.database.transaction(() async {
      for (final document in made) {
        await storage.documents.create(document);
      }
    });
    return [
      for (final document in made)
        (await storage.documents.get(document.id)) ?? document,
    ];
  }

  // Taking the outputs of a run out of the library and bringing them back: the
  // soft delete and the restore of the library, for all of them in one
  // transaction. The files stay where they are (the trash cannot be emptied
  // yet), and the inputs are not touched.

  /// Moves [documents] to the trash, all or none.
  Future<void> discard(List<Document> documents) =>
      storage.database.transaction(() async {
        for (final document in documents) {
          await storage.documents.softDelete(document.id);
        }
      });

  /// Brings [documents] back from the trash, all or none.
  Future<void> restore(List<Document> documents) =>
      storage.database.transaction(() async {
        for (final document in documents) {
          await storage.documents.restore(document.id);
        }
      });

  // Helpers.

  static bool _isInside(File file, Directory folder) {
    final path = file.absolute.path.replaceAll('\\', '/');
    final root = '${folder.absolute.path.replaceAll('\\', '/')}/';
    return Platform.isWindows
        ? path.toLowerCase().startsWith(root.toLowerCase())
        : path.startsWith(root);
  }

  static bool _storageFull(FileSystemException e) =>
      const {28, 122, 39, 112}.contains(e.osError?.errorCode);

  static Future<void> _delete(Directory directory) async {
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
    } catch (_) {
      // A folder left in exports/ is cleared at the next start.
    }
  }
}

/// The size and time of a file, to see that it was not touched.
class _Stamp {
  const _Stamp(this.length, this.modified);

  final int length;
  final DateTime modified;

  static Future<_Stamp> of(File file) async {
    final stat = await file.stat();
    return _Stamp(stat.size, stat.modified);
  }

  bool sameAs(_Stamp other) =>
      length == other.length && modified == other.modified;
}

class _Context implements ToolContext {
  _Context({
    required this.inputs,
    required this.workDirectory,
    required this.cancel,
    required this.passwordProvider,
    required this.confirm,
    required this.confirmSize,
    required this.onReport,
  });

  @override
  final List<ToolInput> inputs;

  @override
  final Directory workDirectory;

  @override
  final CancelToken cancel;

  final ToolPasswordProvider? passwordProvider;
  final ToolConfirmation? confirm;
  final ToolSizeConfirmation? confirmSize;
  final void Function(int done, int total, bool indeterminate) onReport;

  @override
  void throwIfCancelled() {
    if (cancel.isCancelled) throw const ToolCancelled();
  }

  @override
  void report(int done, int total, {bool indeterminate = false}) =>
      onReport(done, total, indeterminate);

  @override
  File newFile(String name) {
    if (name.contains('/') || name.contains('\\') || name.startsWith('.')) {
      throw ArgumentError.value(name, 'name', 'must be a plain file name');
    }
    return File('${workDirectory.path}/$name');
  }

  @override
  Future<String> requestPassword(int index, {bool wrong = false}) async {
    final provider = passwordProvider;
    if (provider == null) {
      throw ToolException(
        ToolErrorCode.passwordRequired,
        'a protected file and no way to ask',
        index,
      );
    }
    final password = await provider(inputs[index], wrong: wrong);
    if (password == null) throw const ToolCancelled();
    return password;
  }

  @override
  Future<void> confirmUnprotectedResult() async {
    final ask = confirm;
    if (ask == null) {
      throw const ToolException(
        ToolErrorCode.unknown,
        'a confirmation is needed and there is no way to ask',
      );
    }
    if (!await ask(ToolConfirmKind.unprotectedResult)) {
      throw const ToolCancelled();
    }
  }

  @override
  Future<void> confirmSignedDocument() async {
    final ask = confirm;
    if (ask == null) {
      throw const ToolException(
        ToolErrorCode.unknown,
        'a confirmation is needed and there is no way to ask',
      );
    }
    if (!await ask(ToolConfirmKind.signedDocument)) {
      throw const ToolCancelled();
    }
  }

  @override
  Future<void> confirmLargeResult(int projectedBytes) async {
    final ask = confirmSize;
    if (ask == null) {
      throw const ToolException(
        ToolErrorCode.unknown,
        'a confirmation is needed and there is no way to ask',
      );
    }
    if (!await ask(projectedBytes)) throw const ToolCancelled();
  }
}

import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:flutter/foundation.dart';

enum LibraryStatus {
  /// The storage is being opened.
  opening,

  /// The storage is open and [DocumentLibrary.storage] can be used.
  ready,

  /// The storage could not be opened; [DocumentLibrary.retry] tries again.
  failed,
}

/// The document storage of the app, as it is being opened: the one object the
/// screens listen to, so that opening the database never delays the first
/// frame and a failure becomes a state they can show, not a crash.
///
/// The app makes one at start-up and passes it down; tests make one that is
/// already [ready].
class DocumentLibrary extends ChangeNotifier {
  /// A library that opens its storage with [open] when [start] is called.
  DocumentLibrary(this._open);

  /// A library that is already open, for tests.
  DocumentLibrary.ready(DocumentStorage storage)
    : _open = (() async => storage),
      _storage = storage,
      _status = LibraryStatus.ready;

  /// A library that never opens, for places that have no storage (tools).
  DocumentLibrary.unavailable()
    : _open = (() => Future.error(StateError('No document storage.'))),
      _status = LibraryStatus.failed;

  final Future<DocumentStorage> Function() _open;
  DocumentStorage? _storage;
  LibraryStatus _status = LibraryStatus.opening;
  Object? _error;
  Future<void>? _opening;

  LibraryStatus get status => _status;

  /// Why the last attempt to open failed, or null.
  Object? get error => _error;

  /// The open storage; null until the library is [LibraryStatus.ready].
  DocumentStorage? get storage => _storage;

  /// Starts opening the storage. Safe to call again: it does nothing while an
  /// opening is under way or after it succeeded.
  Future<void> start() {
    if (_status == LibraryStatus.ready) return Future.value();
    return _opening ??= _run();
  }

  /// Tries again after a failure.
  Future<void> retry() {
    if (_status == LibraryStatus.ready || _opening != null) {
      return _opening ?? Future.value();
    }
    _status = LibraryStatus.opening;
    _error = null;
    notifyListeners();
    return _opening = _run();
  }

  Future<void> _run() async {
    try {
      _storage = await _open();
      _status = LibraryStatus.ready;
      _error = null;
    } catch (error) {
      _status = LibraryStatus.failed;
      _error = error;
    } finally {
      _opening = null;
    }
    notifyListeners();
  }
}

import 'dart:io';

import 'package:document_app/features/documents/data/trash_service.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:flutter/foundation.dart';

enum TrashStatus { loading, ready, failed }

/// What the trash screen shows and does (roadmap P10-T4): the documents that
/// were deleted, bringing one back, deleting one or all for good. It asks
/// [TrashService]; it never touches a file or the database itself.
class TrashController extends ChangeNotifier {
  TrashController({
    required this.trash,
    required this.fileOf,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TrashService trash;

  /// The stored picture of an image document, for its thumbnail, or null.
  final File? Function(Document document) fileOf;
  final DateTime Function() _clock;

  TrashStatus _status = TrashStatus.loading;
  List<TrashedDocument> _items = const [];
  bool _busy = false;
  bool _disposed = false;

  TrashStatus get status => _status;
  List<TrashedDocument> get items => _items;

  /// Whether an action is under way (the buttons wait for it).
  bool get busy => _busy;

  DateTime get now => _clock();

  /// Reads the trash again.
  Future<void> load() async {
    try {
      final items = await trash.list();
      if (_disposed) return;
      _items = items;
      _status = TrashStatus.ready;
    } catch (_) {
      if (_disposed) return;
      _status = TrashStatus.failed;
    }
    notifyListeners();
  }

  /// Brings a document back. False if it could not be done.
  Future<bool> restore(String id) => _act(() => trash.restore(id));

  /// Deletes a document for good. False if it could not be done; nothing is
  /// lost then (see [TrashService.deleteForever]).
  Future<bool> deleteForever(String id) => _act(() => trash.deleteForever(id));

  /// Deletes everything in the trash for good.
  Future<TrashEmptyResult?> emptyTrash() async {
    if (_busy) return null;
    _busy = true;
    notifyListeners();
    try {
      return await trash.emptyTrash();
    } catch (_) {
      return const TrashEmptyResult(deleted: 0, failed: 1);
    } finally {
      _busy = false;
      await load();
    }
  }

  Future<bool> _act(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (_) {
      return false;
    } finally {
      _busy = false;
      await load();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

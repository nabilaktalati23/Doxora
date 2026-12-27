import 'dart:io';
import 'dart:math';

/// Where the app keeps its private files: the one directory that everything
/// else lives under.
///
/// This is the only seam to the platform. The app gives it the application
/// documents directory (app-private, never shared storage); a test gives it a
/// temporary directory.
abstract interface class AppDirectories {
  /// The root of the app's private storage. It exists when this completes.
  Future<Directory> root();
}

/// Names and paths of the app-private storage, laid out as roadmap section 8.4:
///
/// ```
/// <root>/
///   doxora.db
///   pages/<documentId>/original/<pageId>.<ext>
///   pages/<documentId>/thumb/<pageId>.jpg
///   exports/
///   trash/
/// ```
///
/// Nothing outside the root is ever read or written through here. A file is
/// named by a path **relative** to the root (what the database stores), so the
/// data survives a change of the root, and [resolve] refuses any path that is
/// not strictly inside it.
class AppStorage {
  AppStorage(this._directories);

  final AppDirectories _directories;
  Directory? _root;

  static const String databaseName = 'doxora.db';
  static const String pagesName = 'pages';
  static const String exportsName = 'exports';
  static const String trashName = 'trash';

  static final RegExp _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );
  static final RegExp _extension = RegExp(r'^[a-z0-9]{1,8}$');
  static final RegExp _windowsDrive = RegExp(r'^[a-zA-Z]:');

  /// Resolves the root and creates the folders of the layout. Safe to call
  /// again: it never touches what is already there.
  Future<Directory> ensureLayout() async {
    final root = await _directories.root();
    _root = root;
    for (final name in [pagesName, exportsName, trashName]) {
      await Directory(_join(root.path, name)).create(recursive: true);
    }
    return root;
  }

  Directory get _requireRoot =>
      _root ??
      (throw StateError('AppStorage.ensureLayout() has not completed.'));

  /// The database file; the database creates it on first use.
  File get databaseFile => File(_join(_requireRoot.path, databaseName));

  Directory get exportsDirectory =>
      Directory(_join(_requireRoot.path, exportsName));

  Directory get trashDirectory =>
      Directory(_join(_requireRoot.path, trashName));

  /// The relative path of a page's untouched picture.
  static String originalPagePath(
    String documentId,
    String pageId,
    String extension,
  ) {
    _checkId(documentId, 'documentId');
    _checkId(pageId, 'pageId');
    _checkExtension(extension);
    return '$pagesName/$documentId/original/$pageId.$extension';
  }

  /// The folder of a document's captures: `pages/<documentId>/original/`. Every
  /// original of a scan is in it, and nothing else is.
  static String originalFolder(String documentId) {
    _checkId(documentId, 'documentId');
    return '$pagesName/$documentId/original/';
  }

  /// The folder of the pictures made from the captures:
  /// `pages/<documentId>/processed/`.
  static String processedFolder(String documentId) {
    _checkId(documentId, 'documentId');
    return '$pagesName/$documentId/processed/';
  }

  /// The relative path of the picture made from a page's original (a JPEG, in
  /// the folder apart from the originals).
  static String processedPagePath(String documentId, String pageId) {
    _checkId(pageId, 'pageId');
    return '${processedFolder(documentId)}$pageId.jpg';
  }

  /// The relative path where the PDF of a scanned document goes when it is
  /// built (roadmap P8-T1). Until then nothing is there.
  static String scanPdfPath(String documentId) {
    _checkId(documentId, 'documentId');
    return '$pagesName/$documentId/document.pdf';
  }

  /// The relative path of the PDF of a document that a tool made
  /// (`pages/<documentId>/document.pdf`). The folder belongs to that document
  /// alone, so removing the document removes it whole.
  static String generatedPdfPath(String documentId) => scanPdfPath(documentId);

  /// The relative path of a page's small preview.
  static String thumbnailPath(String documentId, String pageId) {
    _checkId(documentId, 'documentId');
    _checkId(pageId, 'pageId');
    return '$pagesName/$documentId/thumb/$pageId.jpg';
  }

  /// Whether [path] is a relative path that stays inside the root: not empty,
  /// not absolute (no leading separator, no drive), no `..`, no `.` segment,
  /// no empty segment, no backslash and no NUL.
  static bool isSafeRelativePath(String path) {
    if (path.isEmpty) return false;
    if (path.contains('\\') || path.contains('\u0000')) return false;
    if (path.startsWith('/') || _windowsDrive.hasMatch(path)) return false;
    for (final segment in path.split('/')) {
      if (segment.isEmpty || segment == '.' || segment == '..') return false;
    }
    return true;
  }

  /// The file at [relativePath] under the root.
  ///
  /// Throws [ArgumentError] for a path that is not [isSafeRelativePath].
  File resolve(String relativePath) {
    if (!isSafeRelativePath(relativePath)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'must be a relative path inside the app storage',
      );
    }
    return File(_join(_requireRoot.path, relativePath));
  }

  bool exists(String relativePath) => resolve(relativePath).existsSync();

  Future<int> length(String relativePath) => resolve(relativePath).length();

  /// Writes [bytes] to [relativePath] so that a reader never sees half a file:
  /// the bytes go to a temporary file in the same folder, are flushed, and
  /// replace the target by a rename. Missing folders are created. If anything
  /// fails, the temporary file is removed and the old target (if any) is
  /// untouched.
  Future<void> writeAtomic(String relativePath, List<int> bytes) async {
    await writeAtomicFromStream(relativePath, Stream.value(bytes));
  }

  /// [writeAtomic] for bytes that arrive as a stream (a large file is never
  /// held in memory). Returns the number of bytes written. If the stream
  /// fails half way, nothing is left behind but the folders.
  Future<int> writeAtomicFromStream(
    String relativePath,
    Stream<List<int>> bytes,
  ) async {
    final target = resolve(relativePath);
    await target.parent.create(recursive: true);
    final temp = File('${target.path}.${_randomSuffix()}.tmp');
    var total = 0;
    try {
      final sink = temp.openWrite();
      try {
        await for (final chunk in bytes) {
          sink.add(chunk);
          total += chunk.length;
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      await temp.rename(target.path);
      return total;
    } catch (_) {
      if (temp.existsSync()) await temp.delete();
      rethrow;
    }
  }

  /// Empties `exports/`: what is there is only ever a copy made to be shared,
  /// so anything left by an interrupted share is rubbish. Failures to delete one
  /// item are ignored.
  Future<void> clearExports() async {
    final directory = exportsDirectory;
    if (!directory.existsSync()) return;
    for (final entity in directory.listSync()) {
      try {
        await entity.delete(recursive: true);
      } catch (_) {}
    }
  }

  /// Reads the file at [relativePath] as a stream.
  Stream<List<int>> openRead(String relativePath) =>
      resolve(relativePath).openRead();

  /// Deletes the file at [relativePath]; a file that is not there is not an
  /// error. Returns whether a file was deleted.
  Future<bool> deleteFile(String relativePath) async {
    final file = resolve(relativePath);
    if (!file.existsSync()) return false;
    await file.delete();
    return true;
  }

  /// Moves the folder at [from] to [to] (both relative, on the same volume) by
  /// renaming it, so the move is one step: the folder is either in its old place
  /// or in its new one. Missing parent folders of [to] are made. Returns false
  /// if [from] is not there, and throws if [to] already exists.
  Future<bool> moveDirectory(String from, String to) async {
    final source = Directory(resolve(from).path);
    if (!source.existsSync()) return false;
    final target = Directory(resolve(to).path);
    if (target.existsSync()) {
      throw FileSystemException('the target already exists', target.path);
    }
    await target.parent.create(recursive: true);
    await source.rename(target.path);
    return true;
  }

  /// The folders of `pages/` that are named like a document (a version 4 UUID),
  /// each with the time it was last changed. Anything else in `pages/` is not
  /// listed, so nothing that is not a document's folder is ever treated as one.
  Future<List<({String name, DateTime modified})>> documentFolders() async {
    final directory = Directory(resolve(pagesName).path);
    if (!directory.existsSync()) return const [];
    return [
      for (final entity in directory.listSync())
        if (entity is Directory)
          if (_uuid.hasMatch(
            entity.uri.pathSegments.where((s) => s.isNotEmpty).last,
          ))
            (
              name: entity.uri.pathSegments.where((s) => s.isNotEmpty).last,
              modified: entity.statSync().modified,
            ),
    ];
  }

  /// Deletes the files left by a write that was cut short (`*.tmp`, which both
  /// [writeAtomic] and the picture and PDF writers use) anywhere under `pages/`.
  /// Call it only when nothing is being written (at start-up). Returns how many
  /// were deleted; a file that cannot be deleted is skipped.
  Future<int> deleteTempFiles() async {
    final directory = Directory(resolve(pagesName).path);
    if (!directory.existsSync()) return 0;
    var deleted = 0;
    for (final entity in directory.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.tmp')) {
        try {
          await entity.delete();
          deleted++;
        } catch (_) {}
      }
    }
    return deleted;
  }

  /// The names of what is in `trash/`: the folders of documents that are being
  /// deleted for good (see `TrashService`).
  Future<List<String>> trashEntries() async {
    final directory = trashDirectory;
    if (!directory.existsSync()) return const [];
    return [
      for (final entity in directory.listSync())
        entity.uri.pathSegments.where((s) => s.isNotEmpty).last,
    ];
  }

  /// Deletes the folder at [relativePath] and everything in it; a folder that
  /// is not there is not an error. The root itself can never be named here.
  Future<bool> deleteDirectory(String relativePath) async {
    final directory = Directory(resolve(relativePath).path);
    if (!directory.existsSync()) return false;
    await directory.delete(recursive: true);
    return true;
  }

  static void _checkId(String value, String name) {
    if (!_uuid.hasMatch(value)) {
      throw ArgumentError.value(value, name, 'must be a version 4 UUID');
    }
  }

  static void _checkExtension(String value) {
    if (!_extension.hasMatch(value)) {
      throw ArgumentError.value(
        value,
        'extension',
        'must be 1 to 8 lower-case letters or digits',
      );
    }
  }

  static String _join(String root, String relative) =>
      '$root${Platform.pathSeparator}'
      '${relative.replaceAll('/', Platform.pathSeparator)}';

  static final Random _random = Random.secure();

  static String _randomSuffix() =>
      _random.nextInt(1 << 32).toRadixString(16).padLeft(8, '0');
}

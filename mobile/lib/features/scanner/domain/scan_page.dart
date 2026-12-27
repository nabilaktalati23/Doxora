import 'dart:convert';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document_id.dart';

/// The look given to a page. `original` is the capture as it is; the others are
/// made from it.
///
/// Magic Color is a choice, never a default: a new page is `original`, and
/// nothing turns Magic Color on by itself (decision D-36). Stored by name, so a
/// name an older or newer app does not know reads as `original`.
enum PageFilter { original, color, grayscale, blackWhite, magicColor }

/// What the person has chosen for one page, and nothing else: the four corners
/// of the page in the capture, the turn, the filter and three adjustments.
///
/// It is the whole recipe for the processed picture: the original and this record
/// are enough to make it again, so the crop and the adjustments can be changed
/// later from the original (decision D-35). It holds no picture and no path.
///
/// [corners] are the page's corners in the **original**, as fractions of its
/// width and height (0 to 1), clockwise from the top left: eight numbers. Null
/// means no crop. [quarterTurns] is the turn in quarter turns clockwise, 0 to 3.
/// [brightness] and [contrast] go from -1 to 1 and [sharpness] from 0 to 1;
/// 0 changes nothing.
class PageParameters {
  PageParameters({
    List<double>? corners,
    this.quarterTurns = 0,
    this.filter = PageFilter.original,
    this.brightness = 0,
    this.contrast = 0,
    this.sharpness = 0,
    this.shadowRemoval = false,
  }) : corners = corners == null ? null : List.unmodifiable(corners) {
    final points = this.corners;
    if (points != null) {
      if (points.length != 8) {
        throw ArgumentError.value(
          points.length,
          'corners',
          'must be 8 numbers: x and y of four corners',
        );
      }
      for (final value in points) {
        if (!value.isFinite || value < 0 || value > 1) {
          throw ArgumentError.value(
            value,
            'corners',
            'each number is a fraction from 0 to 1',
          );
        }
      }
    }
    if (quarterTurns < 0 || quarterTurns > 3) {
      throw ArgumentError.value(quarterTurns, 'quarterTurns', 'from 0 to 3');
    }
    _check('brightness', brightness, -1, 1);
    _check('contrast', contrast, -1, 1);
    _check('sharpness', sharpness, 0, 1);
  }

  /// The parameters of a page as it was captured.
  factory PageParameters.defaults() => PageParameters();

  final List<double>? corners;
  final int quarterTurns;
  final PageFilter filter;
  final double brightness;
  final double contrast;
  final double sharpness;

  /// Whether the shadows are taken out before the filter (Color, Grayscale and
  /// Black and white). Not part of the first version of the record: a record
  /// without it reads as off.
  final bool shadowRemoval;

  static void _check(String name, double value, double low, double high) {
    if (!value.isFinite || value < low || value > high) {
      throw ArgumentError.value(value, name, 'from $low to $high');
    }
  }

  /// Whether this is the page as captured: no crop, no turn, the original
  /// look, no adjustment.
  bool get isDefault =>
      corners == null &&
      quarterTurns == 0 &&
      filter == PageFilter.original &&
      brightness == 0 &&
      contrast == 0 &&
      sharpness == 0 &&
      !shadowRemoval;

  PageParameters copyWith({
    List<double>? corners,
    bool clearCorners = false,
    int? quarterTurns,
    PageFilter? filter,
    double? brightness,
    double? contrast,
    double? sharpness,
    bool? shadowRemoval,
  }) => PageParameters(
    corners: clearCorners ? null : corners ?? this.corners,
    quarterTurns: quarterTurns ?? this.quarterTurns,
    filter: filter ?? this.filter,
    brightness: brightness ?? this.brightness,
    contrast: contrast ?? this.contrast,
    sharpness: sharpness ?? this.sharpness,
    shadowRemoval: shadowRemoval ?? this.shadowRemoval,
  );

  /// The JSON stored with the page. The `v` is the version of this format.
  String toJson() => jsonEncode({
    'v': 1,
    'corners': corners,
    'quarterTurns': quarterTurns,
    'filter': filter.name,
    'brightness': brightness,
    'contrast': contrast,
    'sharpness': sharpness,
    'shadowRemoval': shadowRemoval,
  });

  /// Reads what [toJson] wrote. Text that cannot be read, or that holds values
  /// out of range, gives the defaults, so a damaged record can never stop a page
  /// from opening: the original is still there to start again from.
  factory PageParameters.fromJson(String json) {
    try {
      final map = jsonDecode(json);
      if (map is! Map<String, dynamic>) return PageParameters.defaults();
      final corners = map['corners'];
      return PageParameters(
        corners: corners is List
            ? [for (final v in corners) (v as num).toDouble()]
            : null,
        quarterTurns: (map['quarterTurns'] as num?)?.toInt() ?? 0,
        filter:
            PageFilter.values.asNameMap()[map['filter']] ?? PageFilter.original,
        brightness: (map['brightness'] as num?)?.toDouble() ?? 0,
        contrast: (map['contrast'] as num?)?.toDouble() ?? 0,
        sharpness: (map['sharpness'] as num?)?.toDouble() ?? 0,
        shadowRemoval: map['shadowRemoval'] == true,
      );
    } catch (_) {
      return PageParameters.defaults();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is PageParameters &&
      other.quarterTurns == quarterTurns &&
      other.filter == filter &&
      other.brightness == brightness &&
      other.contrast == contrast &&
      other.sharpness == sharpness &&
      other.shadowRemoval == shadowRemoval &&
      _sameCorners(other.corners, corners);

  static bool _sameCorners(List<double>? a, List<double>? b) {
    if (a == null || b == null) return a == b;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return a.length == b.length;
  }

  @override
  int get hashCode => Object.hash(
    quarterTurns,
    filter,
    brightness,
    contrast,
    sharpness,
    shadowRemoval,
    Object.hashAll(corners ?? const []),
  );

  @override
  String toString() => 'PageParameters(${toJson()})';
}

/// One page of a scanned document.
///
/// [originalPath] is the capture and **never changes**: nothing in the app
/// replaces or deletes it when a page is edited, replaced, deleted or exported
/// (decision D-35). [processedPath] is a separate picture made from it, or null
/// while the page is as captured. What to show or to put in a PDF is
/// [currentPath]: the processed picture if there is one, else the original.
class ScanPage {
  ScanPage({
    required this.id,
    required this.documentId,
    required this.position,
    required this.originalPath,
    required this.originalSizeBytes,
    required this.createdAt,
    required this.updatedAt,
    this.originalWidth,
    this.originalHeight,
    this.processedPath,
    this.thumbnailPath,
    PageParameters? parameters,
    this.deletedAt,
  }) : parameters = parameters ?? PageParameters.defaults() {
    if (!DocumentId.isValid(id)) {
      throw ArgumentError.value(id, 'id', 'must be a version 4 UUID');
    }
    if (!DocumentId.isValid(documentId)) {
      throw ArgumentError.value(documentId, 'documentId', 'must be a UUID');
    }
    if (position < 0) {
      throw ArgumentError.value(position, 'position', 'must not be negative');
    }
    if (originalSizeBytes < 0) {
      throw ArgumentError.value(originalSizeBytes, 'originalSizeBytes', 'size');
    }
    if ((originalWidth ?? 1) < 1 || (originalHeight ?? 1) < 1) {
      throw ArgumentError('the size of the picture must be 1 or more');
    }
    for (final path in [originalPath, ?processedPath, ?thumbnailPath]) {
      if (!AppStorage.isSafeRelativePath(path)) {
        throw ArgumentError.value(path, 'path', 'must stay inside the storage');
      }
    }
    if (!createdAt.isUtc || !updatedAt.isUtc || (deletedAt?.isUtc == false)) {
      throw ArgumentError('times must be UTC');
    }
  }

  final String id;
  final String documentId;
  final int position;
  final String originalPath;
  final int? originalWidth;
  final int? originalHeight;
  final int originalSizeBytes;
  final String? processedPath;
  final String? thumbnailPath;
  final PageParameters parameters;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  /// Whether a processed picture exists besides the original.
  bool get hasProcessed => processedPath != null;

  /// Whether the person has changed anything from the capture.
  bool get isEdited => hasProcessed || !parameters.isDefault;

  /// What to show, and what a PDF takes: the processed picture, else the
  /// original.
  String get currentPath => processedPath ?? originalPath;

  @override
  bool operator ==(Object other) =>
      other is ScanPage &&
      other.id == id &&
      other.documentId == documentId &&
      other.position == position &&
      other.originalPath == originalPath &&
      other.originalWidth == originalWidth &&
      other.originalHeight == originalHeight &&
      other.originalSizeBytes == originalSizeBytes &&
      other.processedPath == processedPath &&
      other.thumbnailPath == thumbnailPath &&
      other.parameters == parameters &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    position,
    originalPath,
    originalWidth,
    originalHeight,
    originalSizeBytes,
    processedPath,
    thumbnailPath,
    parameters,
    createdAt,
    updatedAt,
    deletedAt,
  );

  @override
  String toString() => 'ScanPage($id, #$position of $documentId)';
}

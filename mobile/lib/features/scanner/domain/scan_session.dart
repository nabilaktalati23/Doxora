import 'dart:io';

import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';

/// The name a new scanned document is given, from the moment it is made.
typedef ScanTitle = String Function(DateTime now);

/// What a visit to the scanner leaves behind: the scanned document and how many
/// pages it holds.
class ScanOutcome {
  const ScanOutcome({
    required this.documentId,
    required this.pageCount,
    this.done = false,
  });

  final String documentId;
  final int pageCount;

  /// Whether the person pressed Done (they have finished taking pages, so the
  /// editor opens), as against closing the scanner.
  final bool done;

  /// This outcome, as a Done.
  ScanOutcome asDone() =>
      ScanOutcome(documentId: documentId, pageCount: pageCount, done: true);
}

/// The pages of one visit to the scanner, kept as they are captured.
///
/// A session adds each capture to a scanned document **at once**: the picture is
/// written to the app's storage, then its record is added at the end of the
/// document's pages, so what has been captured survives the scanner closing, the
/// phone running out of memory or the app being killed (roadmap P6-AC13, scanner
/// scope E9). The document is made with the first page, so a visit that takes no
/// picture leaves nothing behind. Opened on an existing scanned document, the
/// session appends to it (append mode); pages already there are kept and
/// counted.
///
/// A capture is the camera's file in the cache. After it is saved the cache file
/// is removed; the saved original is never edited or replaced (decision D-35).
abstract interface class ScanSession {
  /// The scanned document, or null until the first page has been saved of a
  /// session that makes a new one.
  String? get documentId;

  /// Pages in the document, those that were there before this visit included.
  int get pageCount;

  /// Pages saved in this visit, in the order they were captured.
  List<ScanPage> get added;

  /// Saves [photo] as the next page of the document and returns its record.
  /// Throws if it could not be saved, and then neither the page nor a file of
  /// it is left behind.
  Future<ScanPage> save(CapturedPhoto photo);

  /// The file of a saved page's original, to show it.
  File originalFile(ScanPage page);

  /// The outcome of the visit, or null if nothing was saved.
  ScanOutcome? get outcome;
}

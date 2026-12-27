import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/scanner/domain/scan_page.dart';

/// Where the small pictures of the pages are kept between visits, so that a
/// scan of many pages opens at once instead of making every picture again.
///
/// A thumbnail is **derived**: made from the original and the page's settings,
/// never an original, and never exported. It is named after the look it shows
/// (a short fingerprint of the settings), so a thumbnail that no longer matches
/// the page is recognised and made again.
abstract interface class ThumbnailStore {
  /// The saved thumbnail that shows the page with [signature], or null if there
  /// is none (never made, or made for an older look).
  File? freshFile(ScanPage page, String signature);

  /// Saves [jpeg] as the thumbnail of [page] for [signature], records it on the
  /// page and removes the one it replaces. Returns the page as it is now.
  Future<ScanPage> save(ScanPage page, String signature, Uint8List jpeg);
}

/// A short fingerprint of a look, for the name of its thumbnail: 8 hex digits
/// (FNV-1a over the text of the settings).
String lookFingerprint(String signature) {
  var hash = 0x811c9dc5;
  for (final unit in signature.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

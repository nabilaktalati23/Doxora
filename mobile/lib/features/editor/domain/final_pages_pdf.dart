import 'dart:io';

import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';

/// The pages of a [FinalRenderer] result as the pictures of a PDF, in the same
/// order: each page's JPEG (the original itself for a passthrough, else the
/// rendered picture) and the rotation a viewer must give it to show it upright.
///
/// [resolve] turns a path relative to the app's storage into the file.
List<PdfPageInput> pdfPagesOf(
  List<FinalPage> pages,
  File Function(String relativePath) resolve,
) => [
  for (final page in pages)
    PdfPageInput(path: resolve(page.path).path, rotation: page.rotation),
];

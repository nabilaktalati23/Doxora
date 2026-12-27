import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';

/// A tool made of a function, with the rules the runner reads.
class FakeTool implements PdfToolOperation {
  FakeTool(
    this.body, {
    this.min = 1,
    this.max,
    this.kinds = const {DocumentKind.pdf},
  });

  final Future<List<ToolOutputFile>> Function(ToolContext context) body;
  final int min;
  final int? max;
  final Set<DocumentKind> kinds;

  @override
  String get id => 'fake';

  @override
  int get minInputs => min;

  @override
  int? get maxInputs => max;

  @override
  Set<DocumentKind> get inputKinds => kinds;

  @override
  Future<List<ToolOutputFile>> run(ToolContext context) => body(context);
}

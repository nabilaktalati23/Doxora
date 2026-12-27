import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// Opens input [index] of [context] for a tool. A protected file asks for its
/// password through the context (and again if it was wrong); the password lives
/// only in this call and is kept and logged nowhere. A damaged or unreadable
/// file is a [ToolException] that names the input.
Future<OpenedPdf> openToolInput(
  PdfOpener opener,
  ToolContext context,
  int index,
) => openToolFile(opener, context, index, context.inputs[index].file.path);

/// Opens the file at [path] the way [openToolInput] opens an input: the
/// password is asked through the context, for the input [index] (whose name
/// the person sees), and nothing is kept. Used to open a result again to check
/// it.
Future<OpenedPdf> openToolFile(
  PdfOpener opener,
  ToolContext context,
  int index,
  String path,
) async {
  String? password;
  while (true) {
    try {
      return await opener.open(path, password: password);
    } on PdfOpenException catch (e) {
      final wrong = switch (e.code) {
        PdfOpenErrorCode.passwordRequired => false,
        PdfOpenErrorCode.wrongPassword => true,
        PdfOpenErrorCode.damaged ||
        PdfOpenErrorCode.unreadable => throw ToolException(
          ToolErrorCode.inputUnreadable,
          e.code.name,
          index,
        ),
      };
      password = await context.requestPassword(index, wrong: wrong);
    }
  }
}

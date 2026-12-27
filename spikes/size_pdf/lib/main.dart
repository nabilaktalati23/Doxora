import 'package:flutter/widgets.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main() async {
  final doc = pw.Document();
  doc.addPage(pw.Page(build: (_) => pw.Text('x')));
  final bytes = await doc.save();
  runApp(Text('${bytes.length}', textDirection: TextDirection.ltr));
}

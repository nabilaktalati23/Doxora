import 'dart:async';

import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// An open PDF that only counts pages.
class FakeOpened implements OpenedPdf {
  FakeOpened(this.pageCount, {this.wasProtected = false});

  @override
  final int pageCount;

  @override
  final bool wasProtected;

  bool disposed = false;

  @override
  void dispose() => disposed = true;
}

/// A PDF opener the test drives: a page count, a password, a failure, a gate.
class FakePdfOpener implements PdfOpener {
  FakePdfOpener({this.pages = 5, this.password, this.failWith});

  int pages;

  /// If set, the file is protected and this is the password.
  String? password;

  /// If set, every open fails with this.
  PdfOpenErrorCode? failWith;

  /// If set, an open waits for it.
  Completer<void>? gate;

  /// What was asked: the path and the password given (null when none).
  final List<(String path, String? password)> calls = [];
  final List<FakeOpened> opened = [];

  @override
  Future<OpenedPdf> open(String path, {String? password}) async {
    calls.add((path, password));
    final held = gate;
    if (held != null) await held.future;
    final failure = failWith;
    if (failure != null) throw PdfOpenException(failure);
    final required = this.password;
    if (required != null) {
      if (password == null) {
        throw const PdfOpenException(PdfOpenErrorCode.passwordRequired);
      }
      if (password != required) {
        throw const PdfOpenException(PdfOpenErrorCode.wrongPassword);
      }
    }
    final pdf = FakeOpened(pages, wasProtected: required != null);
    opened.add(pdf);
    return pdf;
  }
}

/// Draws one box per page, and lets a test see what the screen told it and tell
/// the screen which page is in view.
class FakeReadingView implements PdfReadingView {
  PdfViewListener? listener;
  final List<int> wentTo = [];
  Color? background;
  int builds = 0;

  @override
  Widget build(
    BuildContext context,
    OpenedPdf pdf, {
    required PdfViewListener listener,
    required Color background,
  }) {
    builds++;
    this.listener = listener;
    this.background = background;
    return _Pages(pdf: pdf, view: this);
  }
}

class _Pages extends StatefulWidget {
  const _Pages({required this.pdf, required this.view});

  final OpenedPdf pdf;
  final FakeReadingView view;

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> implements PdfViewControl {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.view.listener?.ready(this),
    );
  }

  @override
  Future<void> goToPage(int pageNumber) async =>
      widget.view.wentTo.add(pageNumber);

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      for (var i = 1; i <= widget.pdf.pageCount; i++)
        SizedBox(height: 120, child: Center(child: Text('Fake page $i'))),
    ],
  );
}

/// Expects [finder] to be on screen after the sheets and routes settle.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Lets real asynchronous work (files, the database) finish, then draws.
Future<void> until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'it did not happen');
  await settle(tester);
}

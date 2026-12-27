// The trash on screen (trash_screen.dart): the empty state, the list with the
// days left, Restore, Delete for good with its confirmation (and what Cancel
// does), emptying the trash, the three languages, and the way in from Files.
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/files_screen.dart';
import 'package:document_app/features/documents/presentation/trash_controller.dart';
import 'package:document_app/features/documents/presentation/trash_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_pdf_viewer.dart' show settle;

Widget _app(Locale locale, Widget home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  theme: DoxoraTheme.light(locale),
  home: Scaffold(body: home),
);

/// Real IO and the database answer on their own time: give them some, then draw.
Future<void> _wait(WidgetTester tester, [int ms = 300]) async {
  await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
  await settle(tester);
}

/// Waits, in real time, until [done] is true (the work goes through files and
/// the database), then draws.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
  }
  expect(done(), isTrue, reason: 'it did not happen');
  await settle(tester);
}

class _Rig {
  _Rig(this.kit, this.controller);

  final TestLibrary kit;
  final TrashController controller;
}

Future<_Rig> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  List<String> deleted = const [],
  List<String> kept = const [],
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(360, 780) * 3;
  addTearDown(tester.view.reset);
  final kit = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(kit.dispose));
  await tester.runAsync(() async {
    for (final title in deleted) {
      final d = await kit.add(title: title, bytes: [1, 2, 3, 4]);
      await kit.storage.documents.softDelete(d.id);
    }
    for (final title in kept) {
      await kit.add(title: title, bytes: [9]);
    }
  });
  final controller = TrashController(
    trash: kit.storage.trash,
    fileOf: (_) => null,
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(_app(locale, TrashScreen(controller: controller)));
  await _wait(tester);
  return _Rig(kit, controller);
}

Future<List<Document>> _trashed(WidgetTester tester, _Rig r) async =>
    (await tester.runAsync(() => r.kit.storage.documents.listDeleted()))!;

void main() {
  screenTest('an empty trash says so, and how long documents wait', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('The trash is empty'), findsOneWidget);
    expect(find.textContaining('30 days'), findsOneWidget);
    expect(find.byTooltip('Empty the trash'), findsNothing);
  });

  screenTest('the list shows each deleted document with its days left', (
    tester,
  ) async {
    await _pump(tester, deleted: ['Lease', 'Bill'], kept: ['Kept']);
    expect(find.text('Lease'), findsOneWidget);
    expect(find.text('Bill'), findsOneWidget);
    expect(find.text('Kept'), findsNothing, reason: 'only deleted documents');
    expect(find.textContaining('30 days left'), findsNWidgets(2));
    expect(find.byTooltip('Empty the trash'), findsOneWidget);
  });

  screenTest('Restore brings the document back and takes it off the list', (
    tester,
  ) async {
    final r = await _pump(tester, deleted: ['Lease']);
    await tester.tap(find.text('Lease'));
    await settle(tester);
    await tester.tap(find.text('Restore'));
    await _until(
      tester,
      () => r.controller.items.isEmpty && !r.controller.busy,
    );
    expect(find.text('The trash is empty'), findsOneWidget);
    expect(find.text('Document restored'), findsOneWidget);
    expect(await _trashed(tester, r), isEmpty);
    final back = await tester.runAsync(() => r.kit.storage.documents.list());
    expect(back!.single.title, 'Lease');
  });

  screenTest('Delete for good asks first; Cancel keeps everything', (
    tester,
  ) async {
    final r = await _pump(tester, deleted: ['Lease']);
    await tester.tap(find.text('Lease'));
    await settle(tester);
    await tester.tap(find.text('Delete for good'));
    await settle(tester);
    expect(find.text('Delete for good?'), findsOneWidget);
    expect(find.textContaining('This cannot be undone'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _wait(tester);
    expect(find.text('Lease'), findsOneWidget);
    expect(await _trashed(tester, r), hasLength(1));
    final path = (await _trashed(tester, r)).single.relativePath;
    expect(
      r.kit.storage.storage.exists(path),
      isTrue,
      reason: 'the file is intact',
    );
  });

  screenTest('confirming deletes the record and the file', (tester) async {
    final r = await _pump(tester, deleted: ['Lease', 'Bill']);
    final before = await _trashed(tester, r);
    final lease = before.firstWhere((d) => d.title == 'Lease');
    await tester.tap(find.text('Lease'));
    await settle(tester);
    await tester.tap(find.text('Delete for good'));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await _until(
      tester,
      () => r.controller.items.length == 1 && !r.controller.busy,
    );
    expect(find.text('Lease'), findsNothing);
    expect(find.text('Bill'), findsOneWidget);
    expect(find.text('Deleted for good'), findsOneWidget);
    expect(r.kit.storage.storage.exists(lease.relativePath), isFalse);
    final bill = (await _trashed(tester, r)).single;
    expect(r.kit.storage.storage.exists(bill.relativePath), isTrue);
  });

  screenTest('emptying the trash asks, then deletes every document for good', (
    tester,
  ) async {
    final r = await _pump(tester, deleted: ['A', 'B', 'C'], kept: ['Kept']);
    final all = await _trashed(tester, r);
    await tester.tap(find.byTooltip('Empty the trash'));
    await settle(tester);
    expect(find.text('Empty the trash?'), findsOneWidget);
    expect(find.textContaining('3 documents'), findsOneWidget);
    await tester.tap(find.text('Empty the trash').last);
    await _until(
      tester,
      () => r.controller.items.isEmpty && !r.controller.busy,
    );
    expect(find.text('The trash is empty'), findsOneWidget);
    expect(find.text('3 documents deleted for good'), findsOneWidget);
    for (final d in all) {
      expect(r.kit.storage.storage.exists(d.relativePath), isFalse);
    }
    final kept = await tester.runAsync(() => r.kit.storage.documents.list());
    expect(kept!.single.title, 'Kept');
  });

  for (final (code, empty) in [
    ('tr', 'Çöp kutusu boş'),
    ('ar', 'المحذوفات فارغة'),
  ]) {
    screenTest('the empty trash reads right in $code', (tester) async {
      await _pump(tester, locale: Locale(code));
      expect(find.text(empty), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (code, days) in [('tr', '30 gün kaldı'), ('ar', 'بقي 30 يوماً')]) {
    screenTest('the days left are written in $code', (tester) async {
      await _pump(tester, locale: Locale(code), deleted: ['Lease']);
      expect(find.textContaining(days.split(' ').first), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  screenTest('the Files screen has a button that opens the trash', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 780) * 3;
    addTearDown(tester.view.reset);
    final kit = (await tester.runAsync(TestLibrary.open))!;
    addTearDown(() => tester.runAsync(kit.dispose));
    await tester.runAsync(() async {
      final d = await kit.add(title: 'Lease', bytes: [1]);
      await kit.storage.documents.softDelete(d.id);
    });
    await tester.pumpWidget(
      _app(
        const Locale('en'),
        FilesScreen(library: kit.library, onSettings: () {}),
      ),
    );
    await _wait(tester);
    await tester.tap(find.byTooltip('Trash'));
    await _wait(tester);
    expect(find.text('Lease'), findsOneWidget);
    expect(find.textContaining('days left'), findsOneWidget);
  });
}

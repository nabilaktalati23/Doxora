// The holder of the open storage (document_library.dart): opening in the
// background, failing as a state, and trying again.
import 'dart:async';

import 'package:document_app/features/documents/data/document_library.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';

void main() {
  late TestLibrary kit;

  setUp(() async => kit = await TestLibrary.open());

  tearDown(() async {
    await kit.storage.close();
    await kit.dispose();
  });

  test('is opening, then ready with its storage', () async {
    final done = Completer<void>();
    final library = DocumentLibrary(() async {
      await done.future;
      return kit.storage;
    });
    final states = <LibraryStatus>[];
    library.addListener(() => states.add(library.status));
    expect(library.status, LibraryStatus.opening);
    expect(library.storage, isNull);

    final start = library.start();
    done.complete();
    await start;
    expect(library.status, LibraryStatus.ready);
    expect(library.storage, same(kit.storage));
    expect(states, [LibraryStatus.ready]);
  });

  test('starting twice opens once', () async {
    var opened = 0;
    final library = DocumentLibrary(() async {
      opened++;
      return kit.storage;
    });
    await Future.wait([library.start(), library.start()]);
    await library.start();
    expect(opened, 1);
  });

  test('a failure is a state with its cause, and retry can fix it', () async {
    var attempts = 0;
    final library = DocumentLibrary(() async {
      attempts++;
      if (attempts == 1) throw StateError('no disk');
      return kit.storage;
    });
    await library.start();
    expect(library.status, LibraryStatus.failed);
    expect(library.error, isA<StateError>());
    expect(library.storage, isNull);

    final states = <LibraryStatus>[];
    library.addListener(() => states.add(library.status));
    await library.retry();
    expect(states, [LibraryStatus.opening, LibraryStatus.ready]);
    expect(library.error, isNull);
    expect(library.storage, same(kit.storage));
  });

  test('retry after it is ready does nothing', () async {
    final library = DocumentLibrary.ready(kit.storage);
    var notified = 0;
    library.addListener(() => notified++);
    await library.retry();
    expect(notified, 0);
    expect(library.status, LibraryStatus.ready);
  });

  test('an unavailable library is failed and stays failed', () async {
    final library = DocumentLibrary.unavailable();
    expect(library.status, LibraryStatus.failed);
    await library.retry();
    expect(library.status, LibraryStatus.failed);
  });
}

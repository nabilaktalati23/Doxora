// Running work off the calling isolate (core/image/isolate_runner.dart).
import 'dart:isolate';
import 'dart:typed_data';

import 'package:document_app/core/image/isolate_runner.dart';
import 'package:flutter_test/flutter_test.dart';

class _Job {
  _Job(this.pixels, this.factor);
  final TransferableTypedData pixels;
  final int factor;
}

int _sum(_Job job) {
  final bytes = job.pixels.materialize().asUint8List();
  var s = 0;
  for (final b in bytes) {
    s += b * job.factor;
  }
  return s;
}

int _isolateHash(int _) => Isolate.current.hashCode;

int _fail(int x) => throw ArgumentError('no good: $x');

void main() {
  test('returns the result of the work', () async {
    final job = _Job(
      TransferableTypedData.fromList([
        Uint8List.fromList([1, 2, 3]),
      ]),
      2,
    );
    expect(await runInBackground(_sum, job), 12);
  });

  test('runs in another isolate', () async {
    final here = Isolate.current.hashCode;
    expect(await runInBackground(_isolateHash, 0), isNot(here));
  });

  test('an error in the work comes back as an error, not a hang', () async {
    await expectLater(runInBackground(_fail, 7), throwsA(anything));
  });

  test('calls after a failure still work', () async {
    await expectLater(runInBackground(_fail, 1), throwsA(anything));
    final job = _Job(
      TransferableTypedData.fromList([
        Uint8List.fromList([5]),
      ]),
      3,
    );
    expect(await runInBackground(_sum, job), 15);
  });

  test('several jobs at once do not mix up their pixels', () async {
    final results = await Future.wait([
      for (var i = 1; i <= 5; i++)
        runInBackground(
          _sum,
          _Job(
            TransferableTypedData.fromList([
              Uint8List.fromList([i]),
            ]),
            10,
          ),
        ),
    ]);
    expect(results, [10, 20, 30, 40, 50]);
  });
}

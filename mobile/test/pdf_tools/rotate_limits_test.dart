// The limits of a rotation (features/pdf_tools/domain/rotate_limits.dart) and
// the reading of a file for a digital signature
// (features/pdf_tools/data/byte_range_signature_detector.dart).
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/data/byte_range_signature_detector.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/rotate_limits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mb = 1024 * 1024;

  ResourceSnapshot snapshot({
    int free = 1 << 40,
    int mem = 1 << 40,
    int threshold = 0,
    bool low = false,
  }) => ResourceSnapshot(
    freeBytes: free,
    availableMemoryBytes: mem,
    memoryThresholdBytes: threshold,
    lowMemory: low,
  );

  group('the limits', () {
    test('the numbers of the record', () {
      expect(RotateLimits.memoryNeeded(200 * mb), 350 * mb);
      expect(
        RotateLimits.diskNeeded(200 * mb),
        400 * mb + 20 * mb + 50 * mb,
        reason: '2 x S, 5 % of it, 50 MB',
      );
      expect(
        RotateLimits.diskNeeded(200 * mb, signed: true),
        800 * mb + 40 * mb + 50 * mb,
        reason: 'an incremental output can be twice as large',
      );
      expect(RotateLimits.diskNeeded(0), 50 * mb);
    });

    test('the memory is that of the open source, not twice it', () {
      expect(
        RotateLimits.memoryNeeded(200 * mb),
        lessThan(MergeLimits.memoryNeeded(200 * mb)),
      );
    });

    test('exactly what is needed is enough; one byte less is not', () {
      final s = 218 * mb;
      expect(
        RotateResourceCheck.evaluate(
          s,
          snapshot(
            free: RotateLimits.diskNeeded(s),
            mem: RotateLimits.memoryNeeded(s),
          ),
        ).ok,
        isTrue,
      );
      final space = RotateResourceCheck.evaluate(
        s,
        snapshot(free: RotateLimits.diskNeeded(s) - 1),
      );
      expect(space.kind, MergeResourceVerdictKind.notEnoughSpace);
      expect(space.needed, RotateLimits.diskNeeded(s));
      final memory = RotateResourceCheck.evaluate(
        s,
        snapshot(mem: RotateLimits.memoryNeeded(s) + 100, threshold: 101),
      );
      expect(memory.kind, MergeResourceVerdictKind.notEnoughMemory);
      expect(memory.available, RotateLimits.memoryNeeded(s) - 1);
    });

    test('a signed file is judged on the larger disk', () {
      final s = 100 * mb;
      final free = RotateLimits.diskNeeded(s);
      expect(RotateResourceCheck.evaluate(s, snapshot(free: free)).ok, isTrue);
      expect(
        RotateResourceCheck.evaluate(
          s,
          snapshot(free: free),
          signed: true,
        ).kind,
        MergeResourceVerdictKind.notEnoughSpace,
      );
    });

    test('memory the system calls low is no headroom', () {
      expect(
        RotateResourceCheck.evaluate(1, snapshot(low: true)).kind,
        MergeResourceVerdictKind.notEnoughMemory,
      );
    });
  });

  group('the signature detector', () {
    late Directory dir;
    const detector = ByteRangeSignatureDetector();

    setUp(() => dir = Directory.systemTemp.createTempSync('doxora_sig_'));
    tearDown(() => dir.deleteSync(recursive: true));

    File make(List<int> head, {int size = 0, int at = 0}) {
      final bytes = Uint8List(
        size < head.length + at ? head.length + at : size,
      );
      for (var i = 0; i < bytes.length; i++) {
        bytes[i] = 0x20 + (i * 7) % 90; // printable noise, never a slash
      }
      bytes.setRange(at, at + head.length, head);
      return File('${dir.path}/f.pdf')..writeAsBytesSync(bytes);
    }

    final marker = '/ByteRange [0 849 17235 468]'.codeUnits;

    test('finds it at the start, the middle and the end of a file', () async {
      expect(await detector.isSigned(make(marker)), isTrue);
      expect(
        await detector.isSigned(make(marker, size: 400000, at: 200000)),
        isTrue,
      );
      expect(
        await detector.isSigned(
          make(marker, size: 400000, at: 400000 - marker.length),
        ),
        isTrue,
      );
    });

    test('finds it when it is split between two chunks of the read', () async {
      // The read hands over 64 KB at a time; put the text across that line.
      for (final cut in [1, 2, 5, 9]) {
        final file = make(marker, size: 200000, at: 65536 - cut);
        expect(await detector.isSigned(file), isTrue, reason: 'cut $cut');
      }
    });

    test('does not find what is not there, nor a near miss', () async {
      expect(await detector.isSigned(make([], size: 300000)), isFalse);
      expect(
        await detector.isSigned(
          make('/ByteRang [0 1 2 3]'.codeUnits, size: 1000),
        ),
        isFalse,
      );
      expect(
        await detector.isSigned(
          make('/Byterange [0 1 2 3]'.codeUnits, size: 1000),
        ),
        isFalse,
      );
      expect(await detector.isSigned(make([], size: 0)), isFalse);
    });

    test('a file that is not there is an error, not "unsigned"', () async {
      await expectLater(
        detector.isSigned(File('${dir.path}/none.pdf')),
        throwsA(isA<FileSystemException>()),
      );
    });
  });
}

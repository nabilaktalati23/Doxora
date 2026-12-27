import 'dart:math';

/// The identifier of a document: a random (version 4) UUID, in its usual
/// lower-case text form `xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx`.
///
/// It is made from the secure random generator, so two phones never need to
/// agree on one, and it says nothing about the document (no name, no date).
abstract final class DocumentId {
  static final RegExp _pattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  static final Random _random = Random.secure();

  /// A new identifier. [random] is for tests.
  static String generate([Random? random]) {
    final source = random ?? _random;
    final bytes = List<int>.generate(16, (_) => source.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 10xx
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  /// Whether [value] is a version 4 UUID in lower case.
  static bool isValid(String value) => _pattern.hasMatch(value);
}

// What the app asks of the phone (android/app/src/main/AndroidManifest.xml): the
// camera and, for the document assistant only, the internet. The camera plugin
// and the libraries under it declare more (microphone, storage, network state);
// the manifest removes each one. The merged result is read from the built APK
// with aapt2 at delivery.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  // The tags without their comments.
  final text = manifest.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

  List<String> permissions({required bool removed}) {
    final out = <String>[];
    for (final m in RegExp(
      r'<uses-permission\b([^>]*?)/>',
      dotAll: true,
    ).allMatches(text)) {
      final attrs = m.group(1)!;
      final name = RegExp(r'android:name="([^"]+)"')
          .firstMatch(attrs)!
          .group(1)!;
      final isRemoval = attrs.contains('tools:node="remove"');
      if (isRemoval == removed) out.add(name);
    }
    return out;
  }

  test('the permissions asked for are the camera and the internet', () {
    expect(permissions(removed: false), [
      'android.permission.CAMERA',
      'android.permission.INTERNET',
    ]);
  });

  test('the permissions of the libraries under the camera are removed', () {
    expect(
      permissions(removed: true),
      containsAll([
        'android.permission.RECORD_AUDIO',
        'android.permission.WRITE_EXTERNAL_STORAGE',
        'android.permission.READ_EXTERNAL_STORAGE',
        'android.permission.ACCESS_NETWORK_STATE',
      ]),
    );
  });

  test('the internet is asked for only by the document assistant', () {
    // One permission, no network-state permission, and no other network setting.
    expect(RegExp('android.permission.INTERNET').allMatches(text).length, 1);
  });

  test(
    'Android\'s automatic backup is off: documents stay on the phone (D-18)',
    () {
      final application = RegExp(
        r'<application\b[^>]*?>',
        dotAll: true,
      ).firstMatch(text)!.group(0)!;
      expect(application, contains('android:allowBackup="false"'));
      // No rule that would bring a backup back for part of the data.
      expect(text.contains('android:fullBackupContent'), isFalse);
      expect(text.contains('android:dataExtractionRules'), isFalse);
      expect(text.contains('android:backupAgent'), isFalse);
    },
  );

  test('a phone without a camera may still install the app', () {
    final feature = RegExp(
      r'<uses-feature\b[^>]*?/>',
      dotAll: true,
    ).firstMatch(text)!.group(0)!;
    expect(feature, contains('android.hardware.camera.any'));
    expect(feature, contains('android:required="false"'));
    expect(feature, contains('tools:node="replace"'));
  });

  test('declares the tools namespace the removals need', () {
    expect(
      manifest,
      contains('xmlns:tools="http://schemas.android.com/tools"'),
    );
  });
}

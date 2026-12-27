// The editor on the real image engine (no fake): a photo of a page, saved by the
// scanner's session and opened by the editor, gets its page found, a straightened
// picture made, and its crop edited, while the original stays byte for byte.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/sha256.dart';
import '../support/synthetic_scene.dart';

Uint8List _jpegOf(Scene scene) {
  final frame = scene.frame;
  final image = img.Image.fromBytes(
    width: frame.width,
    height: frame.height,
    bytes: frame.rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return img.encodeJpg(image, quality: 92);
}

void main() {
  for (final name in ['easy', 'perspective', 'rotated']) {
    testWidgets('finds the page of a "$name" photo and straightens it', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final kit = await TestLibrary.open();
        final cache = Directory.systemTemp.createTempSync('doxora_real_');
        try {
          final scene = makeScene(scenes[name]!, seed: 3);
          final bytes = _jpegOf(scene);
          final file = File('${cache.path}/photo.jpg')..writeAsBytesSync(bytes);
          final session = StorageScanSession(
            openStorage: () async => kit.storage,
            title: (_) => 'Scan',
          );
          final page = await session.save(
            CapturedPhoto(
              path: file.path,
              bytes: bytes.length,
              took: Duration.zero,
            ),
          );
          final original = kit.storage.storage.resolve(page.originalPath);
          final hash = sha256Hex(original.readAsBytesSync());

          final controller = DocumentEditorController(
            documentId: session.documentId!,
            repository: kit.storage.pages,
            originalFile: (p) => kit.storage.storage.resolve(p.originalPath),
            processor: const DartImageProcessor(),
          );
          await controller.open();
          for (var i = 0; i < 500; i++) {
            if (controller.pages.single.parameters.corners != null &&
                controller.previewOf(page.id) != null &&
                controller.thumbOf(page.id) != null) {
              break;
            }
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          final found = Quad.fromList(
            controller.pages.single.parameters.corners!,
          );
          final truth = scene.truth!;
          final error = cornerError(
            found,
            truth,
            scene.frame.width,
            scene.frame.height,
          );
          expect(error, lessThan(0.05), reason: 'the page was found');
          final preview = controller.previewOf(page.id)!.image;
          expect(preview.width, greaterThan(0));
          expect(preview.rgba.length, preview.width * preview.height * 4);

          // Crop by hand, rotate, reset: all through the real engine.
          await controller.startCrop();
          expect(controller.cropProxy, isNotNull);
          controller.fullPage();
          expect(await controller.applyCrop(), isTrue);
          await controller.rotateCurrent();
          await controller.startCrop();
          await controller.resetCrop();
          expect(controller.draftTurns, 0);
          await controller.applyCrop();
          final stored = (await kit.storage.pages.get(page.id))!;
          expect(stored.parameters.quarterTurns, 0);

          // The original is the bytes the scanner wrote.
          expect(sha256Hex(original.readAsBytesSync()), hash);
          controller.dispose();
          await Future<void>.delayed(const Duration(milliseconds: 200));
        } finally {
          await kit.dispose();
          if (cache.existsSync()) cache.deleteSync(recursive: true);
        }
      });
    });
  }

  testWidgets('a photo with no page in it gets the whole photo as its crop', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final kit = await TestLibrary.open();
      final cache = Directory.systemTemp.createTempSync('doxora_real_');
      try {
        final scene = makeScene(scenes['wood, no page']!, seed: 3);
        final bytes = _jpegOf(scene);
        final file = File('${cache.path}/photo.jpg')..writeAsBytesSync(bytes);
        final session = StorageScanSession(
          openStorage: () async => kit.storage,
          title: (_) => 'Scan',
        );
        final page = await session.save(
          CapturedPhoto(
            path: file.path,
            bytes: bytes.length,
            took: Duration.zero,
          ),
        );
        final controller = DocumentEditorController(
          documentId: session.documentId!,
          repository: kit.storage.pages,
          originalFile: (p) => kit.storage.storage.resolve(p.originalPath),
          processor: const DartImageProcessor(),
        );
        await controller.open();
        for (var i = 0; i < 500; i++) {
          if (controller.pages.single.parameters.corners != null) break;
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        final stored = (await kit.storage.pages.get(page.id))!;
        expect(Quad.fromList(stored.parameters.corners!), Quad.full());
        controller.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 200));
      } finally {
        await kit.dispose();
        if (cache.existsSync()) cache.deleteSync(recursive: true);
      }
    });
  });
  testWidgets(
    'filters, shadows and sliders run on the real engine and are kept on Apply',
    (tester) async {
      await tester.runAsync(() async {
        final kit = await TestLibrary.open();
        final cache = Directory.systemTemp.createTempSync('doxora_real_');
        try {
          final scene = makeScene(scenes['shadow']!, seed: 3);
          final bytes = _jpegOf(scene);
          final file = File('${cache.path}/photo.jpg')..writeAsBytesSync(bytes);
          final session = StorageScanSession(
            openStorage: () async => kit.storage,
            title: (_) => 'Scan',
          );
          final page = await session.save(
            CapturedPhoto(
              path: file.path,
              bytes: bytes.length,
              took: Duration.zero,
            ),
          );
          final original = kit.storage.storage.resolve(page.originalPath);
          final hash = sha256Hex(original.readAsBytesSync());
          final controller = DocumentEditorController(
            documentId: session.documentId!,
            repository: kit.storage.pages,
            originalFile: (p) => kit.storage.storage.resolve(p.originalPath),
            processor: const DartImageProcessor(),
          );
          await controller.open();
          Future<void> until(bool Function() done) async {
            for (var i = 0; i < 600 && !done(); i++) {
              await Future<void>.delayed(const Duration(milliseconds: 20));
            }
            expect(done(), isTrue);
          }

          await until(() => controller.pages.single.parameters.corners != null);
          await controller.startLook(LookTab.filter);
          await until(
            () =>
                controller.lookPreview != null &&
                PageFilter.values.every((f) => controller.tileOf(f) != null),
          );
          final plain = controller.lookPreview!.image;
          controller.setLookFilter(PageFilter.grayscale);
          controller.setShadowRemoval(true);
          await until(
            () => controller.lookPreview!.signature.contains('grayscale'),
          );
          final grey = controller.lookPreview!.image;
          expect(grey.width, plain.width);
          expect(grey.rgba, isNot(plain.rgba));
          // A grey page has equal channels.
          for (var i = 0; i < grey.rgba.length; i += 4 * 211) {
            expect(grey.rgba[i], grey.rgba[i + 1]);
          }
          controller.beginInteraction();
          controller.setSharpness(0.8);
          await until(() => controller.lookPreview!.signature.endsWith('~'));
          // (A photo this small gives the same size at both; the sizes are tested apart.)
          expect(
            controller.lookPreview!.image.width,
            lessThanOrEqualTo(grey.width),
          );
          controller.endInteraction();
          await until(
            () =>
                !controller.lookPreview!.signature.endsWith('~') &&
                controller.lookPreview!.image.width == grey.width,
          );
          expect(await controller.applyLook(), isTrue);
          final stored = (await kit.storage.pages.get(page.id))!;
          expect(stored.parameters.filter, PageFilter.grayscale);
          expect(stored.parameters.shadowRemoval, isTrue);
          expect(stored.parameters.sharpness, 0.8);
          // Reset to the capture look, then Apply.
          await controller.startLook(LookTab.adjust);
          await until(() => controller.lookPreview != null);
          controller.resetAdjustments();
          expect(await controller.applyLook(), isTrue);
          final reset = (await kit.storage.pages.get(page.id))!.parameters;
          expect(reset.filter, PageFilter.original);
          expect(reset.shadowRemoval, isFalse);
          expect(reset.sharpness, 0);
          expect(reset.corners, stored.parameters.corners);
          expect(sha256Hex(original.readAsBytesSync()), hash);
          controller.dispose();
          await Future<void>.delayed(const Duration(milliseconds: 200));
        } finally {
          await kit.dispose();
          if (cache.existsSync()) cache.deleteSync(recursive: true);
        }
      });
    },
  );
}

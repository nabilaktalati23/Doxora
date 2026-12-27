// What the app sends to Tesseract (core/ocr/tesseract_engine.dart): a page lit
// evenly is sent with the four arguments it always had and the `layout` switch
// (the page is read the way the layout study settled on and its hOCR comes
// back); a page lit unevenly adds the flat background step; the other settings
// are only for the measurement tools (the tuned call), which never asks for the
// layout, so the measurements of earlier phases stay comparable.

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/tesseract_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.doxora.app/ocr');
  late List<Map<Object?, Object?>> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(Map<Object?, Object?>.of(call.arguments as Map));
          return {'text': 'مرحبا hello', 'confidence': 91.5};
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  final image = OcrImage(gray: Uint8List(6), width: 3, height: 2);

  test('the reading of an even page sends the four arguments it always sent and the layout switch', () async {
    final result = await const TesseractEngine().recognize(image, {
      OcrLanguage.english,
      OcrLanguage.arabic,
    });
    expect(calls.single.keys.toSet(), {
      'gray',
      'width',
      'height',
      'languages',
      'layout',
    });
    expect(calls.single['layout'], true);
    expect(calls.single['languages'], 'ara+eng');
    expect(calls.single['width'], 3);
    expect(result.text, 'مرحبا hello');
    expect(result.confidence, 91.5);
    // A reply without hOCR has no layout, and the text is good without it.
    expect(result.layout, isNull);
  });

  test('a page lit unevenly is sent with the flat background step', () async {
    const width = 400;
    const height = 560;
    final gray = Uint8List(width * height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        gray[y * width + x] = (240 * (0.6 + 0.4 * x / width)).round();
      }
    }
    await const TesseractEngine().recognize(
      OcrImage(gray: gray, width: width, height: height),
      {OcrLanguage.turkish},
    );
    expect(calls.single['prep'], 'bgnorm');
    expect(calls.single.containsKey('psm'), isFalse);
    expect(calls.single.containsKey('scale'), isFalse);
  });

  test(
    'the tuned call, for the measurements only, adds its three settings',
    () async {
      await const TesseractEngine().recognizeTuned(
        image,
        {OcrLanguage.arabic},
        psm: 6,
        scale: 1.5,
        prep: 'bgnorm+otsu',
      );
      expect(calls.single['psm'], 6);
      expect(calls.single['scale'], 1.5);
      expect(calls.single['prep'], 'bgnorm+otsu');
      expect(calls.single['languages'], 'ara');
    },
  );

  test('its defaults are the settings of the app', () async {
    await const TesseractEngine().recognizeTuned(image, {OcrLanguage.turkish});
    expect(calls.single['psm'], 3);
    expect(calls.single['scale'], 1.0);
    expect(calls.single['prep'], 'none');
    expect(calls.single.containsKey('layout'), isFalse);
  });

  group('the layout of the reply', () {
    const page = '''
<div class='ocr_page' title='image "x"; bbox 0 0 1000 1000; ppageno 0'>
 <div class='ocr_carea' title="bbox 100 100 400 140">
  <p class='ocr_par' lang='eng' title="bbox 100 100 400 140">
   <span class='ocr_line' title="bbox 100 100 400 140; baseline 0 0; x_size 28">
    <span class='ocrx_word' title='bbox 100 100 250 140; x_wconf 95'>Hello</span>
    <span class='ocrx_word' title='bbox 260 100 400 140; x_wconf 93'>world</span>
   </span>
  </p>
 </div>
</div>''';
    const foot = '''
<div class='ocr_page' title='image "x"; bbox 0 0 1000 120; ppageno 0'>
 <div class='ocr_carea' title="bbox 480 40 520 80">
  <p class='ocr_par' lang='eng' title="bbox 480 40 520 80">
   <span class='ocr_line' title="bbox 480 40 520 80; baseline 0 0; x_size 24">
    <span class='ocrx_word' title='bbox 480 40 520 80; x_wconf 90'>7</span>
   </span>
  </p>
 </div>
</div>''';

    void reply(Map<String, Object?> value) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => value);
    }

    test(
      'is made from the hOCR, with the foot strip added in its place',
      () async {
        reply({
          'text': 'Hello world',
          'confidence': 93.0,
          'hocr': page,
          'marginHocr': foot,
          'marginTop': 880,
        });
        final result = await const TesseractEngine().recognize(
          OcrImage(gray: Uint8List(1000 * 1000), width: 1000, height: 1000),
          {OcrLanguage.english},
        );
        expect(result.text, 'Hello world');
        final lines = result.layout!.lines.toList();
        expect(lines.map((l) => l.text), ['Hello world', '7']);
        // The strip is cut from row 880, so its boxes were moved down by that.
        expect(lines.last.box.top, 920);
      },
    );

    test(
      'is none when the hOCR cannot be read, and the text still comes',
      () async {
        reply({'text': 'abc', 'confidence': 50.0, 'hocr': 'not hocr at all'});
        final result = await const TesseractEngine().recognize(image, {
          OcrLanguage.english,
        });
        expect(result.text, 'abc');
        expect(result.layout, isNull);
      },
    );
  });
}

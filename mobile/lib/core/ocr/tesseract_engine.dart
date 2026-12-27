import 'package:document_app/core/ocr/hocr_parser.dart';
import 'package:document_app/core/ocr/latin_fix.dart';
import 'package:document_app/core/ocr/margin_pass.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:document_app/core/ocr/page_lighting.dart';
import 'package:flutter/services.dart';

/// [OcrEngine] on Tesseract 5, through the `com.doxora.app/ocr` channel of
/// `MainActivity` (`OcrChannel.kt`). The pixels go over the channel once; the
/// engine and its language data stay on the Kotlin side.
class TesseractEngine implements OcrEngine {
  const TesseractEngine();

  static const MethodChannel _channel = MethodChannel('com.doxora.app/ocr');

  /// Raised by every cancel. A page that needs two readings notices a cancel that
  /// came between them and does not start the second one.
  static int _cancels = 0;

  /// A page lit evenly goes to the engine as it is. A photograph with a shadow
  /// or a lamp on one side is read after its background is flattened, which is
  /// what the engine's own thresholding cannot do (measured: the Arabic of the
  /// uneven pictures went from 66 % to 31 % of characters wrong, the Turkish and
  /// the English from 40 % to 14 %, and the even pages are not touched).
  @override
  Future<OcrPageResult> recognize(
    OcrImage image,
    Set<OcrLanguage> languages,
  ) => _recognize(image, languages, {
    // The page is read the way the layout study settled on, and the place of
    // every word comes back with the text (see OcrChannel.kt).
    'layout': true,
    if (image.dpi != null) 'dpi': image.dpi!,
    if (needsFlatBackground(image)) 'prep': 'bgnorm',
  });

  /// [recognize] with settings for the measurements of the accuracy study: the
  /// page segmentation mode [psm] (3 is the automatic one the app uses), a
  /// [scale] of the picture, and [prep], preparation steps joined by `+`
  /// (`bgnorm`, `otsu`, `sauvola`, `unsharp`). Only measurement tools call it.
  Future<OcrPageResult> recognizeTuned(
    OcrImage image,
    Set<OcrLanguage> languages, {
    int psm = 3,
    double scale = 1,
    String prep = 'none',
  }) =>
      _recognize(image, languages, {'psm': psm, 'scale': scale, 'prep': prep});

  Future<OcrPageResult> _recognize(
    OcrImage image,
    Set<OcrLanguage> languages,
    Map<String, Object> tuning,
  ) async {
    final cancelsBefore = _cancels;
    final reply = await _call(image, languages, tuning);
    var layout = _layoutOf(reply, image);
    // With Arabic and English together the engine sometimes writes Latin letters for
    // Arabic words. On such a page it is asked again, with the Latin letters
    // forbidden, and the doubted lines are taken from that reading (LatinFix). The
    // text as the engine wrote it is left as it is.
    if (layout != null &&
        languages.contains(OcrLanguage.arabic) &&
        languages.contains(OcrLanguage.english) &&
        LatinFix.isNeeded(layout)) {
      if (_cancels != cancelsBefore) {
        throw const OcrException(OcrErrorCode.cancelled);
      }
      try {
        final second = _secondLayout(
          await _call(image, languages, {...tuning, 'noLatin': true}),
          image,
        );
        if (second != null) layout = LatinFix.merge(layout, second);
      } on OcrException catch (e) {
        if (e.code == OcrErrorCode.cancelled) rethrow;
        // The first reading stands.
      }
    }
    return OcrPageResult(
      text: (reply?['text'] as String?) ?? '',
      confidence: ((reply?['confidence'] as num?) ?? 0).toDouble(),
      layout: layout,
    );
  }

  Future<Map<String, Object?>?> _call(
    OcrImage image,
    Set<OcrLanguage> languages,
    Map<String, Object> tuning,
  ) async {
    try {
      return await _channel.invokeMapMethod<String, Object?>('recognize', {
        'gray': image.gray,
        'width': image.width,
        'height': image.height,
        'languages': ocrLanguageCode(languages),
        ...tuning,
      });
    } on PlatformException catch (e) {
      throw OcrException(
        e.code == 'cancelled' ? OcrErrorCode.cancelled : OcrErrorCode.failed,
        e.message,
      );
    } on MissingPluginException {
      throw const OcrException(OcrErrorCode.failed, 'no engine');
    }
  }

  /// The layout of the second reading (no foot strip is asked for), or null.
  OcrLayout? _secondLayout(Map<String, Object?>? reply, OcrImage image) {
    final hocr = reply?['hocr'];
    if (hocr is! String || hocr.isEmpty) return null;
    try {
      final layout = parseHocr(
        hocr,
        pageWidth: image.width,
        pageHeight: image.height,
      );
      return layout.isEmpty ? null : layout;
    } on Object {
      return null;
    }
  }

  /// The layout of the reply, or null when it carries none (a measurement call)
  /// or what it carries cannot be read: the text is good without it.
  OcrLayout? _layoutOf(Map<String, Object?>? reply, OcrImage image) {
    final hocr = reply?['hocr'];
    if (hocr is! String || hocr.isEmpty) return null;
    try {
      var layout = parseHocr(
        hocr,
        pageWidth: image.width,
        pageHeight: image.height,
      );
      final foot = reply?['marginHocr'];
      final top = reply?['marginTop'];
      if (foot is String && foot.isNotEmpty && top is num) {
        layout = MarginPass.merge(layout, parseHocr(foot), top.toInt());
      }
      return layout.isEmpty ? null : layout;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> cancel() {
    _cancels++;
    return _quiet('cancel');
  }

  @override
  Future<void> close() => _quiet('close');

  @override
  Future<void> keepAwake(bool on) => _quiet('keepAwake', {'on': on});

  Future<void> _quiet(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on PlatformException {
      // Nothing to undo: the engine is already stopped.
    } on MissingPluginException {
      // No engine (a test or a desktop run).
    }
  }
}

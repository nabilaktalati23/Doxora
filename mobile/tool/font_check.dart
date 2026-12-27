// A font specimen for checking Readex Pro on a real phone. A developer tool,
// not part of the app: it has no route in the app and nothing imports it.
//
//   flutter run -t tool/font_check.dart -d <device>
//
// It shows the bundled font in English, Turkish and Arabic, at every weight
// and every step of the type scale, next to the system font, using the same
// text styles the theme task (P2-T5) will use.
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:flutter/widgets.dart';

void main() => runApp(const FontCheckApp());

const String _english = 'Your documents stay on this phone.';
const String _turkish = 'Belgeleriniz bu telefonda kalır.';
const String _arabic = 'مستنداتك تبقى على هذا الهاتف.';

const String _turkishLetters = 'Çalışkan öğrenci İstanbul’da: ığüşöç ĞÜŞİÖÇ';
const String _arabicJoining = 'الحروف المتصلة: بيت بنت ثبت يبتسم ولا لأن';
const String _arabicMarks = 'مُسْتَنَدَاتُكَ آمِنَةٌ';
const String _digits = '0123456789  ٠١٢٣٤٥٦٧٨٩';

class FontCheckApp extends StatelessWidget {
  const FontCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: DoxoraPalette.petrol700,
      debugShowCheckedModeBanner: false,
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, animation, secondary) => builder(context),
      ),
      home: const _Specimen(),
    );
  }
}

class _Specimen extends StatelessWidget {
  const _Specimen();

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final colors = dark ? DoxoraColors.dark : DoxoraColors.light;
    final latin = DoxoraTextStyles(arabic: false);
    final arabic = DoxoraTextStyles(arabic: true);
    TextStyle ink(TextStyle s) => s.copyWith(color: colors.textPrimary);
    TextStyle quiet(TextStyle s) => s.copyWith(color: colors.textSecondary);

    final children = <Widget>[
      Text('Readex Pro on this phone', style: ink(latin.display)),
      const SizedBox(height: DoxoraSpacing.s1),
      Text(
        'Bundled font, no download. The same text styles the theme will use.',
        style: quiet(latin.bodySmall),
      ),
      _heading('Weights', latin, colors),
      for (final (name, weight) in [
        ('400 regular', DoxoraFontWeights.regular),
        ('500 medium', DoxoraFontWeights.medium),
        ('600 semibold', DoxoraFontWeights.semibold),
        ('700 bold', DoxoraFontWeights.bold),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: DoxoraSpacing.s2),
          child: Text(
            'Doxora  Belgeler  المستندات  $name',
            style: ink(latin.headline).copyWith(fontWeight: weight),
          ),
        ),
      _heading('English', latin, colors),
      ..._scaleRows(latin, _english, colors, 'en'),
      _heading('Türkçe', latin, colors),
      ..._scaleRows(latin, _turkish, colors, 'tr'),
      Padding(
        padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
        child: Text(_turkishLetters, style: ink(latin.reading)),
      ),
      _heading('العربية', latin, colors),
      Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ..._scaleRows(arabic, _arabic, colors, 'ar'),
            Padding(
              padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
              child: Text(_arabicJoining, style: ink(arabic.reading)),
            ),
            Padding(
              padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
              child: Text(_arabicMarks, style: ink(arabic.reading)),
            ),
          ],
        ),
      ),
      _heading('Digits', latin, colors),
      Text(_digits, style: ink(latin.title)),
      _heading('Against the system font', latin, colors),
      Text('Readex Pro', style: quiet(latin.caption)),
      Text('$_english  $_turkish', style: ink(latin.body)),
      Directionality(
        textDirection: TextDirection.rtl,
        child: Text(_arabic, style: ink(arabic.body)),
      ),
      const SizedBox(height: DoxoraSpacing.s3),
      Text('System font', style: quiet(latin.caption)),
      Text(
        '$_english  $_turkish',
        // inherit: false and the generic family, so the root DefaultTextStyle
        // (Readex Pro) does not reach this line and the phone's own sans-serif
        // font is drawn.
        style: TextStyle(
          inherit: false,
          fontFamily: 'sans-serif',
          fontSize: 15,
          height: 22 / 15,
          color: colors.textPrimary,
        ),
      ),
      Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          _arabic,
          style: TextStyle(
            inherit: false,
            fontFamily: 'sans-serif',
            fontSize: 16,
            height: 25.3 / 16,
            color: colors.textPrimary,
          ),
        ),
      ),
      const SizedBox(height: DoxoraSpacing.s10),
    ];

    return ColoredBox(
      color: colors.bgCanvas,
      child: DefaultTextStyle(
        style: ink(latin.body),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(DoxoraSizes.gutter),
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _heading(String text, DoxoraTextStyles latin, DoxoraColorSet colors) {
    return Padding(
      padding: const EdgeInsets.only(
        top: DoxoraSpacing.s6,
        bottom: DoxoraSpacing.s2,
      ),
      child: Text(
        text,
        style: latin.title.copyWith(color: colors.brandPrimary),
      ),
    );
  }

  /// One row per step of the type scale, labelled with its size and line
  /// height as they are drawn (so Arabic shows its adjusted values).
  List<Widget> _scaleRows(
    DoxoraTextStyles styles,
    String sample,
    DoxoraColorSet colors,
    String language,
  ) {
    final steps = <(String, TextStyle)>[
      ('display', styles.display),
      ('title', styles.title),
      ('headline', styles.headline),
      ('body', styles.body),
      ('reading', styles.reading),
      ('bodySmall', styles.bodySmall),
      ('labelLarge', styles.labelLarge),
      ('label', styles.label),
      ('caption', styles.caption),
    ];
    final labelStyle = DoxoraTextStyles(arabic: false).caption
        .copyWith(color: colors.textSecondary);
    return [
      for (final (name, style) in steps)
        Padding(
          padding: const EdgeInsets.only(bottom: DoxoraSpacing.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '$language $name  ${_trim(style.fontSize!)} / '
                  '${_trim(style.height! * style.fontSize!)}  w${style.fontWeight!.value}',
                  style: labelStyle,
                ),
              ),
              Text(sample, style: style.copyWith(color: colors.textPrimary)),
            ],
          ),
        ),
    ];
  }

  static String _trim(double value) {
    final text = value.toStringAsFixed(1);
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }
}

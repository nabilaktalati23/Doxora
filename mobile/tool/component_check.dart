// A sheet of the core components for looking at them, and touching them, on a
// real phone. A developer tool, not part of the app: nothing imports it and it
// adds no screen.
//
//   flutter run -t tool/component_check.dart -d <device>
//
// It shows the five list components of P2-T8b (document thumbnail, document row,
// highlighted text, grouped list, section header) with made-up documents, in
// every case worth looking at (long text, empty values, a picture that fails),
// then the snackbar with Undo, the dialog for a permanent delete, the bottom
// sheet and the progress bar of P2-T8c, the empty and error states, the banner,
// the skeleton and the scan frame of P2-T8d, then the components of P2-T8a for
// comparison. A bar at the top switches
// between light and dark and between English, Turkish and Arabic (right to
// left). No document is stored or read, and nothing is saved.
import 'dart:async';
import 'dart:typed_data';

import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/components/doxora_document_row.dart';
import 'package:document_app/core/design/components/doxora_document_thumbnail.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_grouped_list.dart';
import 'package:document_app/core/design/components/doxora_highlighted_text.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_scan_frame.dart';
import 'package:document_app/core/design/components/doxora_search_field.dart';
import 'package:document_app/core/design/components/doxora_section_header.dart';
import 'package:document_app/core/design/components/doxora_segmented_control.dart';
import 'package:document_app/core/design/components/doxora_skeleton.dart';
import 'package:document_app/core/design/components/doxora_slider.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/components/doxora_switch.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_pages.dart';

void main() => runApp(const ComponentCheckApp());

/// The words of one language on the sheet.
class _Words {
  const _Words({
    required this.title,
    required this.save,
    required this.share,
    required this.cancel,
    required this.merge,
    required this.settings,
    required this.more,
    required this.chips,
    required this.strengths,
    required this.fileName,
    required this.fileHint,
    required this.error,
    required this.search,
    required this.clear,
    required this.shadows,
    required this.contrast,
  });

  final String title;
  final String save;
  final String share;
  final String cancel;
  final String merge;
  final String settings;
  final String more;
  final List<String> chips;
  final List<String> strengths;
  final String fileName;
  final String fileHint;
  final String error;
  final String search;
  final String clear;
  final String shadows;
  final String contrast;
}

const _english = _Words(
  title: 'Doxora components',
  save: 'Save as PDF',
  share: 'Share',
  cancel: 'Cancel',
  merge: 'Merge',
  settings: 'Settings',
  more: 'More',
  chips: ['PDF', 'Images', 'Scans', 'Last 7 days'],
  strengths: ['Light', 'Balanced', 'Strong'],
  fileName: 'File name',
  fileHint: 'Contract',
  error: 'A file with this name exists',
  search: 'Search names and document text',
  clear: 'Clear',
  shadows: 'Remove shadows',
  contrast: 'Contrast',
);

const _arabic = _Words(
  title: 'مكوّنات دوكسورا',
  save: 'حفظ كملف PDF',
  share: 'مشاركة',
  cancel: 'إلغاء',
  merge: 'دمج',
  settings: 'الإعدادات',
  more: 'المزيد',
  chips: ['PDF', 'صور', 'مسوحات', 'آخر 7 أيام'],
  strengths: ['خفيف', 'متوازن', 'قوي'],
  fileName: 'اسم الملف',
  fileHint: 'عقد',
  error: 'يوجد ملف بهذا الاسم',
  search: 'ابحث في الأسماء ونصوص المستندات',
  clear: 'مسح',
  shadows: 'إزالة الظلال',
  contrast: 'التباين',
);

const _turkish = _Words(
  title: 'Doxora bileşenleri',
  save: 'PDF olarak kaydet',
  share: 'Paylaş',
  cancel: 'İptal',
  merge: 'Birleştir',
  settings: 'Ayarlar',
  more: 'Diğer',
  chips: ['PDF', 'Görseller', 'Taramalar', 'Son 7 gün'],
  strengths: ['Hafif', 'Dengeli', 'Güçlü'],
  fileName: 'Dosya adı',
  fileHint: 'Sözleşme',
  error: 'Bu adda bir dosya var',
  search: 'Adlarda ve belge metninde ara',
  clear: 'Temizle',
  shadows: 'Gölgeleri kaldır',
  contrast: 'Kontrast',
);

const _words = {'en': _english, 'tr': _turkish, 'ar': _arabic};

/// The made-up sample documents of the lists, one language.
class _Copy {
  const _Copy({
    required this.recent,
    required this.seeAll,
    required this.contract,
    required this.invoice,
    required this.long,
    required this.pages,
    required this.size,
    required this.searchable,
    required this.more,
    required this.snippet,
    required this.match,
    required this.longText,
    required this.organise,
    required this.merge,
    required this.split,
    required this.compress,
    required this.longLabel,
  });

  final String recent;
  final String seeAll;
  final String contract;
  final String invoice;
  final String long;
  final String pages;
  final String size;
  final String searchable;
  final String more;
  final String snippet;

  /// The word marked in [snippet] and [longText].
  final String match;
  final String longText;
  final String organise;
  final String merge;
  final String split;
  final String compress;
  final String longLabel;
}

const _copy = {
  'en': _Copy(
    recent: 'Recent',
    seeAll: 'See all',
    contract: 'Rental contract',
    invoice: 'Invoice March 2026',
    long: 'Rental contract of the flat on the second floor, signed copy, final version',
    pages: '3 pages',
    size: '1.2 MB',
    searchable: 'Searchable',
    more: 'More actions',
    snippet: 'The tenant pays the rent on the first day of each month.',
    match: 'rent',
    longText: 'The tenant pays the rent on the first day of each month. Late rent is charged a fee, and the rent may rise once a year by the agreed rate, never above the rent of the same flat in the building.',
    organise: 'Organise',
    merge: 'Merge PDFs',
    split: 'Split a PDF',
    compress: 'Compress a PDF to a smaller size',
    longLabel: 'Compress a PDF to a smaller size without changing how its pages look when printed on paper',
  ),
  'tr': _Copy(
    recent: 'Son kullanılanlar',
    seeAll: 'Tümünü gör',
    contract: 'Kira sözleşmesi',
    invoice: 'Mart 2026 faturası',
    long: 'İkinci kattaki dairenin kira sözleşmesi, imzalı nüsha, son sürüm, ıslak imzalı',
    pages: '3 sayfa',
    size: '1,2 MB',
    searchable: 'Aranabilir',
    more: 'Diğer işlemler',
    snippet: 'Kiracı kirayı her ayın ilk günü öder.',
    match: 'kira',
    longText: 'Kiracı kirayı her ayın ilk günü öder. Geciken kira için ücret alınır ve kira bedeli yılda bir kez, kararlaştırılan oranla artabilir; bu artış binadaki aynı dairenin kirasından fazla olamaz.',
    organise: 'Düzenle',
    merge: 'PDF birleştir',
    split: 'PDF böl',
    compress: 'PDF dosyasını daha küçük boyuta sıkıştır',
    longLabel: 'PDF dosyasını, sayfalarının kâğıda basıldığında görünüşünü değiştirmeden daha küçük boyuta sıkıştır',
  ),
  'ar': _Copy(
    recent: 'الأحدث',
    seeAll: 'عرض الكل',
    contract: 'عقد الإيجار',
    invoice: 'فاتورة آذار 2026',
    long: 'عقد إيجار الشقة في الطابق الثاني، النسخة الموقعة، الصيغة النهائية',
    pages: '3 صفحات',
    size: '1.2 ميغابايت',
    searchable: 'قابل للبحث',
    more: 'المزيد من الإجراءات',
    snippet: 'يدفع المستأجر الإيجار في اليوم الأول من كل شهر.',
    match: 'الإيجار',
    longText: 'يدفع المستأجر الإيجار في اليوم الأول من كل شهر. يُفرض رسم على تأخير الإيجار، ويجوز أن يرتفع الإيجار مرة في السنة بالنسبة المتفق عليها، على ألا يزيد على إيجار الشقة نفسها في المبنى.',
    organise: 'تنظيم',
    merge: 'دمج ملفات PDF',
    split: 'تقسيم ملف PDF',
    compress: 'ضغط ملف PDF إلى حجم أصغر',
    longLabel:
        'ضغط ملف PDF إلى حجم أصغر دون تغيير شكل صفحاته عند طباعتها على الورق',
  ),
};

/// Every place [word] occurs in [text], as ranges to mark.
List<TextRange> _ranges(String text, String word) {
  final found = <TextRange>[];
  for (
    var at = text.indexOf(word);
    at >= 0;
    at = text.indexOf(word, at + word.length)
  ) {
    found.add(TextRange(start: at, end: at + word.length));
  }
  return found;
}

/// A picture that cannot be decoded, for the thumbnails that fail. One
/// instance, so a rebuild of the sheet does not try to decode it again.
final _broken = MemoryImage(Uint8List(0));

class ComponentCheckApp extends StatefulWidget {
  const ComponentCheckApp({super.key});

  @override
  State<ComponentCheckApp> createState() => _ComponentCheckAppState();
}

class _ComponentCheckAppState extends State<ComponentCheckApp> {
  // Starts as the phone is, light or dark; nothing is saved.
  bool _dark =
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
      Brightness.dark;
  String _language = 'en';

  @override
  Widget build(BuildContext context) {
    final locale = Locale(_language);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('tr'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: DoxoraTheme.light(locale),
      darkTheme: DoxoraTheme.dark(locale),
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      home: _Sheet(
        dark: _dark,
        language: _language,
        onDark: (v) => setState(() => _dark = v),
        onLanguage: (v) => setState(() => _language = v),
      ),
    );
  }
}

class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.dark,
    required this.language,
    required this.onDark,
    required this.onLanguage,
  });

  final bool dark;
  final String language;
  final ValueChanged<bool> onDark;
  final ValueChanged<String> onLanguage;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  String _last = '-';

  /// Null until the pages are drawn; the thumbnails are empty until then.
  SamplePages? _pages;

  // The interaction samples.
  bool _banner = false;
  int _skeletonRun = 0;
  bool _gone = false;
  double _progress = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    renderSamplePages().then((pages) {
      if (mounted) setState(() => _pages = pages);
    });
  }

  void _touch(String what) => setState(() => _last = what);

  /// Deletes the sample row and offers Undo for 4 seconds.
  void _delete(_Interact x) {
    setState(() => _gone = true);
    showDoxoraSnackbar(
      context,
      message: x.deleted,
      actionLabel: x.undo,
      onAction: () => setState(() => _gone = false),
    ).then((outcome) {
      if (mounted) _touch('snackbar: ${outcome.name}');
    });
  }

  Future<void> _confirm(_Interact x) async {
    final yes = await showDoxoraDeleteDialog(
      context,
      title: x.dialogTitle,
      message: x.dialogMessage,
      confirmLabel: x.confirm,
      cancelLabel: x.cancel,
    );
    if (mounted) _touch(yes ? 'dialog: deleted for good' : 'dialog: cancelled');
  }

  Future<void> _export(_Interact x) async {
    final choice = await showDoxoraBottomSheet<String>(
      context,
      title: x.exportTitle,
      builder: (_) => _ExportSheet(words: x),
    );
    if (mounted) _touch('sheet: ${choice ?? 'closed'}');
  }

  Future<void> _longList(_Interact x, _Copy c) async {
    final choice = await showDoxoraBottomSheet<String>(
      context,
      title: x.longSheet,
      builder: (sheet) => DoxoraGroupedList(
        children: [
          for (var i = 1; i <= 30; i++)
            DoxoraGroupRow(
              icon: DoxoraIcons.file,
              label: '$i. ${c.long}',
              onTap: () => Navigator.of(sheet).pop('row $i'),
            ),
        ],
      ),
    );
    if (mounted) _touch('sheet: ${choice ?? 'closed'}');
  }

  /// Counts 12 pages, one every 600 ms.
  void _start() {
    _timer?.cancel();
    setState(() => _progress = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 600), (timer) {
      setState(() => _progress = (_progress + 1 / 12).clamp(0.0, 1.0));
      if (_progress >= 1) {
        timer.cancel();
        _touch('progress: done');
      }
    });
  }

  void _stop() {
    _timer?.cancel();
    setState(() => _progress = 0);
    _touch('progress: cancelled');
  }

  /// A name or a note for the developer, in English whatever the language
  /// chosen, and always left to right at the left edge.
  Widget _label(String text, {bool part = false}) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        DoxoraSizes.gutter,
        part ? DoxoraSpacing.s8 : DoxoraSpacing.s3,
        DoxoraSizes.gutter,
        DoxoraSpacing.s1,
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            style: part
                ? styles.title.copyWith(color: colors.brandPrimary)
                : styles.bodySmall.copyWith(color: colors.textTertiary),
          ),
        ),
      ),
    );
  }

  Widget _panel() {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        DoxoraSizes.gutter,
        DoxoraSpacing.s2,
        DoxoraSizes.gutter,
        DoxoraSpacing.s2,
      ),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        border: Border(
          bottom: BorderSide(
            color: colors.borderSubtle,
            width: DoxoraSizes.outlineWidth,
          ),
        ),
      ),
      // The controls never flip, so they stay where they are in Arabic.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DoxoraSegmentedControl<bool>(
                    segments: const [
                      DoxoraSegment(value: false, label: 'Light'),
                      DoxoraSegment(value: true, label: 'Dark'),
                    ],
                    selected: widget.dark,
                    onChanged: widget.onDark,
                  ),
                ),
                const SizedBox(width: DoxoraSpacing.s2),
                Expanded(
                  flex: 3,
                  child: DoxoraSegmentedControl<String>(
                    segments: const [
                      DoxoraSegment(value: 'en', label: 'English'),
                      DoxoraSegment(value: 'tr', label: 'Türkçe'),
                      DoxoraSegment(value: 'ar', label: 'العربية'),
                    ],
                    selected: widget.language,
                    onChanged: widget.onLanguage,
                  ),
                ),
              ],
            ),
            const SizedBox(height: DoxoraSpacing.s1),
            Text(
              'Last touch: $_last',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.bodySmall.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  DoxoraDocumentRow _row(
    _Copy c, {
    required String title,
    required Widget thumbnail,
    List<String>? meta,
    bool searchable = false,
    String? snippet,
    List<TextRange> highlights = const [],
  }) => DoxoraDocumentRow(
    title: title,
    thumbnail: thumbnail,
    meta: meta ?? [c.pages, c.size],
    searchableLabel: searchable ? c.searchable : null,
    snippet: snippet,
    highlights: highlights,
    onTap: () => _touch('row "$title"'),
    onMore: () => _touch('more of "$title"'),
    moreLabel: c.more,
  );

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final c = _copy[widget.language]!;
    final x = _interact[widget.language]!;
    final s = _states[widget.language]!;
    final running = _timer?.isActive ?? false;
    final w = _words[widget.language]!;
    const page = DoxoraDocumentThumbnail(child: _SamplePage());
    DoxoraDocumentThumbnail of(SamplePage? sample) => sample == null
        ? const DoxoraDocumentThumbnail()
        : DoxoraDocumentThumbnail.image(sample.provider);
    final pages = _pages;
    final body = styles.body.copyWith(color: colors.textPrimary);
    Widget padded(Widget child, {double top = DoxoraSpacing.s1}) => Padding(
      padding: EdgeInsets.fromLTRB(
        DoxoraSizes.gutter,
        top,
        DoxoraSizes.gutter,
        0,
      ),
      child: child,
    );
    Widget thumb(Widget thumbnail, String name) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        thumbnail,
        const SizedBox(height: DoxoraSpacing.s1),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            name,
            style: styles.bodySmall.copyWith(color: colors.textTertiary),
          ),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _panel(),
            Expanded(
              child: ListView(
                children: [
                  padded(
                    Text(
                      w.title,
                      style: styles.display.copyWith(color: colors.textPrimary),
                    ),
                    top: DoxoraSpacing.s4,
                  ),
                  _label(
                    'P2-T8b, temporary preview with made-up documents. Light/Dark and the language are above; nothing is saved.',
                  ),

                  _label('1. Document thumbnail', part: true),
                  padded(
                    Wrap(
                      spacing: DoxoraSpacing.s4,
                      runSpacing: DoxoraSpacing.s3,
                      children: [
                        thumb(page, 'page'),
                        thumb(of(pages?.english), 'English page'),
                        thumb(of(pages?.invoice), 'invoice'),
                        thumb(of(pages?.arabic), 'Arabic page'),
                        thumb(of(pages?.receipt), 'wide page'),
                        thumb(DoxoraDocumentThumbnail.image(_broken), 'broken'),
                        thumb(const DoxoraDocumentThumbnail(), 'empty'),
                      ],
                    ),
                  ),
                  _label(
                    'Four pages drawn in the app, none of them 3 by 4: the thumbnail crops them (from the top; the wide one from the middle) and never squeezes them. The wide page has a round circle and a square. The paper never mirrors and is dimmed in dark. A picture that cannot load shows a file icon.',
                  ),

                  _label('2. Document row', part: true),
                  DoxoraSectionHeader(
                    title: c.recent,
                    actionLabel: c.seeAll,
                    onAction: () => _touch('see all'),
                  ),
                  _label('Page, two facts, searchable'),
                  _row(c, title: c.contract, thumbnail: page, searchable: true),
                  _label('English document: its text runs left to right'),
                  _row(
                    c,
                    title: 'Rental agreement',
                    thumbnail: of(pages?.english),
                    searchable: true,
                    snippet: _copy['en']!.snippet,
                    highlights: _ranges(
                      _copy['en']!.snippet,
                      _copy['en']!.match,
                    ),
                  ),
                  _label('Invoice'),
                  _row(
                    c,
                    title: 'Invoice 2026-031',
                    thumbnail: of(pages?.invoice),
                  ),
                  _label('Arabic document: its text runs right to left'),
                  _row(
                    c,
                    title: 'عقد إيجار',
                    thumbnail: of(pages?.arabic),
                    searchable: true,
                    snippet: _copy['ar']!.snippet,
                    highlights: _ranges(
                      _copy['ar']!.snippet,
                      _copy['ar']!.match,
                    ),
                  ),
                  _label('Wide page: the thumbnail shows its middle'),
                  _row(c, title: 'Receipt', thumbnail: of(pages?.receipt)),
                  _label('Picture that fails to load'),
                  _row(
                    c,
                    title: c.invoice,
                    thumbnail: DoxoraDocumentThumbnail.image(_broken),
                  ),
                  _label('Very long title: one line, then cut'),
                  _row(c, title: c.long, thumbnail: page, searchable: true),
                  _label('Search result: the match is marked'),
                  _row(
                    c,
                    title: c.contract,
                    thumbnail: page,
                    snippet: c.snippet,
                    highlights: _ranges(c.snippet, c.match),
                  ),
                  _label('Search result: long text, several marks, two lines'),
                  _row(
                    c,
                    title: c.long,
                    thumbnail: page,
                    searchable: true,
                    snippet: c.longText,
                    highlights: _ranges(c.longText, c.match),
                  ),
                  _label('Empty title'),
                  _row(c, title: '', thumbnail: page),
                  _label('No facts'),
                  _row(c, title: c.contract, thumbnail: page, meta: const []),
                  _label('Many facts: they wrap'),
                  _row(
                    c,
                    title: c.contract,
                    thumbnail: page,
                    searchable: true,
                    meta: [c.pages, c.size, '2026-03-12', 'PDF', 'A4'],
                  ),
                  _label('No page drawn on the thumbnail'),
                  _row(
                    c,
                    title: c.invoice,
                    thumbnail: const DoxoraDocumentThumbnail(),
                  ),

                  _label('3. Highlighted text', part: true),
                  padded(
                    DoxoraHighlightedText(
                      text: c.snippet,
                      highlights: _ranges(c.snippet, c.match),
                      style: body,
                    ),
                  ),
                  _label('Long text with no line limit: it wraps in full'),
                  padded(
                    DoxoraHighlightedText(
                      text: c.longText,
                      highlights: _ranges(c.longText, c.match),
                      style: body,
                    ),
                  ),
                  _label('The same, two lines at most'),
                  padded(
                    DoxoraHighlightedText(
                      text: c.longText,
                      highlights: _ranges(c.longText, c.match),
                      style: body,
                      maxLines: 2,
                    ),
                  ),
                  _label(
                    'Reversed, empty and out-of-bounds ranges are ignored; the one valid mark shows',
                  ),
                  padded(
                    DoxoraHighlightedText(
                      text: c.snippet,
                      highlights: [
                        const TextRange(start: 20, end: 10),
                        const TextRange(start: 5, end: 5),
                        const TextRange(start: 0, end: 9999),
                        ..._ranges(c.snippet, c.match),
                      ],
                      style: body,
                    ),
                  ),

                  _label('4. Grouped list', part: true),
                  DoxoraGroupedList(
                    title: c.organise,
                    children: [
                      DoxoraGroupRow(
                        icon: DoxoraIcons.merge,
                        label: c.merge,
                        onTap: () => _touch('group "${c.merge}"'),
                      ),
                      DoxoraGroupRow(
                        icon: DoxoraIcons.split,
                        label: c.split,
                        onTap: () => _touch('group "${c.split}"'),
                      ),
                      DoxoraGroupRow(
                        icon: DoxoraIcons.compress,
                        label: c.compress,
                        onTap: () => _touch('group "${c.compress}"'),
                      ),
                      DoxoraGroupRow(
                        icon: DoxoraIcons.reorder,
                        label: c.merge,
                        onTap: null,
                      ),
                    ],
                  ),
                  _label('No title, one row with a very long label'),
                  DoxoraGroupedList(
                    children: [
                      DoxoraGroupRow(
                        icon: DoxoraIcons.compress,
                        label: c.longLabel,
                        onTap: () => _touch('group long label'),
                      ),
                    ],
                  ),
                  _label('A group with no rows draws nothing (the next line)'),
                  DoxoraGroupedList(title: c.organise, children: const []),

                  _label('5. Section header', part: true),
                  DoxoraSectionHeader(
                    title: c.recent,
                    actionLabel: c.seeAll,
                    onAction: () => _touch('see all'),
                  ),
                  _label('Without a link'),
                  DoxoraSectionHeader(title: c.organise),
                  _label('Very long title and link'),
                  DoxoraSectionHeader(
                    title: c.long,
                    actionLabel: c.longLabel,
                    onAction: () => _touch('long link'),
                  ),

                  _label(
                    '6. Snackbar, dialog, bottom sheet, progress',
                    part: true,
                  ),
                  _label(
                    'Snackbar with Undo: delete the sample, then press Undo, or wait 4 seconds',
                  ),
                  if (!_gone)
                    _row(
                      c,
                      title: c.contract,
                      thumbnail: page,
                      searchable: true,
                    ),
                  padded(
                    Wrap(
                      spacing: DoxoraSpacing.s2,
                      runSpacing: DoxoraSpacing.s2,
                      children: [
                        DoxoraButton(
                          label: x.delete,
                          kind: DoxoraButtonKind.tonal,
                          onPressed: _gone ? null : () => _delete(x),
                        ),
                        if (_gone)
                          DoxoraButton(
                            label: x.restore,
                            kind: DoxoraButtonKind.text,
                            onPressed: () => setState(() => _gone = false),
                          ),
                      ],
                    ),
                  ),
                  _label(
                    'Dialog, for a permanent delete only: Cancel is in focus; tap outside or go back to cancel',
                  ),
                  padded(
                    DoxoraButton(
                      label: x.permanent,
                      kind: DoxoraButtonKind.tonal,
                      onPressed: () => _confirm(x),
                    ),
                  ),
                  _label(
                    'Bottom sheet: the export sheet; and a long list that scrolls. Drag down, tap outside or go back to close',
                  ),
                  padded(
                    Wrap(
                      spacing: DoxoraSpacing.s2,
                      runSpacing: DoxoraSpacing.s2,
                      children: [
                        DoxoraButton(
                          label: x.export,
                          kind: DoxoraButtonKind.tonal,
                          onPressed: () => _export(x),
                        ),
                        DoxoraButton(
                          label: x.longSheet,
                          kind: DoxoraButtonKind.tonal,
                          onPressed: () => _longList(x, c),
                        ),
                      ],
                    ),
                  ),
                  _label(
                    'Progress: 12 pages, one every 0.6 s; Cancel stops it',
                  ),
                  padded(
                    DoxoraProgress(
                      value: _progress,
                      label: running
                          ? x.processing.replaceAll(
                              '{n}',
                              '${(_progress * 12).round() + 1}',
                            )
                          : (_progress >= 1 ? x.done : x.ready),
                      cancelLabel: running ? x.cancel : null,
                      onCancel: running ? _stop : null,
                    ),
                  ),
                  padded(
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DoxoraButton(
                        label: x.start,
                        kind: DoxoraButtonKind.tonal,
                        onPressed: running ? null : _start,
                      ),
                    ),
                    top: DoxoraSpacing.s3,
                  ),

                  _label(
                    '7. Empty and error states, banner, skeleton, scan frame',
                    part: true,
                  ),
                  _label('Empty state: nothing to list; the action fills it'),
                  SizedBox(
                    height: 340,
                    child: DoxoraEmptyState(
                      icon: DoxoraIcons.folder,
                      title: s.emptyTitle,
                      message: s.emptyMessage,
                      actionLabel: s.emptyAction,
                      onAction: () => _touch('empty state: action'),
                    ),
                  ),
                  _label(
                    'Empty state with no action (a search that found nothing)',
                  ),
                  SizedBox(
                    height: 260,
                    child: DoxoraEmptyState(
                      icon: DoxoraIcons.search,
                      title: s.searchTitle,
                      message: s.searchMessage,
                    ),
                  ),
                  _label('Error state: what went wrong, and how to go on'),
                  SizedBox(
                    height: 340,
                    child: DoxoraErrorState(
                      title: s.errorTitle,
                      message: s.errorMessage,
                      actionLabel: s.retry,
                      onAction: () => _touch('error state: try again'),
                    ),
                  ),
                  _label(
                    'Banner: slides in, stays until it is closed; the buttons answer',
                  ),
                  padded(
                    DoxoraButton(
                      label: s.showBanner,
                      kind: DoxoraButtonKind.tonal,
                      onPressed: _banner
                          ? null
                          : () => setState(() => _banner = true),
                    ),
                  ),
                  if (_banner)
                    padded(
                      DoxoraBanner(
                        title: s.bannerTitle,
                        message: s.bannerMessage,
                        actionLabel: s.retry,
                        onAction: () => _touch('banner: try again'),
                        dismissLabel: s.dismiss,
                        onDismiss: () {
                          setState(() => _banner = false);
                          _touch('banner: closed');
                        },
                      ),
                      top: DoxoraSpacing.s3,
                    ),
                  _label(
                    'Skeleton: three slow pulses, then it keeps still; it does not move with reduced motion',
                  ),
                  DoxoraSkeletonList(
                    key: ValueKey(_skeletonRun),
                    semanticLabel: s.loading,
                    count: 3,
                  ),
                  padded(
                    DoxoraButton(
                      label: s.reload,
                      kind: DoxoraButtonKind.tonal,
                      onPressed: () => setState(() => _skeletonRun++),
                    ),
                    top: DoxoraSpacing.s3,
                  ),
                  _label(
                    'Scan frame, only a picture: searching (dashed), found (Amber), locked (green)',
                  ),
                  padded(_ScanPanel(pageFound: s.pageFound)),
                  _label('Corner brackets of the scan card on Home'),
                  padded(
                    ClipRRect(
                      borderRadius: BorderRadius.circular(DoxoraRadius.xl),
                      child: Container(
                        height: 124,
                        color: colors.brandHero,
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsetsDirectional.only(
                          start: DoxoraSpacing.s6,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const DoxoraCornerBrackets(),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                s.heroTitle,
                                style: styles.title.copyWith(
                                  color: colors.brandOnHero,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  _label(
                    'Earlier components (P2-T8a), for comparison',
                    part: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(DoxoraSizes.gutter),
                    child: _Group(words: w),
                  ),
                  const SizedBox(height: DoxoraSpacing.s10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The words of the interaction samples, one language.
class _Interact {
  const _Interact({
    required this.delete,
    required this.deleted,
    required this.undo,
    required this.restore,
    required this.permanent,
    required this.dialogTitle,
    required this.dialogMessage,
    required this.confirm,
    required this.cancel,
    required this.export,
    required this.exportTitle,
    required this.pdf,
    required this.images,
    required this.estimate,
    required this.save,
    required this.longSheet,
    required this.start,
    required this.processing,
    required this.ready,
    required this.done,
  });

  final String delete;
  final String deleted;
  final String undo;
  final String restore;
  final String permanent;
  final String dialogTitle;
  final String dialogMessage;
  final String confirm;
  final String cancel;
  final String export;
  final String exportTitle;
  final String pdf;
  final String images;
  final String estimate;
  final String save;
  final String longSheet;
  final String start;

  /// "{n}" stands for the page.
  final String processing;
  final String ready;
  final String done;
}

const _interact = {
  'en': _Interact(
    delete: 'Delete the sample document',
    deleted: 'Document deleted',
    undo: 'Undo',
    restore: 'Bring the sample back',
    permanent: 'Delete for good…',
    dialogTitle: 'Delete for good?',
    dialogMessage: 'The document and its pages are removed from this phone. This cannot be undone.',
    confirm: 'Delete',
    cancel: 'Cancel',
    export: 'Export…',
    exportTitle: 'Export',
    pdf: 'PDF',
    images: 'Images',
    estimate: 'About 1.2 MB',
    save: 'Save',
    longSheet: 'Long list…',
    start: 'Start',
    processing: 'Processing page {n} of 12',
    ready: 'Ready',
    done: 'Done',
  ),
  'tr': _Interact(
    delete: 'Örnek belgeyi sil',
    deleted: 'Belge silindi',
    undo: 'Geri al',
    restore: 'Örneği geri getir',
    permanent: 'Kalıcı olarak sil…',
    dialogTitle: 'Kalıcı olarak silinsin mi?',
    dialogMessage:
        'Belge ve sayfaları bu telefondan kaldırılır. Bu işlem geri alınamaz.',
    confirm: 'Sil',
    cancel: 'Vazgeç',
    export: 'Dışa aktar…',
    exportTitle: 'Dışa aktar',
    pdf: 'PDF',
    images: 'Görseller',
    estimate: 'Yaklaşık 1,2 MB',
    save: 'Kaydet',
    longSheet: 'Uzun liste…',
    start: 'Başlat',
    processing: '12 sayfadan {n}. sayfa işleniyor',
    ready: 'Hazır',
    done: 'Bitti',
  ),
  'ar': _Interact(
    delete: 'احذف المستند التجريبي',
    deleted: 'تم حذف المستند',
    undo: 'تراجع',
    restore: 'أعد المستند التجريبي',
    permanent: 'حذف نهائي…',
    dialogTitle: 'حذف نهائي؟',
    dialogMessage:
        'يُزال المستند وصفحاته من هذا الهاتف. لا يمكن التراجع عن ذلك.',
    confirm: 'حذف',
    cancel: 'إلغاء',
    export: 'تصدير…',
    exportTitle: 'تصدير',
    pdf: 'PDF',
    images: 'صور',
    estimate: 'نحو 1.2 ميغابايت',
    save: 'حفظ',
    longSheet: 'قائمة طويلة…',
    start: 'ابدأ',
    processing: 'معالجة الصفحة {n} من 12',
    ready: 'جاهز',
    done: 'تم',
  ),
};

/// The words of the states samples, one language.
class _States {
  const _States({
    required this.emptyTitle,
    required this.emptyMessage,
    required this.emptyAction,
    required this.searchTitle,
    required this.searchMessage,
    required this.errorTitle,
    required this.errorMessage,
    required this.retry,
    required this.showBanner,
    required this.bannerTitle,
    required this.bannerMessage,
    required this.dismiss,
    required this.reload,
    required this.loading,
    required this.heroTitle,
    required this.pageFound,
  });

  final String emptyTitle;
  final String emptyMessage;
  final String emptyAction;
  final String searchTitle;
  final String searchMessage;
  final String errorTitle;
  final String errorMessage;
  final String retry;
  final String showBanner;
  final String bannerTitle;
  final String bannerMessage;
  final String dismiss;
  final String reload;
  final String loading;
  final String heroTitle;
  final String pageFound;
}

const _states = {
  'en': _States(
    emptyTitle: 'No documents yet',
    emptyMessage: 'Scan a page or open a PDF and it will be here.',
    emptyAction: 'Scan a document',
    searchTitle: 'Nothing found',
    searchMessage: 'No document has this word. Try another word.',
    errorTitle: 'Could not load your files',
    errorMessage: 'Check the storage of the phone, then try again.',
    retry: 'Try again',
    showBanner: 'Show the error banner',
    bannerTitle: 'Can\u2019t open the PDF',
    bannerMessage: 'It is protected with a password.',
    dismiss: 'Close the message',
    reload: 'Load again',
    loading: 'Loading',
    heroTitle: 'Scan a document',
    pageFound: 'Page found',
  ),
  'tr': _States(
    emptyTitle: 'Henüz belge yok',
    emptyMessage: 'Bir sayfa tara ya da bir PDF aç; burada görünür.',
    emptyAction: 'Belge tara',
    searchTitle: 'Hiçbir şey bulunamadı',
    searchMessage: 'Hiçbir belgede bu sözcük yok. Başka bir sözcük dene.',
    errorTitle: 'Dosyaların yüklenemedi',
    errorMessage: 'Telefonun depolamasını kontrol et, sonra tekrar dene.',
    retry: 'Tekrar dene',
    showBanner: 'Hata bandını göster',
    bannerTitle: 'PDF açılamıyor',
    bannerMessage: 'Dosya bir parolayla korunuyor.',
    dismiss: 'İletiyi kapat',
    reload: 'Yeniden yükle',
    loading: 'Yükleniyor',
    heroTitle: 'Belge tara',
    pageFound: 'Sayfa bulundu',
  ),
  'ar': _States(
    emptyTitle: 'لا توجد مستندات بعد',
    emptyMessage: 'امسح صفحة أو افتح ملف PDF وسيظهر هنا.',
    emptyAction: 'امسح مستنداً',
    searchTitle: 'لم يُعثر على شيء',
    searchMessage: 'لا يوجد مستند فيه هذه الكلمة. جرّب كلمة أخرى.',
    errorTitle: 'تعذّر تحميل ملفاتك',
    errorMessage: 'تحقّق من مساحة التخزين في الهاتف ثم حاول مرة أخرى.',
    retry: 'حاول مرة أخرى',
    showBanner: 'أظهر شريط الخطأ',
    bannerTitle: 'تعذّر فتح ملف PDF',
    bannerMessage: 'الملف محمي بكلمة مرور.',
    dismiss: 'أغلق الرسالة',
    reload: 'حمّل من جديد',
    loading: 'جارٍ التحميل',
    heroTitle: 'امسح مستنداً',
    pageFound: 'تم العثور على الصفحة',
  ),
};

/// The scan frame on the dark camera chrome: the three states side by side,
/// and a page seen at an angle. Only a picture for looking at.
class _ScanPanel extends StatelessWidget {
  const _ScanPanel({required this.pageFound});

  final String pageFound;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    Widget page(Widget frame) => Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: const EdgeInsets.all(DoxoraSpacing.s4),
          child: ColoredBox(color: DoxoraPalette.neutral200),
        ),
        frame,
      ],
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(DoxoraRadius.lg),
      child: ColoredBox(
        color: colors.scannerChrome,
        child: Padding(
          padding: const EdgeInsets.all(DoxoraSpacing.s4),
          // The camera does not mirror, so neither does the frame.
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final state in DoxoraScanFrameState.values)
                      SizedBox(
                        width: 92,
                        height: 124,
                        child: page(DoxoraScanFrame(state: state)),
                      ),
                  ],
                ),
                const SizedBox(height: DoxoraSpacing.s4),
                SizedBox(
                  width: 300,
                  height: 190,
                  child: page(
                    DoxoraScanFrame(
                      semanticLabel: pageFound,
                      corners: const [
                        Offset(40, 24),
                        Offset(262, 40),
                        Offset(246, 172),
                        Offset(24, 160),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The content of the export sheet: the design's own (a choice of format, the
/// size it will have, and two buttons), made of the components of P2-T8a.
class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.words});

  final _Interact words;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  String _format = 'pdf';

  @override
  Widget build(BuildContext context) {
    final w = widget.words;
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DoxoraSegmentedControl<String>(
            segments: [
              DoxoraSegment(value: 'pdf', label: w.pdf),
              DoxoraSegment(value: 'images', label: w.images),
            ],
            selected: _format,
            onChanged: (v) => setState(() => _format = v),
          ),
          const SizedBox(height: DoxoraSizes.sheetGap),
          Text(
            w.estimate,
            style: styles.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DoxoraSizes.sheetGap),
          Row(
            children: [
              Expanded(
                child: DoxoraButton(
                  label: w.cancel,
                  kind: DoxoraButtonKind.tonal,
                  size: DoxoraButtonSize.large,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: DoxoraSpacing.s2),
              Expanded(
                child: DoxoraButton(
                  label: w.save,
                  size: DoxoraButtonSize.large,
                  onPressed: () => Navigator.of(context).pop('save $_format'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A made-up first page for the samples: a few lines on white paper. Only for
/// this sheet; real pages come from the documents of a later phase.
class _SamplePage extends StatelessWidget {
  const _SamplePage();

  @override
  Widget build(BuildContext context) {
    final line = DoxoraColors.light.borderDefault;
    Widget bar(double width) => Container(
      width: width,
      height: DoxoraSpacing.s1,
      margin: const EdgeInsets.only(bottom: DoxoraSpacing.s1),
      color: line,
    );
    return Padding(
      padding: const EdgeInsets.all(DoxoraSpacing.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(DoxoraSpacing.s10),
          bar(DoxoraSpacing.s6),
          bar(DoxoraSpacing.s10),
          bar(DoxoraSpacing.s8),
        ],
      ),
    );
  }
}

class _Group extends StatefulWidget {
  const _Group({required this.words});

  final _Words words;

  @override
  State<_Group> createState() => _GroupState();
}

class _GroupState extends State<_Group> {
  late final List<bool> _chips = [true, false, false, false];
  int _strength = 1;
  bool _shadows = true;
  double _contrast = 0.62;
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Widget _heading(String text) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: DoxoraSpacing.s6,
        bottom: DoxoraSpacing.s2,
      ),
      child: Text(
        text,
        style: styles.title.copyWith(color: colors.brandPrimary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: DoxoraSpacing.s2,
          runSpacing: DoxoraSpacing.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DoxoraButton(
              label: w.save,
              icon: DoxoraIcons.download,
              onPressed: () {},
            ),
            DoxoraButton(
              label: w.share,
              icon: DoxoraIcons.share,
              kind: DoxoraButtonKind.tonal,
              onPressed: () {},
            ),
            DoxoraButton(
              label: w.cancel,
              kind: DoxoraButtonKind.text,
              onPressed: () {},
            ),
            DoxoraButton(label: w.merge, onPressed: null),
            DoxoraButton(
              label: w.share,
              size: DoxoraButtonSize.small,
              onPressed: () {},
            ),
          ],
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        DoxoraButton(
          label: w.save,
          size: DoxoraButtonSize.large,
          expand: true,
          onPressed: () {},
        ),
        _heading(w.settings),
        Row(
          children: [
            DoxoraIconButton(
              icon: DoxoraIcons.gear,
              semanticLabel: w.settings,
              onPressed: () {},
            ),
            DoxoraIconButton(
              icon: DoxoraIcons.more,
              semanticLabel: w.more,
              small: true,
              onPressed: () {},
            ),
            DoxoraIconButton(
              icon: DoxoraIcons.home,
              semanticLabel: w.settings,
              active: true,
              onPressed: () {},
            ),
            DoxoraIconButton(
              icon: DoxoraIcons.trash,
              semanticLabel: '-',
              onPressed: null,
            ),
          ],
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        Wrap(
          spacing: DoxoraSpacing.s2,
          children: [
            for (var i = 0; i < w.chips.length; i++)
              DoxoraChip(
                label: w.chips[i],
                selected: _chips[i],
                onSelected: (on) => setState(() => _chips[i] = on),
              ),
          ],
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        DoxoraSegmentedControl<int>(
          segments: [
            for (var i = 0; i < w.strengths.length; i++)
              DoxoraSegment(value: i, label: w.strengths[i]),
          ],
          selected: _strength,
          onChanged: (v) => setState(() => _strength = v),
        ),
        const SizedBox(height: DoxoraSpacing.s4),
        DoxoraSearchField(
          hint: w.search,
          clearLabel: w.clear,
          onChanged: (_) {},
        ),
        const SizedBox(height: DoxoraSpacing.s3),
        DoxoraTextField(
          label: w.fileName,
          hint: w.fileHint,
          controller: _name,
          errorText: _name.text.trim().toLowerCase() == w.fileHint.toLowerCase()
              ? w.error
              : null,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        DoxoraSwitchRow(
          label: w.shadows,
          value: _shadows,
          onChanged: (v) => setState(() => _shadows = v),
        ),
        DoxoraSliderRow(
          label: w.contrast,
          value: _contrast,
          valueLabel: '${(_contrast * 100 - 50).round()}',
          onChanged: (v) => setState(() => _contrast = v),
        ),
      ],
    );
  }
}

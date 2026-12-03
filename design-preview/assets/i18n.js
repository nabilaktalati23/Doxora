/* UI strings for the three interface languages. Same keys in each; documents keep their own names. */
const S = {
  en: {
    home: 'Home', tools: 'Tools', files: 'Files', scan: 'Scan', settings: 'Settings', more: 'More options', back: 'Back',
    today: 'Today', yest: 'Yesterday', week: 'Earlier this week',
    greet: 'Good afternoon', priv: 'Your documents stay on this phone',
    heroTitle: 'Scan document', heroSub: 'Edges are detected automatically',
    impPhotos: 'Import photos', impPdf: 'Import PDF',
    pdfTools: 'PDF tools', allTools: 'All tools', recent: 'Recent', seeAll: 'See all',
    qMerge: 'Merge', qSplit: 'Split', qCompress: 'Compress', qImg: 'Images to PDF',
    hintHold: 'Hold still', hintCloser: 'Move closer', added: 'Page 3 added', imp: 'Import', done: 'Done', auto: 'Auto', single: 'Single page', multi: 'Multi-page', close: 'Close', flash: 'Flash',
    edTitle: 'Edit scan', export: 'Export', tCrop: 'Crop', tFilter: 'Filter', tAdjust: 'Adjust', tRotate: 'Rotate',
    autoDetect: 'Auto-detect', fullPage: 'Full page', reset: 'Reset', preview: 'Flattened',
    fOrig: 'Original', fAuto: 'Auto', fDoc: 'Document', fGray: 'Grayscale', fBw: 'Black & white',
    bright: 'Brightness', contrast: 'Contrast', shadows: 'Remove shadows', before: 'Before', after: 'After',
    pagesT: 'Pages', drag: 'Drag to reorder', addPage: 'Add page', fPdf: 'PDF', fImg: 'Images', fileName: 'File name', savePdf: 'Save as PDF', share: 'Share',
    fTitle: 'Files', searchPh: 'Search names and document text', cAll: 'All', cPdf: 'PDF', cImg: 'Images', cScans: 'Scans', cImp: 'Imported', sortNew: 'Newest first',
    scopeAll: 'All', scopeNames: 'Names', scopeText: 'Inside documents', pageN: 'Page 1',
    mergeA: 'Merge', shareA: 'Share', delA: 'Delete',
    toolsTitle: 'Tools', gOrg: 'Organize', gConv: 'Convert', gOpt: 'Optimize', gRec: 'Recognize text',
    tMerge: 'Merge PDFs', tSplit: 'Split PDF', tReorder: 'Rotate and reorder pages', tExtract: 'Extract or delete pages',
    tImg2pdf: 'Images to PDF', tPdf2img: 'PDF to images', tCompress: 'Compress PDF', tOcr: 'Extract text', tSearchable: 'Searchable PDF',
    mergeTitle: 'Merge PDFs', mergeHint: 'Drag to set the order', addFiles: 'Add files', mergedName: 'Merged, 3 files', mergeBtn: 'Merge 3 files',
    compTitle: 'Compress PDF', cLight: 'Light', cBal: 'Balanced', cStrong: 'Strong', curSize: 'Now', estSize: 'After (estimate)', compNote: 'Pages are re-encoded at 150 dpi. Text stays sharp.', keepOrig: 'Keep the original file', addMore: 'Add another file', compBtn: 'Compress',
    ocrTitle: 'Extract text', ocrLangs: 'Document languages', tText: 'Text', tPage: 'Page', find: 'Find in text', fixHint: 'Tap an underlined word to correct it',
    copyAll: 'Copy all', mkSearch: 'Create searchable PDF', mkSub: 'Keeps this text inside the scan',
    ocrCopy: 'Copy', ocrShare: 'Share', ocrExport: 'Export as text file'
  },
  tr: {
    home: 'Ana sayfa', tools: 'Araçlar', files: 'Dosyalar', scan: 'Tara', settings: 'Ayarlar', more: 'Diğer seçenekler', back: 'Geri',
    today: 'Bugün', yest: 'Dün', week: 'Bu hafta',
    greet: 'İyi günler', priv: 'Belgeleriniz bu telefonda kalır',
    heroTitle: 'Belge tara', heroSub: 'Kenarlar otomatik algılanır',
    impPhotos: 'Fotoğraf aktar', impPdf: 'PDF aktar',
    pdfTools: 'PDF araçları', allTools: 'Tüm araçlar', recent: 'Son belgeler', seeAll: 'Tümünü gör',
    qMerge: 'Birleştir', qSplit: 'Böl', qCompress: 'Sıkıştır', qImg: 'Görselden PDF\'e',
    hintHold: 'Sabit tutun', hintCloser: 'Daha yakına gelin', added: '3. sayfa eklendi', imp: 'İçe aktar', done: 'Bitti', auto: 'Otomatik', single: 'Tek sayfa', multi: 'Çok sayfalı', close: 'Kapat', flash: 'Flaş',
    edTitle: 'Taramayı düzenle', export: 'Dışa aktar', tCrop: 'Kırp', tFilter: 'Filtre', tAdjust: 'Ayarla', tRotate: 'Döndür',
    autoDetect: 'Otomatik algıla', fullPage: 'Tam sayfa', reset: 'Sıfırla', preview: 'Düzeltilmiş',
    fOrig: 'Orijinal', fAuto: 'Otomatik', fDoc: 'Belge', fGray: 'Gri tonlama', fBw: 'Siyah beyaz',
    bright: 'Parlaklık', contrast: 'Kontrast', shadows: 'Gölgeleri kaldır', before: 'Önce', after: 'Sonra',
    pagesT: 'Sayfalar', drag: 'Sıralamak için sürükleyin', addPage: 'Sayfa ekle', fPdf: 'PDF', fImg: 'Görseller', fileName: 'Dosya adı', savePdf: 'PDF olarak kaydet', share: 'Paylaş',
    fTitle: 'Dosyalar', searchPh: 'Ad veya belge içinde ara', cAll: 'Tümü', cPdf: 'PDF', cImg: 'Görseller', cScans: 'Taramalar', cImp: 'İçe aktarılan', sortNew: 'En yeni önce',
    scopeAll: 'Tümü', scopeNames: 'Adlar', scopeText: 'Belge içi', pageN: 'Sayfa 1',
    mergeA: 'Birleştir', shareA: 'Paylaş', delA: 'Sil',
    toolsTitle: 'Araçlar', gOrg: 'Düzenle', gConv: 'Dönüştür', gOpt: 'Optimize et', gRec: 'Metin tanıma',
    tMerge: 'PDF\'leri birleştir', tSplit: 'PDF\'i böl', tReorder: 'Sayfaları döndür ve sırala', tExtract: 'Sayfa çıkar veya sil',
    tImg2pdf: 'Görselden PDF\'e', tPdf2img: 'PDF\'ten görsele', tCompress: 'PDF\'i sıkıştır', tOcr: 'Metin çıkar', tSearchable: 'Aranabilir PDF',
    mergeTitle: 'PDF\'leri birleştir', mergeHint: 'Sırayı ayarlamak için sürükleyin', addFiles: 'Dosya ekle', mergedName: 'Birleştirilmiş, 3 dosya', mergeBtn: '3 dosyayı birleştir',
    compTitle: 'PDF\'i sıkıştır', cLight: 'Hafif', cBal: 'Dengeli', cStrong: 'Güçlü', curSize: 'Şimdi', estSize: 'Sonra (tahmini)', compNote: 'Sayfalar 150 dpi\'ye düşürülür. Metin net kalır.', keepOrig: 'Orijinal dosyayı koru', addMore: 'Başka dosya ekle', compBtn: 'Sıkıştır',
    ocrTitle: 'Metin çıkar', ocrLangs: 'Belge dilleri', tText: 'Metin', tPage: 'Sayfa', find: 'Metinde ara', fixHint: 'Düzeltmek için altı çizili kelimeye dokunun',
    copyAll: 'Tümünü kopyala', mkSearch: 'Aranabilir PDF oluştur', mkSub: 'Bu metni taramanın içinde tutar',
    ocrCopy: 'Kopyala', ocrShare: 'Paylaş', ocrExport: 'Metin dosyası olarak dışa aktar'
  },
  ar: {
    home: 'الرئيسية', tools: 'الأدوات', files: 'الملفات', scan: 'مسح', settings: 'الإعدادات', more: 'خيارات أخرى', back: 'رجوع',
    today: 'اليوم', yest: 'أمس', week: 'سابقاً هذا الأسبوع',
    greet: 'مساء الخير', priv: 'مستنداتك تبقى على هذا الهاتف',
    heroTitle: 'مسح مستند', heroSub: 'تُكتشف الحواف تلقائياً',
    impPhotos: 'استيراد صور', impPdf: 'استيراد PDF',
    pdfTools: 'أدوات PDF', allTools: 'كل الأدوات', recent: 'الأخيرة', seeAll: 'عرض الكل',
    qMerge: 'دمج', qSplit: 'تقسيم', qCompress: 'ضغط', qImg: 'صور إلى PDF',
    hintHold: 'ثبّت الهاتف', hintCloser: 'قرّب الهاتف', added: 'أُضيفت الصفحة 3', imp: 'استيراد', done: 'تم', auto: 'تلقائي', single: 'صفحة واحدة', multi: 'عدة صفحات', close: 'إغلاق', flash: 'الفلاش',
    edTitle: 'تعديل المسح', export: 'تصدير', tCrop: 'اقتصاص', tFilter: 'فلتر', tAdjust: 'ضبط', tRotate: 'تدوير',
    autoDetect: 'كشف تلقائي', fullPage: 'الصفحة كاملة', reset: 'إعادة ضبط', preview: 'بعد التسوية',
    fOrig: 'الأصل', fAuto: 'تلقائي', fDoc: 'مستند', fGray: 'رمادي', fBw: 'أبيض وأسود',
    bright: 'السطوع', contrast: 'التباين', shadows: 'إزالة الظلال', before: 'قبل', after: 'بعد',
    pagesT: 'الصفحات', drag: 'اسحب لإعادة الترتيب', addPage: 'إضافة صفحة', fPdf: 'PDF', fImg: 'صور', fileName: 'اسم الملف', savePdf: 'حفظ بصيغة PDF', share: 'مشاركة',
    fTitle: 'الملفات', searchPh: 'ابحث في الأسماء ومحتوى المستندات', cAll: 'الكل', cPdf: 'PDF', cImg: 'صور', cScans: 'ممسوحات', cImp: 'مستوردة', sortNew: 'الأحدث أولاً',
    scopeAll: 'الكل', scopeNames: 'الأسماء', scopeText: 'داخل المستند', pageN: 'صفحة 1',
    mergeA: 'دمج', shareA: 'مشاركة', delA: 'حذف',
    toolsTitle: 'الأدوات', gOrg: 'تنظيم', gConv: 'تحويل', gOpt: 'تحسين', gRec: 'التعرّف على النص',
    tMerge: 'دمج ملفات PDF', tSplit: 'تقسيم PDF', tReorder: 'تدوير الصفحات وترتيبها', tExtract: 'استخراج الصفحات أو حذفها',
    tImg2pdf: 'صور إلى PDF', tPdf2img: 'PDF إلى صور', tCompress: 'ضغط PDF', tOcr: 'استخراج النص', tSearchable: 'PDF قابل للبحث',
    mergeTitle: 'دمج ملفات PDF', mergeHint: 'اسحب لتحديد الترتيب', addFiles: 'إضافة ملفات', mergedName: 'مدموج، 3 ملفات', mergeBtn: 'دمج 3 ملفات',
    compTitle: 'ضغط PDF', cLight: 'خفيف', cBal: 'متوازن', cStrong: 'قوي', curSize: 'الآن', estSize: 'بعد الضغط (تقدير)', compNote: 'تُخفَّض دقة الصفحات إلى <bdi>150 dpi</bdi> ويبقى النص واضحاً.', keepOrig: 'الاحتفاظ بالملف الأصلي', addMore: 'إضافة ملف آخر', compBtn: 'ضغط',
    ocrTitle: 'استخراج النص', ocrLangs: 'لغات المستند', tText: 'النص', tPage: 'الصفحة', find: 'بحث في النص', fixHint: 'المس كلمة مسطّرة لتصحيحها',
    copyAll: 'نسخ الكل', mkSearch: 'إنشاء PDF قابل للبحث', mkSub: 'يحتفظ بهذا النص داخل المسح',
    ocrCopy: 'نسخ', ocrShare: 'مشاركة', ocrExport: 'تصدير كملف نصي'
  }
};

const MONTH = { en: ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
  tr: ['', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'],
  ar: ['', 'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'] };

function pagesFn(L, n) {
  if (L === 'tr') return n + ' sayfa';
  if (L === 'ar') return n === 1 ? 'صفحة واحدة' : n === 2 ? 'صفحتان' : n <= 10 ? n + ' صفحات' : n + ' صفحة';
  return n === 1 ? '1 page' : n + ' pages';
}
function filesFn(L, n) {
  if (L === 'tr') return n + ' dosya';
  if (L === 'ar') return n <= 10 ? n + ' ملفات' : n + ' ملفاً';
  return n + ' files';
}
function sizeFn(L, mb) {
  const v = mb.toFixed(1);
  if (L === 'ar') return '<bdi dir="ltr">' + v + ' MB</bdi>'; /* keep number and unit as one left-to-right run */
  return (L === 'tr' ? v.replace('.', ',') : v) + ' MB';
}
function whenFn(L, w) {
  const s = S[L];
  if (w.k === 'today') return s.today + (L === 'ar' ? '، ' : ', ') + w.t;
  if (w.k === 'yest') return s.yest;
  return w.d + ' ' + MONTH[L][w.m];
}
function whenShort(L, w) { return w.k === 'today' ? S[L].today : whenFn(L, w); }

/* demo library; names are user data and stay in whatever language the user typed */
const DOCS = {
  invoice: { kind: 'invoice', pages: 1, size: 0.4, when: { k: 'today', t: '14:32' }, srch: true,
    name: { en: 'Atlas Market invoice', tr: 'Atlas Market faturası', ar: 'فاتورة Atlas Market' } },
  contract: { kind: 'contract', pages: 6, size: 2.1, when: { k: 'today', t: '11:08' }, srch: true,
    name: { en: 'Rental agreement', tr: 'Kira sözleşmesi', ar: 'عقد الإيجار' } },
  id: { kind: 'id', pages: 2, size: 1.3, when: { k: 'yest' },
    name: { en: 'Residence permit', tr: 'Oturma izni', ar: 'نسخة الإقامة' } },
  notes: { kind: 'notes', pages: 12, size: 5.8, when: { k: 'date', d: 1, m: 12 }, srch: true,
    name: { en: 'Anatomy lecture 4', tr: 'Anatomi ders 4', ar: 'محاضرة التشريح 4' } },
  receipt: { kind: 'receipt', pages: 1, size: 0.2, when: { k: 'date', d: 1, m: 12 },
    name: { en: 'Pharmacy receipt', tr: 'Eczane fişi', ar: 'إيصال الصيدلية' } },
  report: { kind: 'report', pages: 18, size: 7.4, when: { k: 'date', d: 28, m: 11 }, srch: true,
    name: { en: 'Q3 budget report', tr: '3. çeyrek bütçe raporu', ar: 'تقرير ميزانية الربع الثالث' } },
  letter: { kind: 'letterAr', pages: 1, size: 0.3, when: { k: 'date', d: 24, m: 11 },
    name: { en: 'Letter to landlord', tr: 'Ev sahibine mektup', ar: 'رسالة إلى المؤجر' } },
  form: { kind: 'form', pages: 3, size: 0.9, when: { k: 'date', d: 22, m: 11 },
    name: { en: 'Tax form 2026', tr: 'Vergi formu 2026', ar: 'نموذج ضريبي 2026' } }
};

// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get languageSetting => 'Dil';

  @override
  String get homePrivacyLine => 'Belgeleriniz bu telefonda kalır';

  @override
  String get themeSetting => 'Tema';

  @override
  String get themeSystem => 'Sistem varsayılanı';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get homeGreetingMorning => 'Günaydın';

  @override
  String get homeGreetingAfternoon => 'İyi günler';

  @override
  String get homeGreetingEvening => 'İyi akşamlar';

  @override
  String get homeScanTitle => 'Belge tara';

  @override
  String get homeScanSubtitle => 'Kenarlar otomatik algılanır';

  @override
  String get homePdfToolsTitle => 'PDF araçları';

  @override
  String get homeAllTools => 'Tüm araçlar';

  @override
  String get homeRecentTitle => 'Son belgeler';

  @override
  String get homeSeeAll => 'Tümünü gör';

  @override
  String get toolMerge => 'Birleştir';

  @override
  String get toolSplit => 'Böl';

  @override
  String get toolCompress => 'Sıkıştır';

  @override
  String get toolImagesToPdf => 'Görselden PDF\'e';

  @override
  String get notAvailableYet => 'Bu özellik henüz kullanılamıyor';

  @override
  String get dateToday => 'Bugün';

  @override
  String get dateYesterday => 'Dün';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
    );
    return '$_temp0';
  }

  @override
  String get navDesk => 'Masa';

  @override
  String get navFiles => 'Dosyalar';

  @override
  String get navTools => 'Araçlar';

  @override
  String get filesSearchHint => 'Ad veya belge içinde ara';

  @override
  String get filesSearchClear => 'Aramayı temizle';

  @override
  String get filesViewAsGrid => 'Izgara olarak göster';

  @override
  String get filesViewAsList => 'Liste olarak göster';

  @override
  String get filesEmptyTitle => 'Henüz belge yok';

  @override
  String get filesEmptyMessage =>
      'Taradığınız veya içe aktardığınız belgeler burada görünür';

  @override
  String get filesNoResultsTitle => 'Sonuç bulunamadı';

  @override
  String get filesNoResultsMessage => 'Henüz aranacak belge yok';

  @override
  String get toolsSoonNote => 'Bu araçlar sonraki bir güncellemeyle gelecek.';

  @override
  String get toolsGroupOrganize => 'Düzenle';

  @override
  String get toolsGroupConvert => 'Dönüştür';

  @override
  String get toolsGroupOptimize => 'Optimize et';

  @override
  String get toolsGroupRecognize => 'Metin tanıma';

  @override
  String get toolsRowMerge => 'PDF\'leri birleştir';

  @override
  String get toolsRowSplit => 'PDF\'i böl';

  @override
  String get toolsRowExtract => 'Sayfa çıkar veya sil';

  @override
  String get toolsRowImagesToPdf => 'Görselden PDF\'e';

  @override
  String get toolsRowPdfToImages => 'PDF\'ten görsele';

  @override
  String get toolsRowCompress => 'PDF\'i sıkıştır';

  @override
  String get toolsRowExtractText => 'Metin çıkar';

  @override
  String get toolsRowSearchable => 'Aranabilir PDF';

  @override
  String get filesImport => 'İçe aktar';

  @override
  String get filesSortTitle => 'Sıralama';

  @override
  String get filesSortNewest => 'En yeni önce';

  @override
  String get filesSortOldest => 'En eski önce';

  @override
  String get filesSortNameAsc => 'Ad, A-Z';

  @override
  String get filesSortNameDesc => 'Ad, Z-A';

  @override
  String get filesSortLargest => 'En büyük önce';

  @override
  String get filesSortSmallest => 'En küçük önce';

  @override
  String get filesFilterAll => 'Tümü';

  @override
  String get filesCategoryPdf => 'PDF';

  @override
  String get filesCategoryImages => 'Görseller';

  @override
  String get filesCategoryWord => 'Word';

  @override
  String get filesCategorySpreadsheets => 'Tablolar';

  @override
  String get filesCategoryPresentations => 'Sunumlar';

  @override
  String get filesCategoryText => 'Metin';

  @override
  String get filesMoreOptions => 'Diğer seçenekler';

  @override
  String get filesActionShare => 'Paylaş';

  @override
  String get filesActionRename => 'Yeniden adlandır';

  @override
  String get filesActionDelete => 'Sil';

  @override
  String get filesSelectAll => 'Tümünü seç';

  @override
  String get filesCancelSelection => 'Seçimi iptal et';

  @override
  String get actionCancel => 'İptal';

  @override
  String get actionSave => 'Kaydet';

  @override
  String get filesRenameTitle => 'Belgeyi yeniden adlandır';

  @override
  String get filesRenameLabel => 'Ad';

  @override
  String get filesRenameBlank => 'Bir ad girin';

  @override
  String filesRenameTooLong(int max) {
    return 'En fazla $max karakter kullanın';
  }

  @override
  String get filesUndo => 'Geri al';

  @override
  String get filesActionFailed => 'Bu işlem yapılamadı. Lütfen tekrar deneyin.';

  @override
  String get filesPreviewNotAvailable => 'Belgeleri açma henüz kullanılamıyor';

  @override
  String get filesLoadingLabel => 'Belgeler yükleniyor';

  @override
  String get filesErrorTitle => 'Belgeleriniz yüklenemedi';

  @override
  String get filesErrorMessage =>
      'Kitaplık okunurken bir sorun oluştu. Belgeleriniz hâlâ bu telefonda.';

  @override
  String get filesRetry => 'Tekrar dene';

  @override
  String get filesNoMatchMessage =>
      'Eşleşen belge yok. Başka bir sözcük veya kategori deneyin.';

  @override
  String get filesClearFilters => 'Filtreleri temizle';

  @override
  String get filesEmptyImportMessage =>
      'Bu telefondan PDF, görsel, Office ve metin dosyalarını içe aktarın. Telefonda kalırlar.';

  @override
  String filesImporting(int current, int total) {
    return '$current / $total içe aktarılıyor';
  }

  @override
  String filesImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count belge içe aktarıldı',
    );
    return '$_temp0';
  }

  @override
  String filesImportDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya zaten kitaplıktaydı',
    );
    return '$_temp0';
  }

  @override
  String filesImportFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya içe aktarılamadı',
    );
    return '$_temp0';
  }

  @override
  String get filesImportUnsupported => 'Bu dosya türü desteklenmiyor';

  @override
  String get filesImportDamaged =>
      'Dosya bozuk veya adının söylediği türde değil';

  @override
  String get filesImportUnreadable => 'Dosya okunamadı';

  @override
  String get filesImportNotSaved => 'Dosya bu telefona kaydedilemedi';

  @override
  String filesDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count belge silindi',
    );
    return '$_temp0';
  }

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count belge',
    );
    return '$_temp0';
  }

  @override
  String filesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seçildi',
    );
    return '$_temp0';
  }

  @override
  String fileSizeBytes(String value) {
    return '$value B';
  }

  @override
  String fileSizeKilobytes(String value) {
    return '$value KB';
  }

  @override
  String fileSizeMegabytes(String value) {
    return '$value MB';
  }

  @override
  String fileSizeGigabytes(String value) {
    return '$value GB';
  }

  @override
  String get scannerClose => 'Tarayıcıyı kapat';

  @override
  String get scannerFlashOff => 'Flaş: kapalı';

  @override
  String get scannerFlashAuto => 'Flaş: otomatik';

  @override
  String get scannerFlashTorch => 'Işık: açık';

  @override
  String get scannerShutter => 'Sayfanın fotoğrafını çek';

  @override
  String get scannerHintSearching => 'Bir sayfaya doğrultun';

  @override
  String get scannerHintFound => 'Sayfa bulundu';

  @override
  String get scannerAutoCaptureOn => 'Otomatik çekim: açık';

  @override
  String get scannerAutoCaptureOff => 'Otomatik çekim: kapalı';

  @override
  String get scannerHintHold => 'Sabit tutun';

  @override
  String get scannerDone => 'Bitti';

  @override
  String scannerSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa kaydedildi',
      one: '1 sayfa kaydedildi',
    );
    return '$_temp0';
  }

  @override
  String get scannerSaveFailed =>
      'Sayfa kaydedilemedi. Telefonunuzdaki boş alanı kontrol edip yeniden deneyin.';

  @override
  String scannerDocumentTitle(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Tarama $dateString, $timeString';
  }

  @override
  String get scannerView => 'Görüntüle';

  @override
  String scanViewPageOf(int current, int total) {
    return 'Sayfa $current / $total';
  }

  @override
  String scanViewPageNumber(int number) {
    return 'Sayfa $number';
  }

  @override
  String get scanViewPictureMissing => 'Bu sayfanın fotoğrafı bulunamıyor.';

  @override
  String get scanViewEmpty => 'Bu taramada sayfa yok.';

  @override
  String get scanViewOpenFailed => 'Sayfalar açılamadı.';

  @override
  String get editorTitle => 'Taramayı düzenle';

  @override
  String get editorClose => 'Düzenleyiciyi kapat';

  @override
  String get editorCrop => 'Kırp';

  @override
  String get editorRotate => 'Döndür';

  @override
  String get editorApply => 'Uygula';

  @override
  String get editorAutoDetect => 'Otomatik algıla';

  @override
  String get editorFullPage => 'Tam sayfa';

  @override
  String get editorResetCrop => 'Kırpmayı sıfırla';

  @override
  String get editorDetecting => 'Sayfa aranıyor';

  @override
  String get editorNoPageFound =>
      'Sayfa bulunamadı. Fotoğrafın tamamı seçildi.';

  @override
  String get editorSaveFailed => 'Değişiklik kaydedilemedi. Yeniden deneyin.';

  @override
  String get editorPictureFailed => 'Bu sayfa gösterilemedi.';

  @override
  String get editorPreviewLabel => 'Düzeltilmiş sayfanın önizlemesi';

  @override
  String get editorCropHint => 'Köşeleri sayfaya oturacak şekilde sürükleyin';

  @override
  String get editorFilter => 'Filtre';

  @override
  String get editorAdjust => 'Ayarla';

  @override
  String get editorFilterOriginal => 'Orijinal';

  @override
  String get editorFilterAuto => 'Otomatik';

  @override
  String get editorFilterGrayscale => 'Gri tonlama';

  @override
  String get editorFilterBlackWhite => 'Siyah beyaz';

  @override
  String get editorFilterMagic => 'Sihirli Renk';

  @override
  String get editorRemoveShadows => 'Gölgeleri kaldır';

  @override
  String get editorBrightness => 'Parlaklık';

  @override
  String get editorContrast => 'Kontrast';

  @override
  String get editorSharpness => 'Keskinlik';

  @override
  String get editorResetAdjustments => 'Ayarları sıfırla';

  @override
  String get pagesTitle => 'Sayfalar';

  @override
  String get pagesAdd => 'Sayfa ekle';

  @override
  String get pagesPreview => 'Sırayla önizle';

  @override
  String get pagesPreviewTitle => 'Son sıra';

  @override
  String get pagesOriginals => 'Orijinal fotoğraflar';

  @override
  String pagesTileOptions(int number) {
    return '$number. sayfa seçenekleri';
  }

  @override
  String get pagesMoveEarlier => 'Öne taşı';

  @override
  String get pagesMoveLater => 'Arkaya taşı';

  @override
  String get pagesMoveFirst => 'Başa taşı';

  @override
  String get pagesMoveLast => 'Sona taşı';

  @override
  String get pagesReplace => 'Bu sayfayı yeniden çek';

  @override
  String get pagesDeletePage => 'Sayfayı sil';

  @override
  String get pagesDeleted => 'Sayfa silindi';

  @override
  String get pagesScanDeleted => 'Tarama silindi';

  @override
  String get pagesReplaced => 'Sayfa değiştirildi';

  @override
  String pagesMoved(int position) {
    return 'Sayfa $position. sıraya taşındı';
  }

  @override
  String get pagesDragHint =>
      'Sıralamak için bir sayfayı basılı tutup sürükleyin';

  @override
  String scannerRetake(int number) {
    return '$number. sayfayı yeniden çek';
  }

  @override
  String get scannerStarting => 'Kamera açılıyor';

  @override
  String get scannerStartingNote =>
      'Kamera yalnızca sayfalarınızı taramak için kullanılır. Fotoğraflar telefonunuzdan çıkmaz.';

  @override
  String get scannerDeniedTitle => 'Kamera erişimi kapalı';

  @override
  String get scannerDeniedMessage =>
      'Bir sayfayı taramak için bu uygulamanın kamerayı kullanmasına izin verin. Hiçbir şey telefonunuzdan çıkmaz.';

  @override
  String get scannerAllowCamera => 'Kameraya izin ver';

  @override
  String get scannerBlockedTitle => 'Kamera erişimi engellendi';

  @override
  String get scannerBlockedMessage =>
      'Telefonunuzun Ayarlar bölümünde Uygulamalar\'dan bu uygulamayı seçin, İzinler\'e girin ve kameraya izin verin. Sonra buraya dönüp tekrar deneyin.';

  @override
  String get scannerTryAgain => 'Tekrar dene';

  @override
  String get scannerNoCameraTitle => 'Kullanılabilir kamera yok';

  @override
  String get scannerNoCameraMessage =>
      'Bu cihazda uygulamanın kullanabileceği bir kamera yok.';

  @override
  String get scannerFailedTitle => 'Kamera başlatılamadı';

  @override
  String get scannerFailedMessage =>
      'Kamerayı kullanan başka bir uygulama varsa kapatın, sonra tekrar deneyin.';

  @override
  String get scannerCaptureFailed => 'Fotoğraf çekilemedi. Tekrar deneyin.';

  @override
  String scannerTakenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf çekildi',
      one: '1 fotoğraf çekildi',
    );
    return '$_temp0';
  }

  @override
  String get editorDone => 'Bitti';

  @override
  String get exportTitle => 'Belgeyi tamamla';

  @override
  String get exportQuestion => 'Belgeden memnun musunuz?';

  @override
  String get exportNote =>
      'Aşağıdan bir işlem seçene kadar hiçbir şey kaydedilmez veya gönderilmez. Taramanız ve düzenlemeleriniz korunur.';

  @override
  String get exportPagesHeading => 'Sayfalar';

  @override
  String get exportChoosePages => 'Sayfa seç';

  @override
  String get exportChoosePagesDone => 'Seçimi bitir';

  @override
  String exportSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa seçildi',
      one: '1 sayfa seçildi',
    );
    return '$_temp0';
  }

  @override
  String exportPageChosen(int number) {
    return '$number. sayfa, seçili';
  }

  @override
  String exportPageNotChosen(int number) {
    return '$number. sayfa, seçili değil';
  }

  @override
  String get exportPreview => 'Belgenin tamamını önizle';

  @override
  String get exportNameLabel => 'Dosya adı';

  @override
  String get exportNameHint => 'PDF, görüntüler ve belge adı için kullanılır';

  @override
  String get exportNameEmpty => 'Bir ad girin';

  @override
  String get exportNameTooLong => 'En fazla 100 karakter kullanın';

  @override
  String get exportNameBadCharacters =>
      'Şu karakterleri ve sondaki noktayı kaldırın: \\ / : * ? \" < > |';

  @override
  String get exportQualityLabel => 'Kalite';

  @override
  String get exportQualityHigh => 'Yüksek (200 dpi)';

  @override
  String get exportQualityStandard => 'Standart (150 dpi)';

  @override
  String get exportQualityHighNote =>
      'Baskı ve okuma için en iyisi. Daha büyük dosya.';

  @override
  String get exportQualityStandardNote =>
      'Daha küçük dosya, daha az bellek. Paylaşım için yeterli.';

  @override
  String get exportPaperLabel => 'Sayfa boyutu';

  @override
  String get exportPaperFit => 'Sayfaya sığdır';

  @override
  String get exportPaperA4 => 'A4';

  @override
  String get exportPaperLetter => 'Letter';

  @override
  String get exportPaperFitNote =>
      'Her sayfa taramanızın şeklini korur, kenar boşluğu yoktur.';

  @override
  String get exportPaperA4Note => '10 mm kenar boşluklu A4 sayfalar.';

  @override
  String get exportPaperLetterNote => '10 mm kenar boşluklu Letter sayfalar.';

  @override
  String get exportSavePdf => 'PDF olarak kaydet';

  @override
  String get exportSharePdf => 'PDF\'yi paylaş';

  @override
  String get exportImages => 'Görüntü olarak dışa aktar';

  @override
  String exportImagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count görüntüyü dışa aktar',
      one: '1 görüntüyü dışa aktar',
    );
    return '$_temp0';
  }

  @override
  String get exportContinueEditing => 'Düzenlemeye devam et';

  @override
  String exportPreparingPage(int current, int total) {
    return '$current/$total. sayfa hazırlanıyor';
  }

  @override
  String get exportWritingPdf => 'PDF yazılıyor…';

  @override
  String get exportPreparingImages => 'Görüntüler hazırlanıyor…';

  @override
  String get exportCancelled =>
      'Dışa aktarma iptal edildi. Hiçbir şey kaydedilmedi.';

  @override
  String get exportBackBlocked => 'Önce dışa aktarmayı iptal edin.';

  @override
  String get exportSavedTitle => 'PDF kaydedildi';

  @override
  String exportSavedDetail(String name, String size) {
    return '$name.pdf ($size)';
  }

  @override
  String get exportSavedNote =>
      'Dosyalar\'da ve taramanız hâlâ düzenlenebilir.';

  @override
  String get exportSharedTitle => 'PDF paylaşıldı';

  @override
  String exportSharedNote(String name) {
    return 'Paylaşım menüsü $name.pdf dosyasını aldı.';
  }

  @override
  String get exportImagesTitle => 'Görüntüler paylaşıldı';

  @override
  String exportImagesNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count görüntü',
      one: '1 görüntü',
    );
    return '$_temp0 paylaşım menüsüne gönderildi.';
  }

  @override
  String get exportShare => 'Paylaş';

  @override
  String get exportSaveCopy => 'Telefona kopya kaydet';

  @override
  String get exportCopySaved => 'Kopya telefonunuza kaydedildi.';

  @override
  String get exportCopyFailed => 'Kopya kaydedilemedi.';

  @override
  String exportReturn(String app) {
    return '$app\'ya dön';
  }

  @override
  String get exportAnother => 'Seçeneklere dön';

  @override
  String get exportErrorTitle => 'Dışa aktarma tamamlanamadı';

  @override
  String get exportErrorNoSpace =>
      'Telefonunuzun depolama alanı doldu. Yer açıp tekrar deneyin.';

  @override
  String get exportErrorPage =>
      'Bir sayfa hazırlanamadı. Tekrar deneyin; taramanız değişmedi.';

  @override
  String get exportErrorWrite => 'Dosya yazılamadı. Tekrar deneyin.';

  @override
  String get exportErrorShare => 'Paylaşım menüsü açılamadı. Tekrar deneyin.';

  @override
  String get exportErrorNoPages => 'Dışa aktarılacak sayfa yok.';

  @override
  String get exportErrorUnknown => 'Bir şeyler ters gitti. Tekrar deneyin.';

  @override
  String get exportRetry => 'Tekrar dene';

  @override
  String get exportDismiss => 'Kapat';

  @override
  String get exportPagesAll => 'Tüm sayfalar';

  @override
  String get viewerOpening => 'Açılıyor…';

  @override
  String get viewerGoToPage => 'Sayfaya git';

  @override
  String get viewerPageNumberLabel => 'Sayfa numarası';

  @override
  String viewerPageNumberInvalid(int total) {
    return '1 ile $total arasında bir sayfa girin';
  }

  @override
  String get viewerGo => 'Git';

  @override
  String get viewerPasswordTitle => 'Bu PDF korumalı';

  @override
  String viewerPasswordNote(String title) {
    return '$title dosyasını açmak için parolayı girin. Parola yalnızca dosyayı açmak için kullanılır ve kaydedilmez.';
  }

  @override
  String get viewerPasswordLabel => 'Parola';

  @override
  String get viewerPasswordWrong => 'Bu parola işe yaramadı. Tekrar deneyin.';

  @override
  String get viewerPasswordOpen => 'Aç';

  @override
  String get viewerFailedTitle => 'Bu PDF açılamıyor';

  @override
  String get viewerFailedDamaged => 'Dosya hasarlı veya PDF değil.';

  @override
  String get viewerFailedUnreadable =>
      'Dosya okunamadı. Taşınmış veya silinmiş olabilir.';

  @override
  String get viewerRetry => 'Tekrar dene';

  @override
  String get filesActionViewPdf => 'PDF\'yi görüntüle';

  @override
  String get exportOpenFile => 'Dosyayı aç';

  @override
  String get mergeTitle => 'PDF\'leri birleştir';

  @override
  String get mergeEmptyTitle => 'Birleştirilecek PDF\'leri seçin';

  @override
  String get mergeEmptyBody =>
      'İki veya daha fazla PDF seçin. Belirlediğiniz sırayla birleştirilir; özgün dosyalar değişmez.';

  @override
  String get mergeAdd => 'PDF ekle';

  @override
  String mergeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya',
      one: '1 dosya',
    );
    return '$_temp0';
  }

  @override
  String mergeSummary(String files, String size) {
    return '$files · yaklaşık $size';
  }

  @override
  String get mergeNameLabel => 'Birleştirilen PDF\'in adı';

  @override
  String get mergeAction => 'Birleştir';

  @override
  String get mergeNeedTwo => 'Birleştirmek için en az iki PDF ekleyin.';

  @override
  String mergeLimit(int count) {
    return 'Aynı anda en fazla $count dosya birleştirebilirsiniz.';
  }

  @override
  String mergeMoveUp(String name) {
    return '$name dosyasını yukarı taşı';
  }

  @override
  String mergeMoveDown(String name) {
    return '$name dosyasını aşağı taşı';
  }

  @override
  String mergeRemove(String name) {
    return '$name dosyasını listeden çıkar';
  }

  @override
  String mergeDragHandle(String name) {
    return '$name dosyasını taşımak için sürükleyin';
  }

  @override
  String mergePosition(int position, int total) {
    return '$total dosyadan $position. sırada';
  }

  @override
  String get mergePickerTitle => 'PDF seçin';

  @override
  String mergePickerAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya ekle',
      one: '1 dosya ekle',
    );
    return '$_temp0';
  }

  @override
  String get mergePickerEmpty => 'Kitaplığınızda eklenecek başka PDF yok.';

  @override
  String mergePickerRoom(int count) {
    return '$count dosya daha ekleyebilirsiniz.';
  }

  @override
  String mergeOpening(int done, int total) {
    return '$total dosyadan $done. dosya açılıyor';
  }

  @override
  String get mergeAssembling => 'Sayfalar bir araya getiriliyor…';

  @override
  String get mergeWriting => 'Birleştirilen PDF yazılıyor';

  @override
  String get mergeDoneTitle => 'PDF\'ler birleştirildi';

  @override
  String mergeDoneDetail(int pages, String files, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages sayfa',
      one: '1 sayfa',
    );
    return '$files içinden $_temp0, $size';
  }

  @override
  String get mergeDoneNote =>
      'Özgün dosyalar değişmedi. Birleştirilen PDF Dosyalar\'da.';

  @override
  String get mergeOpenFile => 'PDF\'i aç';

  @override
  String get mergeDone => 'Bitti';

  @override
  String get mergeErrorTitle => 'Birleştirilemedi';

  @override
  String mergeErrorCount(int max) {
    return '2 ile $max arasında PDF seçin.';
  }

  @override
  String mergeErrorMissing(String name) {
    return '$name artık kitaplığınızda yok.';
  }

  @override
  String get mergeErrorMissingGeneric => 'Bir dosya artık kitaplığınızda yok.';

  @override
  String mergeErrorUnreadable(String name) {
    return '$name okunamadı. Dosya bozuk olabilir.';
  }

  @override
  String get mergeErrorUnreadableGeneric =>
      'Bir dosya okunamadı. Dosya bozuk olabilir.';

  @override
  String get mergeErrorKind => 'Yalnızca PDF dosyaları birleştirilebilir.';

  @override
  String get mergeErrorPassword => 'Korumalı bir dosya için parola gerekiyor.';

  @override
  String get mergeErrorChanged =>
      'Birleştirme sırasında bir dosya değişti. Yeniden deneyin.';

  @override
  String get mergeErrorInvalid =>
      'Birleştirilen PDF denetimden geçmedi, bu yüzden hiçbir şey kaydedilmedi.';

  @override
  String get mergeErrorNoSpace =>
      'Telefonun alanı doldu. Hiçbir şey kaydedilmedi.';

  @override
  String mergeErrorSpace(String needed, String available) {
    return 'Yeterli boş alan yok: yaklaşık $needed gerekiyor, $available boş. Alan açın veya daha az dosya seçin.';
  }

  @override
  String mergeErrorMemory(String needed, String available) {
    return 'Bu dosyalar için yeterli bellek yok: yaklaşık $needed gerekiyor, $available kullanılabilir. Diğer uygulamaları kapatın veya daha az ya da daha küçük dosya seçin.';
  }

  @override
  String get mergeErrorResources =>
      'Telefonun boş alanı ve belleği denetlenemedi, bu yüzden birleştirme başlamadı.';

  @override
  String get mergeErrorUnknown =>
      'Birleştirme başarısız oldu. Hiçbir şey kaydedilmedi.';

  @override
  String get mergeCancelled =>
      'Birleştirme iptal edildi. Hiçbir şey kaydedilmedi.';

  @override
  String get mergeUnprotectedTitle => 'Birleştirilen PDF korumalı olmayacak';

  @override
  String get mergeUnprotectedBody =>
      'Bu dosyalardan en az biri parolayla korunuyor. Birleştirilen PDF parolasız kaydedilir. Özgün dosyalar korumasını sürdürür.';

  @override
  String get mergeUnprotectedContinue => 'Korumasız birleştir';

  @override
  String get mergeFilesAction => 'Birleştir';

  @override
  String get mergeChecking => 'Birleştirilen PDF denetleniyor';

  @override
  String get mergeBackBlocked => 'Önce birleştirmeyi iptal edin.';

  @override
  String get splitTitle => 'PDF\'i böl';

  @override
  String get splitPickerTitle => 'Bölünecek PDF’i seçin';

  @override
  String splitSourcePages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
      one: '1 sayfa',
    );
    return '$_temp0';
  }

  @override
  String get splitSourceProtected =>
      'Korumalı: sayfalar dosya açılırken sayılır.';

  @override
  String get splitLoading => 'Sayfalar sayılıyor…';

  @override
  String get splitLoadFailed => 'Bu dosya okunamadı. Dosya bozuk olabilir.';

  @override
  String get splitModeRanges => 'Aralıklar';

  @override
  String get splitModeEvery => 'Her sayfa';

  @override
  String get splitRangesLabel => 'Her dosya için sayfalar';

  @override
  String get splitRangesHint => 'Örneğin 1-3, 5, 8-12';

  @override
  String get splitRangesHelp => 'Her aralık ayrı bir PDF olur.';

  @override
  String get splitEveryHelp => 'Her sayfa ayrı bir PDF olur.';

  @override
  String splitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya oluşturulacak',
      one: '1 dosya oluşturulacak',
    );
    return '$_temp0';
  }

  @override
  String get splitCountUnknown => 'Dosya sayısı, dosya açıldığında bilinir.';

  @override
  String get splitNameLabel => 'Yeni dosyaların adı';

  @override
  String get splitAction => 'Böl';

  @override
  String get splitNeedRanges => 'Her dosya için sayfaları yazın.';

  @override
  String get splitProblemEmptyItem =>
      'Boş bir aralık var. Fazla virgülü silin.';

  @override
  String splitProblemInvalid(String text) {
    return '\"$text\" bir sayfa ya da sayfa aralığı değil.';
  }

  @override
  String splitProblemZero(String text) {
    return '\"$text\": ilk sayfa 1’dir.';
  }

  @override
  String splitProblemReversed(String text) {
    return '\"$text\" ters yazılmış. Küçük sayfadan büyüğe doğru yazın.';
  }

  @override
  String splitProblemOutOfRange(String text, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
      one: '1 sayfa',
    );
    return '\"$text\": dosyada yalnızca $_temp0 var.';
  }

  @override
  String splitProblemDuplicate(String first) {
    return '$first iki kez yazılmış.';
  }

  @override
  String splitProblemOverlap(String first, String second) {
    return '$first ve $second ortak sayfalara sahip. Aralıklar çakışamaz.';
  }

  @override
  String splitTooManyRanges(int count, int max) {
    return '$count dosya oluşur; aynı anda en fazla $max dosya oluşturulabilir.';
  }

  @override
  String splitTooManyPages(int count, int max) {
    return 'Bu dosyada $count sayfa var. Her sayfa modu en fazla $max dosya oluşturur; aralıkları kullanın.';
  }

  @override
  String splitErrorSpace(String needed, String available) {
    return 'Yeterli boş alan yok: yaklaşık $needed gerekiyor, $available boş. Alan açıp yeniden deneyin.';
  }

  @override
  String splitErrorMemory(String needed, String available) {
    return 'Bu dosya için yeterli bellek yok: yaklaşık $needed gerekiyor, $available kullanılabilir. Diğer uygulamaları kapatıp yeniden deneyin.';
  }

  @override
  String get splitErrorResources =>
      'Telefonun boş alanı ve belleği denetlenemedi, bu yüzden bölme başlamadı.';

  @override
  String get splitOpening => 'Dosya açılıyor';

  @override
  String splitMaking(int done, int total) {
    return '$total dosyadan $done. dosya oluşturuluyor';
  }

  @override
  String get splitSaving => 'Yeni dosyalar kaydediliyor';

  @override
  String get splitDoneTitle => 'PDF bölündü';

  @override
  String splitDoneDetail(String files, String size) {
    return '$files · $size';
  }

  @override
  String get splitDoneNote =>
      'Özgün dosya değişmedi. Yeni dosyalar Dosyalar\'da.';

  @override
  String splitDeleteAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yeni dosyanın hepsini sil',
      one: 'Yeni dosyayı sil',
    );
    return '$_temp0';
  }

  @override
  String splitDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yeni dosya çöp kutusuna taşındı.',
      one: 'Yeni dosya çöp kutusuna taşındı.',
    );
    return '$_temp0';
  }

  @override
  String get splitUndo => 'Geri al';

  @override
  String get splitErrorTitle => 'Bölünemedi';

  @override
  String splitErrorUnreadable(String name) {
    return '$name okunamadı. Dosya bozuk olabilir.';
  }

  @override
  String get splitErrorUnreadableGeneric =>
      'Dosya okunamadı. Dosya bozuk olabilir.';

  @override
  String get splitErrorMissing => 'Dosya artık kitaplığınızda yok.';

  @override
  String get splitErrorPassword => 'Korumalı bir dosya için parola gerekiyor.';

  @override
  String get splitErrorChanged => 'Dosya bölünürken değişti. Yeniden deneyin.';

  @override
  String get splitErrorInvalid =>
      'Yeni dosyalardan biri denetimden geçmedi, bu yüzden hiçbir şey kaydedilmedi.';

  @override
  String get splitErrorNoSpace =>
      'Telefonun alanı doldu. Hiçbir şey kaydedilmedi.';

  @override
  String splitErrorPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
      one: '1 sayfa',
    );
    return 'Dosyada yalnızca $_temp0 var. Aralıkları kontrol edin.';
  }

  @override
  String splitErrorTooMany(int needed, int available) {
    return '$needed dosya oluşur; aynı anda en fazla $available dosya oluşturulabilir.';
  }

  @override
  String get splitErrorUnknown =>
      'Bölme başarısız oldu. Hiçbir şey kaydedilmedi.';

  @override
  String get splitCancelled => 'Bölme iptal edildi. Hiçbir şey kaydedilmedi.';

  @override
  String get splitBackBlocked => 'Önce bölmeyi iptal edin.';

  @override
  String get splitUnprotectedTitle => 'Yeni dosyalar korumalı olmayacak';

  @override
  String get splitUnprotectedBody =>
      'Bu dosya parolayla korunuyor. Yeni dosyalar parolasız kaydedilir. Özgün dosya korumasını sürdürür.';

  @override
  String get splitUnprotectedContinue => 'Korumasız böl';

  @override
  String get splitLargeTitle => 'Yeni dosyalar çok daha büyük olacak';

  @override
  String splitLargeBody(String size, String source) {
    return 'Sayfalar dosyanın büyük parçalarını paylaşıyor ve her yeni dosya kendi kopyasını taşıyor. Yeni dosyalar toplamda yaklaşık $size yer kaplar; özgün dosya $source. Devam edilsin mi?';
  }

  @override
  String get splitLargeContinue => 'Devam et';

  @override
  String get splitFilesAction => 'Böl';

  @override
  String get splitChange => 'Dosyayı değiştir';

  @override
  String get splitChoose => 'PDF seç';

  @override
  String get splitEmptyBody =>
      'Bir PDF seçin, sonra hangi sayfaların ayrı dosya olacağını belirtin.';

  @override
  String splitFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya',
      one: '1 dosya',
    );
    return '$_temp0';
  }

  @override
  String get rotateTitle => 'Sayfaları döndür';

  @override
  String get rotatePickerTitle => 'Döndürülecek PDF’yi seçin';

  @override
  String get rotateEmptyBody =>
      'Bir PDF seçin, sonra ters duran sayfaları çevirin.';

  @override
  String get rotateChoose => 'PDF seç';

  @override
  String get rotateChange => 'Dosyayı değiştir';

  @override
  String get rotateOpening => 'Dosya açılıyor…';

  @override
  String get rotateOpenFailed => 'Bu dosya açılamadı. Dosya bozuk olabilir.';

  @override
  String get rotatePasswordNeeded =>
      'Korumalı bir dosyanın sayfalarını göstermek için parolası gerekir.';

  @override
  String get rotateEnterPassword => 'Parolayı girin';

  @override
  String rotateSourceDetail(String pages, String size) {
    return '$pages · $size';
  }

  @override
  String rotatePageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
      one: '1 sayfa',
    );
    return '$_temp0';
  }

  @override
  String get rotateHint =>
      'Sayfaları seçmek için dokunun, sonra döndürün. Döndür’e basana kadar hiçbir şey değişmez.';

  @override
  String rotateSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa seçili',
      one: '1 sayfa seçili',
      zero: 'Seçili sayfa yok',
    );
    return '$_temp0';
  }

  @override
  String get rotateSelectAll => 'Tümünü seç';

  @override
  String get rotateClearSelection => 'Seçimi temizle';

  @override
  String get rotateLeft => 'Sola çevir';

  @override
  String get rotateRight => 'Sağa çevir';

  @override
  String get rotateUndo => 'Geri al';

  @override
  String get rotateRedo => 'Yinele';

  @override
  String get rotateReset => 'Sıfırla';

  @override
  String rotatePageTile(int number) {
    return 'Sayfa $number';
  }

  @override
  String rotatePageTurned(int number, int value) {
    return 'Sayfa $number, saat yönünde $value derece döndürüldü';
  }

  @override
  String rotateTurnPage(int number) {
    return '$number. sayfayı sağa çevir';
  }

  @override
  String rotateChangedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa döndürülecek',
      one: '1 sayfa döndürülecek',
    );
    return '$_temp0';
  }

  @override
  String get rotateNoChange => 'En az bir sayfayı döndürün.';

  @override
  String get rotateChecking => 'Dosya denetleniyor…';

  @override
  String get rotateNameLabel => 'Yeni dosyanın adı';

  @override
  String get rotateAction => 'Döndür';

  @override
  String get rotateSignedNote =>
      'Bu dosya dijital olarak imzalı. Yeni dosya imzalı belge olmayacak.';

  @override
  String get rotateSignedTitle => 'Bu dosya dijital olarak imzalı';

  @override
  String get rotateSignedBody =>
      'Sayfaları döndürmek belgeyi değiştirir. Yeni dosya imzalı belge değildir ve imzasına geçerli olarak güvenilmemelidir. Özgün dosya değişmez ve imzasını korur.';

  @override
  String get rotateSignedContinue => 'Yeni kopya oluştur';

  @override
  String get rotateTurning => 'Sayfalar döndürülüyor…';

  @override
  String get rotateWriting => 'Yeni dosya yazılıyor';

  @override
  String get rotateCheckingResult => 'Yeni dosya denetleniyor';

  @override
  String get rotateSaving => 'Yeni dosya kaydediliyor';

  @override
  String get rotateDoneTitle => 'Sayfalar döndürüldü';

  @override
  String rotateDoneDetail(int current, int total) {
    return 'Döndürülen sayfa: $current / $total';
  }

  @override
  String get rotateDoneNote =>
      'Özgün dosya değişmedi. Yeni dosya Dosyalar\'da.';

  @override
  String get rotateDoneSigned =>
      'Özgün dosya imzasını korur. Bu imza yeni dosya için geçerli değildir.';

  @override
  String get rotateDeleteNew => 'Yeni dosyayı sil';

  @override
  String get rotateDeleted => 'Yeni dosya çöp kutusuna taşındı.';

  @override
  String get rotateErrorTitle => 'Döndürülemedi';

  @override
  String rotateErrorSpace(String needed, String available) {
    return 'Yeterli boş alan yok: yaklaşık $needed gerekiyor, $available boş. Alan açıp yeniden deneyin.';
  }

  @override
  String rotateErrorMemory(String needed, String available) {
    return 'Bu dosya için yeterli bellek yok: yaklaşık $needed gerekiyor, $available kullanılabilir. Diğer uygulamaları kapatıp yeniden deneyin.';
  }

  @override
  String get rotateErrorResources =>
      'Telefonun boş alanı ve belleği denetlenemedi, bu yüzden döndürme başlamadı.';

  @override
  String rotateErrorUnreadable(String name) {
    return '$name okunamadı. Dosya bozuk olabilir.';
  }

  @override
  String get rotateErrorUnreadableGeneric =>
      'Dosya okunamadı. Dosya bozuk olabilir.';

  @override
  String get rotateErrorMissing => 'Dosya artık kitaplığınızda yok.';

  @override
  String get rotateErrorPassword => 'Korumalı bir dosya için parola gerekiyor.';

  @override
  String get rotateErrorChanged =>
      'Dosya gösterilen dosya değil (değişmiş ya da sayfaları farklı). Yeniden açın.';

  @override
  String get rotateErrorInvalid =>
      'Yeni dosya denetimden geçmedi (sayfaları, yer imleri ya da koruması olması gerektiği gibi değildi), bu yüzden hiçbir şey kaydedilmedi.';

  @override
  String get rotateErrorNoSpace =>
      'Telefonun alanı doldu. Hiçbir şey kaydedilmedi.';

  @override
  String get rotateErrorUnknown =>
      'Döndürme başarısız oldu. Hiçbir şey kaydedilmedi.';

  @override
  String get rotateCancelled =>
      'Döndürme iptal edildi. Hiçbir şey kaydedilmedi.';

  @override
  String get rotateBackBlocked => 'Önce döndürmeyi iptal edin.';

  @override
  String get rotateFilesAction => 'Sayfaları döndür';

  @override
  String get toolsRowRotate => 'Sayfaları döndür';

  @override
  String get reorderTitle => 'Sayfaları sırala';

  @override
  String get reorderPickerTitle => 'Sıralanacak PDF’yi seçin';

  @override
  String get reorderHint =>
      'Bir sayfayı tutamacından sürükleyin ya da oklarla taşıyın. Sırayı kaydet’e basana kadar hiçbir şey değişmez.';

  @override
  String get reorderAction => 'Sırayı kaydet';

  @override
  String reorderDragHandle(int number) {
    return '$number. sayfayı sürükle';
  }

  @override
  String reorderMoveUp(int number) {
    return '$number. sayfayı yukarı taşı';
  }

  @override
  String reorderMoveDown(int number) {
    return '$number. sayfayı aşağı taşı';
  }

  @override
  String reorderPosition(int current, int total) {
    return '$current / $total. sıra';
  }

  @override
  String reorderChangedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa yer değiştirdi',
      one: '1 sayfa yer değiştirdi',
    );
    return '$_temp0';
  }

  @override
  String get reorderNoChange => 'En az bir sayfayı taşıyın.';

  @override
  String get reorderSignedBody =>
      'Sayfa sırasını değiştirmek belgeyi değiştirir. Yeni dosya imzalı belge değildir ve imzasına geçerli olarak güvenilmemelidir. Özgün dosya değişmez ve imzasını korur.';

  @override
  String get reorderMoving => 'Sayfalar sıralanıyor…';

  @override
  String get reorderDoneTitle => 'Sayfalar sıralandı';

  @override
  String reorderDoneDetail(int current, int total) {
    return 'Yer değiştiren sayfa: $current / $total';
  }

  @override
  String get reorderErrorTitle => 'Sıralanamadı';

  @override
  String get reorderErrorResources =>
      'Telefonun boş alanı ve belleği denetlenemedi, bu yüzden sıralama başlamadı.';

  @override
  String get reorderErrorInvalid =>
      'Yeni dosya denetimden geçmedi (sayfaları, sırası, yer imleri veya koruması olması gerektiği gibi değildi), bu yüzden hiçbir şey kaydedilmedi.';

  @override
  String get reorderErrorUnknown =>
      'Sıralama başarısız oldu. Hiçbir şey kaydedilmedi.';

  @override
  String get reorderCancelled =>
      'Sıralama iptal edildi. Hiçbir şey kaydedilmedi.';

  @override
  String get reorderBackBlocked => 'Önce sıralamayı iptal edin.';

  @override
  String get reorderFilesAction => 'Sayfaları sırala';

  @override
  String get toolsRowReorder => 'Sayfaları sırala';

  @override
  String get reorderProtected =>
      'Bu PDF korumalı. Yeni dosya parola korumasını koruyamaz ve uygulama korumayı sizi bilgilendirmeden kaldırmaz, bu yüzden sayfaları sıralanamaz.';

  @override
  String get reorderLosesNote =>
      'Yeni dosya sayfaları ve içeriklerini korur. Özgün dosyanın yer imlerini, sayfa etiketlerini ve form alanlarını korumaz.';

  @override
  String get extractTitle => 'Sayfa çıkar veya sil';

  @override
  String get extractPickerTitle => 'PDF seçin';

  @override
  String get extractModeExtract => 'Çıkar';

  @override
  String get extractModeDelete => 'Sil';

  @override
  String get extractHintExtract =>
      'Yeni dosyada olmasını istediğiniz sayfalara dokunun. Yeni dosya oluştur’a basana kadar hiçbir şey değişmez.';

  @override
  String get extractHintDelete =>
      'Yeni dosyada istemediğiniz sayfalara dokunun. Yeni dosya oluştur’a basana kadar hiçbir şey değişmez.';

  @override
  String extractSummary(int current, int total) {
    return 'Yeni dosyada $total sayfadan $current tanesi olacak';
  }

  @override
  String get extractNeedExtract => 'Çıkarmak için en az bir sayfa seçin.';

  @override
  String get extractNeedDelete => 'Silmek için en az bir sayfa seçin.';

  @override
  String get extractAllExtract =>
      'Tüm sayfalar seçili. Hepsini çıkarmak dosyayı kopyalamaktan ibaret olur.';

  @override
  String get extractAllDelete =>
      'Tüm sayfalar seçili. Bir dosyada en az bir sayfa kalmalı.';

  @override
  String get extractAction => 'Yeni dosya oluştur';

  @override
  String get extractLosesNote =>
      'Yeni dosya sayfaları, içeriklerini, web bağlantılarını ve notları korur. Özgün dosyanın yer imlerini, sayfa bağlantılarını, sayfa etiketlerini, form alanlarını, başlığını, yazarını ve erişilebilirlik etiketlerini korumaz.';

  @override
  String get extractSignedBody =>
      'Bazı sayfalardan yeni bir dosya yapmak belgeyi değiştirir. Yeni dosya imzalı belge değildir ve imzasına geçerli olarak güvenilmemelidir. Özgün dosya değişmez ve imzasını korur.';

  @override
  String get extractProtected =>
      'Bu PDF korumalı. Yeni dosya parola korumasını koruyamaz ve uygulama korumayı sizi bilgilendirmeden kaldırmaz, bu yüzden sayfaları çıkarılamaz veya silinemez.';

  @override
  String get extractWorking => 'Yeni dosya oluşturuluyor…';

  @override
  String get extractDoneTitle => 'Yeni dosya oluşturuldu';

  @override
  String extractDoneDetail(int current, int total) {
    return 'Yeni dosyadaki sayfa: $total sayfadan $current';
  }

  @override
  String get extractErrorTitle => 'Yeni dosya oluşturulamadı';

  @override
  String get extractErrorResources =>
      'Telefonun boş alanı ve belleği denetlenemedi, bu yüzden hiçbir şey yapılmadı.';

  @override
  String get extractErrorInvalid =>
      'Yeni dosya denetimden geçmedi (sayfaları, sırası, boyutu veya metni olması gerektiği gibi değildi), bu yüzden hiçbir şey kaydedilmedi.';

  @override
  String get extractErrorUnknown =>
      'Yeni dosya oluşturulamadı. Hiçbir şey kaydedilmedi.';

  @override
  String get extractCancelled => 'İptal edildi. Hiçbir şey kaydedilmedi.';

  @override
  String get extractBackBlocked => 'Önce yeni dosyayı iptal edin.';

  @override
  String get extractFilesAction => 'Sayfa çıkar veya sil';

  @override
  String get compressPickerTitle => 'Sıkıştırılacak PDF’yi seçin';

  @override
  String get compressHint =>
      'Dosyadaki resimlerin ne kadar küçültüleceğini seçin. Yeni dosya bir kopyadır; bu dosya değişmez.';

  @override
  String get compressLevelLight => 'Hafif';

  @override
  String get compressLevelBalanced => 'Dengeli';

  @override
  String get compressLevelStrong => 'Güçlü';

  @override
  String compressLevelDetail(int value, int number) {
    return 'Resimler en fazla $value dpi, JPEG kalitesi $number';
  }

  @override
  String get compressAction => 'Sıkıştır';

  @override
  String get compressNote =>
      'Yalnızca resimler küçültülür. Metin, çizimler, yer imleri, bağlantılar, sayfa etiketleri, formlar ve dosya bilgileri olduğu gibi kalır. Taranmış dosya çok küçülür; büyük resmi olmayan dosya küçülmeyebilir, bu durumda yeni dosya oluşturulmaz.';

  @override
  String get compressSignedBody =>
      'Sıkıştırma dosyanın tamamını yeniden yazar. Yeni dosya imzalı belge değildir ve imzasına geçerli olarak güvenilmemelidir. Özgün dosya değişmez ve imzasını korur.';

  @override
  String get compressProtected =>
      'Bu PDF korumalı. Korumalı dosyalar için sıkıştırma güvenli hale getirilmedi ve uygulama korumayı sizi bilgilendirmeden kaldırmaz, bu yüzden sıkıştırılamaz.';

  @override
  String get compressWorking => 'Resimler küçültülüyor…';

  @override
  String get compressDoneTitle => 'Dosya sıkıştırıldı';

  @override
  String compressDoneSizes(String first, String second) {
    return 'Önce: $first · Sonra: $second';
  }

  @override
  String compressDoneSaved(int value) {
    return '%$value tasarruf edildi';
  }

  @override
  String get compressErrorTitle => 'Sıkıştırılamadı';

  @override
  String compressErrorTooLarge(String needed, String available) {
    return 'Bu dosya ($needed), bu telefonda bu aracın alabileceği en büyük dosyadan ($available) büyük.';
  }

  @override
  String get compressErrorNothing =>
      'Bu dosya belirgin biçimde küçültülemedi (büyük resmi yok ya da resimleri zaten küçük), bu yüzden yeni dosya oluşturulmadı.';

  @override
  String get compressErrorInvalid =>
      'Yeni dosya denetimden geçmedi (sayfaları, metni, boyutu veya yer imleri olması gerektiği gibi değildi), bu yüzden hiçbir şey kaydedilmedi.';

  @override
  String get compressErrorResources =>
      'Telefonun boş alanı ve belleği denetlenemedi, bu yüzden sıkıştırma başlamadı.';

  @override
  String get compressErrorUnknown =>
      'Sıkıştırma başarısız oldu. Hiçbir şey kaydedilmedi.';

  @override
  String get compressCancelled =>
      'Sıkıştırma iptal edildi. Hiçbir şey kaydedilmedi.';

  @override
  String get compressBackBlocked => 'Önce sıkıştırmayı iptal edin.';

  @override
  String get ocrActionExtractText => 'Metni çıkar';

  @override
  String get ocrSetupMessage =>
      'Bu belgenin sayfalarındaki metni okur. Her şey bu telefonda olur; hiçbir şey bir yere gönderilmez.';

  @override
  String get ocrLanguagesLabel => 'Belgedeki diller';

  @override
  String get ocrArabicBeta =>
      'Arapça okuma beta aşamasındadır. Rakamları, adları ve tarihleri kullanmadan önce kontrol edin.';

  @override
  String get ocrReadButton => 'Metni oku';

  @override
  String get ocrReadAgain => 'Yeniden oku';

  @override
  String ocrReadingPage(int current, int total) {
    return 'Sayfa $current / $total okunuyor';
  }

  @override
  String get ocrPreparing => 'Hazırlanıyor…';

  @override
  String get ocrStopping => 'Durduruluyor…';

  @override
  String get ocrKeepOpenNote =>
      'Okurken uygulama açık kalsın. Ekran açık kalır. Durdurursanız hiçbir şey kaydedilmez.';

  @override
  String ocrPageOfTotal(int position, int total) {
    return 'Sayfa $position / $total';
  }

  @override
  String ocrPage(int number) {
    return 'Sayfa $number';
  }

  @override
  String get ocrPreviousPage => 'Önceki sayfa';

  @override
  String get ocrNextPage => 'Sonraki sayfa';

  @override
  String get ocrNoTextOnPage => 'Bu sayfada metin bulunamadı.';

  @override
  String get ocrFindHint => 'Metinde ara';

  @override
  String get ocrFindClear => 'Temizle';

  @override
  String ocrFindCount(int position, int count) {
    return '$position / $count';
  }

  @override
  String get ocrFindNone => 'Eşleşme yok';

  @override
  String get ocrFindNext => 'Sonraki eşleşme';

  @override
  String get ocrFindPrevious => 'Önceki eşleşme';

  @override
  String get ocrCopyPage => 'Bu sayfayı kopyala';

  @override
  String get ocrCopyAll => 'Tüm metni kopyala';

  @override
  String get ocrCopied => 'Metin kopyalandı';

  @override
  String get ocrShareText => 'Metin dosyası olarak paylaş';

  @override
  String get ocrOpenDocument => 'Belgeyi aç';

  @override
  String get ocrErrorEngine => 'Metin okunamadı. Yeniden deneyin.';

  @override
  String get ocrErrorUnsupported => 'Bu tür belgeden metin okunamaz.';

  @override
  String get ocrErrorPassword =>
      'Bu PDF parola ile korunuyor, bu yüzden metni okunamaz.';

  @override
  String get ocrErrorUnreadable => 'Dosya açılamadı.';

  @override
  String get ocrErrorFiles => 'Metin açılamadı.';

  @override
  String get filesOpenTrash => 'Çöp kutusu';

  @override
  String get trashTitle => 'Çöp kutusu';

  @override
  String trashNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
    );
    return 'Silinen belgeler $_temp0 burada kalır, sonra kalıcı olarak silinir.';
  }

  @override
  String get trashEmptyTitle => 'Çöp kutusu boş';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
    );
    return 'Sildiğiniz belgeler kalıcı olarak silinmeden önce burada $_temp0 bekler.';
  }

  @override
  String get trashRestore => 'Geri yükle';

  @override
  String get trashDeleteForever => 'Kalıcı olarak sil';

  @override
  String get trashEmptyAction => 'Çöp kutusunu boşalt';

  @override
  String get trashDeleteTitle => 'Kalıcı olarak silinsin mi?';

  @override
  String trashDeleteMessage(String name) {
    return '“$name” ve dosyaları kalıcı olarak silinecek. Bu işlem geri alınamaz.';
  }

  @override
  String get trashEmptyConfirmTitle => 'Çöp kutusu boşaltılsın mı?';

  @override
  String trashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count belge',
    );
    return '$_temp0 kalıcı olarak silinecek. Bu işlem geri alınamaz.';
  }

  @override
  String trashRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count belge geri yüklendi',
      one: 'Belge geri yüklendi',
    );
    return '$_temp0';
  }

  @override
  String trashDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count belge kalıcı olarak silindi',
      one: 'Kalıcı olarak silindi',
      zero: 'Hiçbir şey silinmedi',
    );
    return '$_temp0';
  }

  @override
  String get trashPartial => 'Bazı belgeler silinemedi. Hâlâ çöp kutusunda.';

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün kaldı',
      zero: 'Bugün silinecek',
    );
    return '$_temp0';
  }

  @override
  String get ocrPickerTitle => 'Okunacak belgeyi seçin';

  @override
  String get ocrPickerEmpty =>
      'Henüz okunacak belge yok. Bir PDF ya da resim içe aktarın veya bir sayfa tarayın.';

  @override
  String get toolsGroupAssistant => 'Asistan';

  @override
  String get toolsRowAssistant => 'Belge Asistanı';

  @override
  String get assistantTitle => 'Belge Asistanı';

  @override
  String get assistantStartTitle => 'Bir belge hakkında sorun';

  @override
  String get assistantStartMessage =>
      'Kitaplığınızdan bir PDF veya tarama seçin. Asistan belgeyi okur, özetler ve sorularınızı yalnızca belgede yazanlara dayanarak yanıtlar.';

  @override
  String get assistantChooseDocument => 'Belge seç';

  @override
  String get assistantOnlineNote =>
      'Asistan internet bağlantısı gerektirir. Uygulamanın geri kalanı bağlantı olmadan çalışır.';

  @override
  String get assistantPickerTitle => 'Hangi belge?';

  @override
  String get assistantPickerEmpty =>
      'Henüz sorulacak bir belge yok. Önce bir PDF içe aktarın veya tarayın.';

  @override
  String get assistantConsentTitle => 'Bu belge gönderilsin mi?';

  @override
  String assistantConsentMessage(String title, String name, String value) {
    return '“$title” belgesinin metni, özeti yazmak ve sorularınızı yanıtlamak için internet üzerinden $value sunucusu aracılığıyla $name hizmetine gönderilecek. Orada hiçbir şey saklanmaz. Uygulamanın geri kalanı telefonunuzda kalır.';
  }

  @override
  String get assistantSend => 'Gönder';

  @override
  String get assistantWritingSummary => 'Özet yazılıyor…';

  @override
  String get assistantSummaryTitle => 'Özet';

  @override
  String assistantTruncated(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: 'ilk $pages sayfası',
      one: 'ilk sayfası',
    );
    return 'Belge uzun olduğundan yalnızca $_temp0 kullanıldı.';
  }

  @override
  String get assistantComposerHint => 'Belge hakkında sorun';

  @override
  String get assistantThinking => 'Düşünüyor…';

  @override
  String get assistantMenuNewChat => 'Yeni sohbet';

  @override
  String get assistantMenuChangeDocument => 'Belgeyi değiştir';

  @override
  String get assistantMenuServer => 'Sunucu adresi';

  @override
  String get assistantServerLabel => 'Asistan sunucusunun adresi';

  @override
  String get assistantServerInvalid =>
      'Sunucunun güvenli adresini, https:// ile başlayarak girin.';

  @override
  String get assistantServerOk => 'Asistan sunucusuna bağlandı.';

  @override
  String get assistantServerDown =>
      'Asistan sunucusuna ulaşılamıyor. İnterneti ve sunucu adresini kontrol edin.';

  @override
  String assistantServerNoKey(String name) {
    return 'Asistan sunucusunda henüz $name anahtarı yok.';
  }

  @override
  String get assistantErrorPassword =>
      'Bu PDF parola ile korunuyor, bu yüzden burada okunamaz.';

  @override
  String get assistantErrorUnreadable => 'Bu belge açılamadı.';

  @override
  String get assistantErrorNoText => 'Bu belgede metin bulunamadı.';

  @override
  String get assistantErrorReading => 'Belge okunamadı. Tekrar deneyin.';

  @override
  String get assistantErrorBadAddress =>
      'Sunucu adresi eksik veya geçersiz. Menüden ayarlayın.';

  @override
  String get assistantErrorNoConnection =>
      'Asistana bağlanılamadı. İnterneti ve sunucu adresini kontrol edip tekrar deneyin.';

  @override
  String get assistantErrorTimeout =>
      'Asistan yanıt vermekte çok gecikti. Tekrar deneyin.';

  @override
  String assistantErrorNotConfigured(String name) {
    return 'Asistan sunucusunda henüz $name anahtarı yok.';
  }

  @override
  String get assistantErrorBusy =>
      'Hizmet şu anda yoğun. Biraz bekleyip tekrar deneyin.';

  @override
  String get assistantErrorTooLarge => 'Bu belge asistan için çok büyük.';

  @override
  String get assistantErrorBlocked =>
      'Hizmet bu içerik hakkında yanıt vermeyi reddetti.';

  @override
  String get assistantErrorEmpty => 'Asistan yanıt döndürmedi. Tekrar deneyin.';

  @override
  String get assistantErrorServer =>
      'Sunucuda bir sorun oluştu. Tekrar deneyin.';

  @override
  String get assistantReadyTitle => 'Belgeniz hazır';

  @override
  String get assistantReadyHint =>
      'Özeti okumak ve sorularınızı sormak için robota veya düğmeye dokunun.';

  @override
  String get assistantOpenChat => 'Sohbeti aç';

  @override
  String get assistantRobotLabel => 'Asistan robotu';

  @override
  String get assistantRobotHintChat => 'Sohbeti açar';

  @override
  String get assistantRobotHintChoose => 'Belge seçer';

  @override
  String get assistantStatusReady => 'Sorularınıza hazır';

  @override
  String get assistantStatusAnswering => 'Yanıtlıyor…';

  @override
  String get homeAssistantSubtitle =>
      'Bir belgeyi özetleyin ve ona sorular sorun';

  @override
  String get assistantErrorUnauthorized =>
      'Erişim kodu eksik veya yanlış. Menüdeki Sunucu adresi bölümüne girin.';

  @override
  String get assistantServerCodeLabel => 'Erişim kodu';

  @override
  String assistantServerUsed(String value) {
    return 'Sunucu: $value';
  }

  @override
  String get assistantServerWaking =>
      'Sunucu uyanıyor. Bu bir dakikayı bulabilir…';

  @override
  String get assistantUploadHint =>
      'Kitaplığınızdan bir PDF veya taranmış sayfalar';

  @override
  String get assistantStepRead => 'Oku';

  @override
  String get assistantStepAnalyze => 'Analiz et';

  @override
  String get assistantStepReady => 'Hazır';

  @override
  String get assistantProblemNetwork => 'Bağlantı kesildi';

  @override
  String get assistantProblemService => 'Sunucu sorunu';

  @override
  String get assistantProblemAccess => 'Erişim gerekli';

  @override
  String get assistantProblemDocument => 'Bu belge kullanılamıyor';

  @override
  String get assistantActionCopy => 'Kopyala';

  @override
  String get assistantActionCopied => 'Kopyalandı';

  @override
  String get assistantTypingLabel => 'Asistan yazıyor';

  @override
  String get assistantEmptyTitle => 'Bu belge hakkında her şeyi sorun';

  @override
  String get assistantEmptyHint =>
      'Bir fikre dokunun ya da aşağıya kendi sorunuzu yazın.';

  @override
  String get assistantExample1 => 'Ana noktalar nelerdir?';

  @override
  String get assistantExample2 => 'Tarih veya son tarih var mı?';

  @override
  String get assistantExample3 => 'İçinde kimler geçiyor?';

  @override
  String get ocrViewLabel => 'Metin görünümü';

  @override
  String get ocrViewOrganised => 'Düzenli';

  @override
  String get ocrViewOriginal => 'Orijinal';

  @override
  String get ocrEditPage => 'Metni düzenle';

  @override
  String ocrEditTitle(int number) {
    return '$number. sayfayı düzenle';
  }

  @override
  String get ocrEditHint => 'Sayfa metni';

  @override
  String get ocrEditNote =>
      'Motorun okuduğu metin saklanır; görmek için «Orijinal»e geçin.';

  @override
  String get ocrEditSaved => 'Değişiklik kaydedildi';

  @override
  String get ocrEditRestored => 'Düzenli metin geri yüklendi';

  @override
  String get ocrEditReset => 'Düzenli metni geri yükle';

  @override
  String get ocrReadAgainEditedTitle => 'Düzeltmeleriniz değiştirilsin mi?';

  @override
  String get ocrReadAgainEditedMessage =>
      'Düzelttiğiniz sayfalar yeniden okunacak ve düzeltmeleriniz kaybolacak.';

  @override
  String get ocrEdited => 'Sizin düzenlediğiniz';

  @override
  String get ocrShareOriginal => 'Orijinal metni paylaş';

  @override
  String get ocrNoLayoutNote =>
      'Bu sayfa düzenli görünüm eklenmeden önce okundu, bu yüzden düz paragraflar olarak gösteriliyor. Düzenlemek için belgeyi yeniden okuyun.';

  @override
  String get ocrHeaderLabel => 'Sayfa üst bilgisi';

  @override
  String get ocrFooterLabel => 'Sayfa alt bilgisi';

  @override
  String get ocrPageNumberLabel => 'Sayfa numarası';

  @override
  String get ocrTableLabel => 'Tablo';
}

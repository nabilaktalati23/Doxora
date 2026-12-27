// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSetting => 'Language';

  @override
  String get homePrivacyLine => 'Your documents stay on this phone';

  @override
  String get themeSetting => 'Theme';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeScanTitle => 'Scan document';

  @override
  String get homeScanSubtitle => 'Edges are detected automatically';

  @override
  String get homePdfToolsTitle => 'PDF tools';

  @override
  String get homeAllTools => 'All tools';

  @override
  String get homeRecentTitle => 'Recent';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get toolMerge => 'Merge';

  @override
  String get toolSplit => 'Split';

  @override
  String get toolCompress => 'Compress';

  @override
  String get toolImagesToPdf => 'Images to PDF';

  @override
  String get notAvailableYet => 'This isn\'t available yet';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get navDesk => 'Desk';

  @override
  String get navFiles => 'Files';

  @override
  String get navTools => 'Tools';

  @override
  String get filesSearchHint => 'Search names and document text';

  @override
  String get filesSearchClear => 'Clear search';

  @override
  String get filesViewAsGrid => 'Show as grid';

  @override
  String get filesViewAsList => 'Show as list';

  @override
  String get filesEmptyTitle => 'No documents yet';

  @override
  String get filesEmptyMessage =>
      'Documents you scan or import will appear here';

  @override
  String get filesNoResultsTitle => 'Nothing found';

  @override
  String get filesNoResultsMessage => 'There are no documents to search yet';

  @override
  String get toolsSoonNote => 'These tools arrive in a later update.';

  @override
  String get toolsGroupOrganize => 'Organize';

  @override
  String get toolsGroupConvert => 'Convert';

  @override
  String get toolsGroupOptimize => 'Optimize';

  @override
  String get toolsGroupRecognize => 'Recognize text';

  @override
  String get toolsRowMerge => 'Merge PDFs';

  @override
  String get toolsRowSplit => 'Split PDF';

  @override
  String get toolsRowExtract => 'Extract or delete pages';

  @override
  String get toolsRowImagesToPdf => 'Images to PDF';

  @override
  String get toolsRowPdfToImages => 'PDF to images';

  @override
  String get toolsRowCompress => 'Compress PDF';

  @override
  String get toolsRowExtractText => 'Extract text';

  @override
  String get toolsRowSearchable => 'Searchable PDF';

  @override
  String get filesImport => 'Import';

  @override
  String get filesSortTitle => 'Sort by';

  @override
  String get filesSortNewest => 'Newest first';

  @override
  String get filesSortOldest => 'Oldest first';

  @override
  String get filesSortNameAsc => 'Name, A to Z';

  @override
  String get filesSortNameDesc => 'Name, Z to A';

  @override
  String get filesSortLargest => 'Largest first';

  @override
  String get filesSortSmallest => 'Smallest first';

  @override
  String get filesFilterAll => 'All';

  @override
  String get filesCategoryPdf => 'PDF';

  @override
  String get filesCategoryImages => 'Images';

  @override
  String get filesCategoryWord => 'Word';

  @override
  String get filesCategorySpreadsheets => 'Spreadsheets';

  @override
  String get filesCategoryPresentations => 'Presentations';

  @override
  String get filesCategoryText => 'Text';

  @override
  String get filesMoreOptions => 'More options';

  @override
  String get filesActionShare => 'Share';

  @override
  String get filesActionRename => 'Rename';

  @override
  String get filesActionDelete => 'Delete';

  @override
  String get filesSelectAll => 'Select all';

  @override
  String get filesCancelSelection => 'Cancel selection';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get filesRenameTitle => 'Rename document';

  @override
  String get filesRenameLabel => 'Name';

  @override
  String get filesRenameBlank => 'Enter a name';

  @override
  String filesRenameTooLong(int max) {
    return 'Use at most $max characters';
  }

  @override
  String get filesUndo => 'Undo';

  @override
  String get filesActionFailed => 'That did not work. Please try again.';

  @override
  String get filesPreviewNotAvailable =>
      'Opening documents isn\'t available yet';

  @override
  String get filesLoadingLabel => 'Loading documents';

  @override
  String get filesErrorTitle => 'Couldn\'t load your documents';

  @override
  String get filesErrorMessage =>
      'Something went wrong while reading the library. Your documents are still on this phone.';

  @override
  String get filesRetry => 'Try again';

  @override
  String get filesNoMatchMessage =>
      'No document matches. Try another word or category.';

  @override
  String get filesClearFilters => 'Clear filters';

  @override
  String get filesEmptyImportMessage =>
      'Import PDF, image, Office and text files from this phone. They stay on it.';

  @override
  String filesImporting(int current, int total) {
    return 'Importing $current of $total';
  }

  @override
  String filesImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents imported',
      one: '1 document imported',
    );
    return '$_temp0';
  }

  @override
  String filesImportDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files were already in the library',
      one: '1 file was already in the library',
    );
    return '$_temp0';
  }

  @override
  String filesImportFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files couldn\'t be imported',
      one: '1 file couldn\'t be imported',
    );
    return '$_temp0';
  }

  @override
  String get filesImportUnsupported => 'This file type isn\'t supported';

  @override
  String get filesImportDamaged =>
      'The file is damaged or isn\'t what its name says';

  @override
  String get filesImportUnreadable => 'The file couldn\'t be read';

  @override
  String get filesImportNotSaved => 'The file couldn\'t be saved on this phone';

  @override
  String filesDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents deleted',
      one: 'Document deleted',
    );
    return '$_temp0';
  }

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents',
      one: '1 document',
    );
    return '$_temp0';
  }

  @override
  String filesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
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
  String get scannerClose => 'Close the scanner';

  @override
  String get scannerFlashOff => 'Flash: off';

  @override
  String get scannerFlashAuto => 'Flash: automatic';

  @override
  String get scannerFlashTorch => 'Light: on';

  @override
  String get scannerShutter => 'Take a picture of the page';

  @override
  String get scannerHintSearching => 'Point at a page';

  @override
  String get scannerHintFound => 'Page found';

  @override
  String get scannerAutoCaptureOn => 'Auto-capture: on';

  @override
  String get scannerAutoCaptureOff => 'Auto-capture: off';

  @override
  String get scannerHintHold => 'Hold still';

  @override
  String get scannerDone => 'Done';

  @override
  String scannerSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages saved',
      one: '1 page saved',
    );
    return '$_temp0';
  }

  @override
  String get scannerSaveFailed =>
      'The page could not be saved. Check the free space on your phone, then try again.';

  @override
  String scannerDocumentTitle(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Scan $dateString, $timeString';
  }

  @override
  String get scannerView => 'View';

  @override
  String scanViewPageOf(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String scanViewPageNumber(int number) {
    return 'Page $number';
  }

  @override
  String get scanViewPictureMissing => 'The picture of this page is missing.';

  @override
  String get scanViewEmpty => 'This scan has no pages.';

  @override
  String get scanViewOpenFailed => 'The pages could not be opened.';

  @override
  String get editorTitle => 'Edit scan';

  @override
  String get editorClose => 'Close the editor';

  @override
  String get editorCrop => 'Crop';

  @override
  String get editorRotate => 'Rotate';

  @override
  String get editorApply => 'Apply';

  @override
  String get editorAutoDetect => 'Auto-detect';

  @override
  String get editorFullPage => 'Full page';

  @override
  String get editorResetCrop => 'Reset crop';

  @override
  String get editorDetecting => 'Looking for the page';

  @override
  String get editorNoPageFound =>
      'No page was found. The whole photo is selected.';

  @override
  String get editorSaveFailed => 'The change could not be saved. Try again.';

  @override
  String get editorPictureFailed => 'This page could not be shown.';

  @override
  String get editorPreviewLabel => 'Preview of the straightened page';

  @override
  String get editorCropHint => 'Drag the corners to fit the page';

  @override
  String get editorFilter => 'Filter';

  @override
  String get editorAdjust => 'Adjust';

  @override
  String get editorFilterOriginal => 'Original';

  @override
  String get editorFilterAuto => 'Auto';

  @override
  String get editorFilterGrayscale => 'Grayscale';

  @override
  String get editorFilterBlackWhite => 'Black and white';

  @override
  String get editorFilterMagic => 'Magic Color';

  @override
  String get editorRemoveShadows => 'Remove shadows';

  @override
  String get editorBrightness => 'Brightness';

  @override
  String get editorContrast => 'Contrast';

  @override
  String get editorSharpness => 'Sharpness';

  @override
  String get editorResetAdjustments => 'Reset adjustments';

  @override
  String get pagesTitle => 'Pages';

  @override
  String get pagesAdd => 'Add page';

  @override
  String get pagesPreview => 'Preview in order';

  @override
  String get pagesPreviewTitle => 'Final order';

  @override
  String get pagesOriginals => 'Original photos';

  @override
  String pagesTileOptions(int number) {
    return 'Options for page $number';
  }

  @override
  String get pagesMoveEarlier => 'Move earlier';

  @override
  String get pagesMoveLater => 'Move later';

  @override
  String get pagesMoveFirst => 'Move to the start';

  @override
  String get pagesMoveLast => 'Move to the end';

  @override
  String get pagesReplace => 'Retake this page';

  @override
  String get pagesDeletePage => 'Delete page';

  @override
  String get pagesDeleted => 'Page deleted';

  @override
  String get pagesScanDeleted => 'Scan deleted';

  @override
  String get pagesReplaced => 'Page replaced';

  @override
  String pagesMoved(int position) {
    return 'Page moved to position $position';
  }

  @override
  String get pagesDragHint => 'Hold a page and drag to reorder';

  @override
  String scannerRetake(int number) {
    return 'Retake page $number';
  }

  @override
  String get scannerStarting => 'Opening the camera';

  @override
  String get scannerStartingNote =>
      'The camera is used only to scan your pages. Pictures never leave your phone.';

  @override
  String get scannerDeniedTitle => 'Camera access is off';

  @override
  String get scannerDeniedMessage =>
      'To scan a page, allow this app to use the camera. Nothing leaves your phone.';

  @override
  String get scannerAllowCamera => 'Allow the camera';

  @override
  String get scannerBlockedTitle => 'Camera access is blocked';

  @override
  String get scannerBlockedMessage =>
      'Open your phone\'s Settings, choose Apps, then this app, then Permissions, and allow the camera. Then come back and try again.';

  @override
  String get scannerTryAgain => 'Try again';

  @override
  String get scannerNoCameraTitle => 'No camera available';

  @override
  String get scannerNoCameraMessage =>
      'This device has no camera that the app can use.';

  @override
  String get scannerFailedTitle => 'The camera could not start';

  @override
  String get scannerFailedMessage =>
      'Close any other app that is using the camera, then try again.';

  @override
  String get scannerCaptureFailed =>
      'The picture could not be taken. Try again.';

  @override
  String scannerTakenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pictures taken',
      one: '1 picture taken',
    );
    return '$_temp0';
  }

  @override
  String get editorDone => 'Done';

  @override
  String get exportTitle => 'Finish document';

  @override
  String get exportQuestion => 'Happy with this document?';

  @override
  String get exportNote =>
      'Nothing is saved or sent until you choose an action below. Your scan and its edits are kept.';

  @override
  String get exportPagesHeading => 'Pages';

  @override
  String get exportChoosePages => 'Choose pages';

  @override
  String get exportChoosePagesDone => 'Done choosing';

  @override
  String exportSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages chosen',
      one: '1 page chosen',
    );
    return '$_temp0';
  }

  @override
  String exportPageChosen(int number) {
    return 'Page $number, chosen';
  }

  @override
  String exportPageNotChosen(int number) {
    return 'Page $number, not chosen';
  }

  @override
  String get exportPreview => 'Preview the complete document';

  @override
  String get exportNameLabel => 'File name';

  @override
  String get exportNameHint =>
      'Used for the PDF, the images and the document\'s name';

  @override
  String get exportNameEmpty => 'Enter a name';

  @override
  String get exportNameTooLong => 'Use 100 characters or fewer';

  @override
  String get exportNameBadCharacters =>
      'Remove these characters, and a dot at the end: \\ / : * ? \" < > |';

  @override
  String get exportQualityLabel => 'Quality';

  @override
  String get exportQualityHigh => 'High (200 dpi)';

  @override
  String get exportQualityStandard => 'Standard (150 dpi)';

  @override
  String get exportQualityHighNote =>
      'Best for printing and reading. Larger file.';

  @override
  String get exportQualityStandardNote =>
      'A smaller file and less memory. Fine for sharing.';

  @override
  String get exportPaperLabel => 'Page size';

  @override
  String get exportPaperFit => 'Fit to page';

  @override
  String get exportPaperA4 => 'A4';

  @override
  String get exportPaperLetter => 'Letter';

  @override
  String get exportPaperFitNote =>
      'Each page keeps the shape of your scan, with no margins.';

  @override
  String get exportPaperA4Note => 'A4 pages with a 10 mm margin.';

  @override
  String get exportPaperLetterNote => 'Letter pages with a 10 mm margin.';

  @override
  String get exportSavePdf => 'Save as PDF';

  @override
  String get exportSharePdf => 'Share PDF';

  @override
  String get exportImages => 'Export as images';

  @override
  String exportImagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count images',
      one: 'Export 1 image',
    );
    return '$_temp0';
  }

  @override
  String get exportContinueEditing => 'Continue editing';

  @override
  String exportPreparingPage(int current, int total) {
    return 'Preparing page $current of $total';
  }

  @override
  String get exportWritingPdf => 'Writing the PDF…';

  @override
  String get exportPreparingImages => 'Preparing the images…';

  @override
  String get exportCancelled => 'Export cancelled. Nothing was saved.';

  @override
  String get exportBackBlocked => 'Cancel the export first.';

  @override
  String get exportSavedTitle => 'PDF saved';

  @override
  String exportSavedDetail(String name, String size) {
    return '$name.pdf, $size';
  }

  @override
  String get exportSavedNote =>
      'It is in Files, and your scan can still be edited.';

  @override
  String get exportSharedTitle => 'PDF shared';

  @override
  String exportSharedNote(String name) {
    return 'The share sheet took $name.pdf.';
  }

  @override
  String get exportImagesTitle => 'Images shared';

  @override
  String exportImagesNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images went',
      one: '1 image went',
    );
    return '$_temp0 to the share sheet.';
  }

  @override
  String get exportShare => 'Share';

  @override
  String get exportSaveCopy => 'Save a copy to phone';

  @override
  String get exportCopySaved => 'Copy saved to your phone.';

  @override
  String get exportCopyFailed => 'The copy could not be saved.';

  @override
  String exportReturn(String app) {
    return 'Return to $app';
  }

  @override
  String get exportAnother => 'Back to options';

  @override
  String get exportErrorTitle => 'Export didn\'t finish';

  @override
  String get exportErrorNoSpace =>
      'Your phone is out of storage space. Free some space and try again.';

  @override
  String get exportErrorPage =>
      'A page couldn\'t be prepared. Try again; your scan is unchanged.';

  @override
  String get exportErrorWrite => 'The file couldn\'t be written. Try again.';

  @override
  String get exportErrorShare => 'The share sheet couldn\'t open. Try again.';

  @override
  String get exportErrorNoPages => 'There are no pages to export.';

  @override
  String get exportErrorUnknown => 'Something went wrong. Try again.';

  @override
  String get exportRetry => 'Retry';

  @override
  String get exportDismiss => 'Dismiss';

  @override
  String get exportPagesAll => 'All pages';

  @override
  String get viewerOpening => 'Opening…';

  @override
  String get viewerGoToPage => 'Go to page';

  @override
  String get viewerPageNumberLabel => 'Page number';

  @override
  String viewerPageNumberInvalid(int total) {
    return 'Enter a page from 1 to $total';
  }

  @override
  String get viewerGo => 'Go';

  @override
  String get viewerPasswordTitle => 'This PDF is protected';

  @override
  String viewerPasswordNote(String title) {
    return 'Enter the password to open $title. It is only used to open the file and is not saved.';
  }

  @override
  String get viewerPasswordLabel => 'Password';

  @override
  String get viewerPasswordWrong => 'That password didn\'t work. Try again.';

  @override
  String get viewerPasswordOpen => 'Open';

  @override
  String get viewerFailedTitle => 'This PDF can\'t be opened';

  @override
  String get viewerFailedDamaged => 'The file is damaged or isn\'t a PDF.';

  @override
  String get viewerFailedUnreadable =>
      'The file couldn\'t be read. It may have been moved or deleted.';

  @override
  String get viewerRetry => 'Retry';

  @override
  String get filesActionViewPdf => 'View PDF';

  @override
  String get exportOpenFile => 'Open file';

  @override
  String get mergeTitle => 'Merge PDFs';

  @override
  String get mergeEmptyTitle => 'Choose the PDFs to merge';

  @override
  String get mergeEmptyBody =>
      'Pick two or more PDFs. They are joined in the order you set, and the originals are not changed.';

  @override
  String get mergeAdd => 'Add PDFs';

  @override
  String mergeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String mergeSummary(String files, String size) {
    return '$files · about $size';
  }

  @override
  String get mergeNameLabel => 'Name of the merged PDF';

  @override
  String get mergeAction => 'Merge';

  @override
  String get mergeNeedTwo => 'Add at least two PDFs to merge.';

  @override
  String mergeLimit(int count) {
    return 'You can merge up to $count files at a time.';
  }

  @override
  String mergeMoveUp(String name) {
    return 'Move $name up';
  }

  @override
  String mergeMoveDown(String name) {
    return 'Move $name down';
  }

  @override
  String mergeRemove(String name) {
    return 'Remove $name from the list';
  }

  @override
  String mergeDragHandle(String name) {
    return 'Drag to move $name';
  }

  @override
  String mergePosition(int position, int total) {
    return 'Number $position of $total';
  }

  @override
  String get mergePickerTitle => 'Choose PDFs';

  @override
  String mergePickerAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count files',
      one: 'Add 1 file',
    );
    return '$_temp0';
  }

  @override
  String get mergePickerEmpty =>
      'There are no other PDFs in your library to add.';

  @override
  String mergePickerRoom(int count) {
    return 'You can add $count more.';
  }

  @override
  String mergeOpening(int done, int total) {
    return 'Opening file $done of $total';
  }

  @override
  String get mergeAssembling => 'Putting the pages together…';

  @override
  String get mergeWriting => 'Writing the merged PDF';

  @override
  String get mergeDoneTitle => 'PDFs merged';

  @override
  String mergeDoneDetail(int pages, String files, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return '$_temp0 from $files, $size';
  }

  @override
  String get mergeDoneNote =>
      'The originals were not changed. The merged PDF is in Files.';

  @override
  String get mergeOpenFile => 'Open the PDF';

  @override
  String get mergeDone => 'Done';

  @override
  String get mergeErrorTitle => 'Could not merge';

  @override
  String mergeErrorCount(int max) {
    return 'Choose between 2 and $max PDFs.';
  }

  @override
  String mergeErrorMissing(String name) {
    return '$name is no longer in your library.';
  }

  @override
  String get mergeErrorMissingGeneric => 'A file is no longer in your library.';

  @override
  String mergeErrorUnreadable(String name) {
    return '$name could not be read. It may be damaged.';
  }

  @override
  String get mergeErrorUnreadableGeneric =>
      'A file could not be read. It may be damaged.';

  @override
  String get mergeErrorKind => 'Only PDF files can be merged.';

  @override
  String get mergeErrorPassword => 'A protected file needs its password.';

  @override
  String get mergeErrorChanged => 'A file changed while merging. Try again.';

  @override
  String get mergeErrorInvalid =>
      'The merged PDF did not pass its check, so nothing was saved.';

  @override
  String get mergeErrorNoSpace =>
      'The phone ran out of space. Nothing was saved.';

  @override
  String mergeErrorSpace(String needed, String available) {
    return 'Not enough free space: about $needed are needed and $available are free. Free some space or choose fewer files.';
  }

  @override
  String mergeErrorMemory(String needed, String available) {
    return 'Not enough memory for these files: about $needed are needed and $available are available. Close other apps or choose fewer or smaller files.';
  }

  @override
  String get mergeErrorResources =>
      'The free space and memory of the phone could not be checked, so the merge did not start.';

  @override
  String get mergeErrorUnknown => 'The merge failed. Nothing was saved.';

  @override
  String get mergeCancelled => 'Merge cancelled. Nothing was saved.';

  @override
  String get mergeUnprotectedTitle => 'The merged PDF will not be protected';

  @override
  String get mergeUnprotectedBody =>
      'At least one of these files is protected by a password. The merged PDF is saved without a password. The original files keep their protection.';

  @override
  String get mergeUnprotectedContinue => 'Merge without protection';

  @override
  String get mergeFilesAction => 'Merge';

  @override
  String get mergeChecking => 'Checking the merged PDF';

  @override
  String get mergeBackBlocked => 'Cancel the merge first.';

  @override
  String get splitTitle => 'Split PDF';

  @override
  String get splitPickerTitle => 'Choose a PDF to split';

  @override
  String splitSourcePages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get splitSourceProtected =>
      'Protected: the pages are counted when the file is opened.';

  @override
  String get splitLoading => 'Counting the pages…';

  @override
  String get splitLoadFailed =>
      'This file could not be read. It may be damaged.';

  @override
  String get splitModeRanges => 'Ranges';

  @override
  String get splitModeEvery => 'Every page';

  @override
  String get splitRangesLabel => 'Pages for each file';

  @override
  String get splitRangesHint => 'For example 1-3, 5, 8-12';

  @override
  String get splitRangesHelp => 'Each range becomes its own PDF.';

  @override
  String get splitEveryHelp => 'Each page becomes its own PDF.';

  @override
  String splitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files will be made',
      one: '1 file will be made',
    );
    return '$_temp0';
  }

  @override
  String get splitCountUnknown =>
      'The number of files is known when the file is opened.';

  @override
  String get splitNameLabel => 'Name for the new files';

  @override
  String get splitAction => 'Split';

  @override
  String get splitNeedRanges => 'Type the pages for each file.';

  @override
  String get splitProblemEmptyItem =>
      'A range is empty. Remove the extra comma.';

  @override
  String splitProblemInvalid(String text) {
    return '\"$text\" is not a page or a range of pages.';
  }

  @override
  String splitProblemZero(String text) {
    return '\"$text\": the first page is 1.';
  }

  @override
  String splitProblemReversed(String text) {
    return '\"$text\" goes backwards. Write it from the lower page to the higher.';
  }

  @override
  String splitProblemOutOfRange(String text, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '\"$text\": the file has only $_temp0.';
  }

  @override
  String splitProblemDuplicate(String first) {
    return '$first is written twice.';
  }

  @override
  String splitProblemOverlap(String first, String second) {
    return '$first and $second share pages. Ranges cannot overlap.';
  }

  @override
  String splitTooManyRanges(int count, int max) {
    return 'That would make $count files; at most $max can be made at a time.';
  }

  @override
  String splitTooManyPages(int count, int max) {
    return 'This file has $count pages. Every page makes at most $max files; use ranges instead.';
  }

  @override
  String splitErrorSpace(String needed, String available) {
    return 'Not enough free space: about $needed are needed and $available are free. Free some space and try again.';
  }

  @override
  String splitErrorMemory(String needed, String available) {
    return 'Not enough memory for this file: about $needed are needed and $available are available. Close other apps and try again.';
  }

  @override
  String get splitErrorResources =>
      'The free space and memory of the phone could not be checked, so the split did not start.';

  @override
  String get splitOpening => 'Opening the file';

  @override
  String splitMaking(int done, int total) {
    return 'Making file $done of $total';
  }

  @override
  String get splitSaving => 'Saving the new files';

  @override
  String get splitDoneTitle => 'PDF split';

  @override
  String splitDoneDetail(String files, String size) {
    return '$files, $size';
  }

  @override
  String get splitDoneNote =>
      'The original was not changed. The new files are in Files.';

  @override
  String splitDeleteAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete all $count new files',
      one: 'Delete the new file',
    );
    return '$_temp0';
  }

  @override
  String splitDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new files were moved to the trash.',
      one: 'The new file was moved to the trash.',
    );
    return '$_temp0';
  }

  @override
  String get splitUndo => 'Undo';

  @override
  String get splitErrorTitle => 'Could not split';

  @override
  String splitErrorUnreadable(String name) {
    return '$name could not be read. It may be damaged.';
  }

  @override
  String get splitErrorUnreadableGeneric =>
      'The file could not be read. It may be damaged.';

  @override
  String get splitErrorMissing => 'The file is no longer in your library.';

  @override
  String get splitErrorPassword => 'A protected file needs its password.';

  @override
  String get splitErrorChanged =>
      'The file changed while it was being split. Try again.';

  @override
  String get splitErrorInvalid =>
      'A new file did not pass its check, so nothing was saved.';

  @override
  String get splitErrorNoSpace =>
      'The phone ran out of space. Nothing was saved.';

  @override
  String splitErrorPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return 'The file has only $_temp0. Check the ranges.';
  }

  @override
  String splitErrorTooMany(int needed, int available) {
    return 'That would make $needed files; the most that can be made at a time is $available.';
  }

  @override
  String get splitErrorUnknown => 'The split failed. Nothing was saved.';

  @override
  String get splitCancelled => 'Split cancelled. Nothing was saved.';

  @override
  String get splitBackBlocked => 'Cancel the split first.';

  @override
  String get splitUnprotectedTitle => 'The new files will not be protected';

  @override
  String get splitUnprotectedBody =>
      'This file is protected by a password. The new files are saved without a password. The original keeps its protection.';

  @override
  String get splitUnprotectedContinue => 'Split without protection';

  @override
  String get splitLargeTitle => 'The new files will be much larger';

  @override
  String splitLargeBody(String size, String source) {
    return 'The pages share large parts of the file, and every new file carries its own copy. The new files would take about $size in all, against $source for the original. Continue?';
  }

  @override
  String get splitLargeContinue => 'Continue';

  @override
  String get splitFilesAction => 'Split';

  @override
  String get splitChange => 'Change file';

  @override
  String get splitChoose => 'Choose a PDF';

  @override
  String get splitEmptyBody =>
      'Choose a PDF, then say which pages become separate files.';

  @override
  String splitFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get rotateTitle => 'Rotate pages';

  @override
  String get rotatePickerTitle => 'Choose a PDF to rotate';

  @override
  String get rotateEmptyBody =>
      'Choose a PDF, then turn the pages that are the wrong way round.';

  @override
  String get rotateChoose => 'Choose a PDF';

  @override
  String get rotateChange => 'Change file';

  @override
  String get rotateOpening => 'Opening the file…';

  @override
  String get rotateOpenFailed =>
      'This file could not be opened. It may be damaged.';

  @override
  String get rotatePasswordNeeded =>
      'A protected file needs its password before its pages can be shown.';

  @override
  String get rotateEnterPassword => 'Enter the password';

  @override
  String rotateSourceDetail(String pages, String size) {
    return '$pages, $size';
  }

  @override
  String rotatePageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get rotateHint =>
      'Tap pages to select them, then turn them. Nothing changes until you press Rotate.';

  @override
  String rotateSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages selected',
      one: '1 page selected',
      zero: 'No page selected',
    );
    return '$_temp0';
  }

  @override
  String get rotateSelectAll => 'Select all';

  @override
  String get rotateClearSelection => 'Clear selection';

  @override
  String get rotateLeft => 'Turn left';

  @override
  String get rotateRight => 'Turn right';

  @override
  String get rotateUndo => 'Undo';

  @override
  String get rotateRedo => 'Redo';

  @override
  String get rotateReset => 'Reset';

  @override
  String rotatePageTile(int number) {
    return 'Page $number';
  }

  @override
  String rotatePageTurned(int number, int value) {
    return 'Page $number, turned $value degrees clockwise';
  }

  @override
  String rotateTurnPage(int number) {
    return 'Turn page $number right';
  }

  @override
  String rotateChangedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages will be turned',
      one: '1 page will be turned',
    );
    return '$_temp0';
  }

  @override
  String get rotateNoChange => 'Turn at least one page.';

  @override
  String get rotateChecking => 'Checking the file…';

  @override
  String get rotateNameLabel => 'Name for the new file';

  @override
  String get rotateAction => 'Rotate';

  @override
  String get rotateSignedNote =>
      'This file is digitally signed. The new file will not be the signed document.';

  @override
  String get rotateSignedTitle => 'This file is digitally signed';

  @override
  String get rotateSignedBody =>
      'Turning pages changes the document. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.';

  @override
  String get rotateSignedContinue => 'Make a new copy';

  @override
  String get rotateTurning => 'Turning the pages…';

  @override
  String get rotateWriting => 'Writing the new file';

  @override
  String get rotateCheckingResult => 'Checking the new file';

  @override
  String get rotateSaving => 'Saving the new file';

  @override
  String get rotateDoneTitle => 'Pages turned';

  @override
  String rotateDoneDetail(int current, int total) {
    return 'Pages turned: $current of $total';
  }

  @override
  String get rotateDoneNote =>
      'The original was not changed. The new file is in Files.';

  @override
  String get rotateDoneSigned =>
      'The original keeps its signature. That signature does not apply to the new file.';

  @override
  String get rotateDeleteNew => 'Delete the new file';

  @override
  String get rotateDeleted => 'The new file was moved to the trash.';

  @override
  String get rotateErrorTitle => 'Could not rotate';

  @override
  String rotateErrorSpace(String needed, String available) {
    return 'Not enough free space: about $needed are needed and $available are free. Free some space and try again.';
  }

  @override
  String rotateErrorMemory(String needed, String available) {
    return 'Not enough memory for this file: about $needed are needed and $available are available. Close other apps and try again.';
  }

  @override
  String get rotateErrorResources =>
      'The free space and memory of the phone could not be checked, so the rotation did not start.';

  @override
  String rotateErrorUnreadable(String name) {
    return '$name could not be read. It may be damaged.';
  }

  @override
  String get rotateErrorUnreadableGeneric =>
      'The file could not be read. It may be damaged.';

  @override
  String get rotateErrorMissing => 'The file is no longer in your library.';

  @override
  String get rotateErrorPassword => 'A protected file needs its password.';

  @override
  String get rotateErrorChanged =>
      'The file is not the one that was shown (it changed or has other pages). Open it again.';

  @override
  String get rotateErrorInvalid =>
      'The new file did not pass its check (its pages, bookmarks or protection were not as they should be), so nothing was saved.';

  @override
  String get rotateErrorNoSpace =>
      'The phone ran out of space. Nothing was saved.';

  @override
  String get rotateErrorUnknown => 'The rotation failed. Nothing was saved.';

  @override
  String get rotateCancelled => 'Rotation cancelled. Nothing was saved.';

  @override
  String get rotateBackBlocked => 'Cancel the rotation first.';

  @override
  String get rotateFilesAction => 'Rotate pages';

  @override
  String get toolsRowRotate => 'Rotate pages';

  @override
  String get reorderTitle => 'Reorder pages';

  @override
  String get reorderPickerTitle => 'Choose a PDF to reorder';

  @override
  String get reorderHint =>
      'Drag a page by its handle, or use the arrows, to move it. Nothing changes until you press Save order.';

  @override
  String get reorderAction => 'Save order';

  @override
  String reorderDragHandle(int number) {
    return 'Drag page $number';
  }

  @override
  String reorderMoveUp(int number) {
    return 'Move page $number up';
  }

  @override
  String reorderMoveDown(int number) {
    return 'Move page $number down';
  }

  @override
  String reorderPosition(int current, int total) {
    return 'Place $current of $total';
  }

  @override
  String reorderChangedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages changed place',
      one: '1 page changed place',
    );
    return '$_temp0';
  }

  @override
  String get reorderNoChange => 'Move at least one page.';

  @override
  String get reorderSignedBody =>
      'Changing the order of the pages changes the document. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.';

  @override
  String get reorderMoving => 'Reordering the pages…';

  @override
  String get reorderDoneTitle => 'Pages reordered';

  @override
  String reorderDoneDetail(int current, int total) {
    return 'Pages that changed place: $current of $total';
  }

  @override
  String get reorderErrorTitle => 'Could not reorder';

  @override
  String get reorderErrorResources =>
      'The free space and memory of the phone could not be checked, so the reordering did not start.';

  @override
  String get reorderErrorInvalid =>
      'The new file did not pass its check (its pages, their order, bookmarks or protection were not as they should be), so nothing was saved.';

  @override
  String get reorderErrorUnknown => 'The reordering failed. Nothing was saved.';

  @override
  String get reorderCancelled => 'Reordering cancelled. Nothing was saved.';

  @override
  String get reorderBackBlocked => 'Cancel the reordering first.';

  @override
  String get reorderFilesAction => 'Reorder pages';

  @override
  String get toolsRowReorder => 'Reorder pages';

  @override
  String get reorderProtected =>
      'This PDF is protected. The new file cannot keep the password protection, and the app does not remove it without telling you, so its pages cannot be reordered.';

  @override
  String get reorderLosesNote =>
      'The new file keeps the pages and their content. It does not keep the bookmarks, page labels or form fields of the original.';

  @override
  String get extractTitle => 'Extract or delete pages';

  @override
  String get extractPickerTitle => 'Choose a PDF';

  @override
  String get extractModeExtract => 'Extract';

  @override
  String get extractModeDelete => 'Delete';

  @override
  String get extractHintExtract =>
      'Tap the pages you want in the new file. Nothing changes until you press Make new file.';

  @override
  String get extractHintDelete =>
      'Tap the pages you want to leave out of the new file. Nothing changes until you press Make new file.';

  @override
  String extractSummary(int current, int total) {
    return 'The new file will have $current of $total pages';
  }

  @override
  String get extractNeedExtract => 'Choose at least one page to extract.';

  @override
  String get extractNeedDelete => 'Choose at least one page to delete.';

  @override
  String get extractAllExtract =>
      'Every page is chosen. Extracting all of them would only copy the file.';

  @override
  String get extractAllDelete =>
      'Every page is chosen. A file must keep at least one page.';

  @override
  String get extractAction => 'Make new file';

  @override
  String get extractLosesNote =>
      'The new file keeps the pages and their content, web links and notes. It does not keep the bookmarks, links to pages, page labels, form fields, title, author or accessibility tags of the original.';

  @override
  String get extractSignedBody =>
      'Making a new file from some pages changes the document. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.';

  @override
  String get extractProtected =>
      'This PDF is protected. The new file cannot keep the password protection, and the app does not remove it without telling you, so its pages cannot be extracted or deleted.';

  @override
  String get extractWorking => 'Making the new file…';

  @override
  String get extractDoneTitle => 'New file made';

  @override
  String extractDoneDetail(int current, int total) {
    return 'Pages in the new file: $current of $total';
  }

  @override
  String get extractErrorTitle => 'Could not make the new file';

  @override
  String get extractErrorResources =>
      'The free space and memory of the phone could not be checked, so nothing was made.';

  @override
  String get extractErrorInvalid =>
      'The new file did not pass its check (its pages, their order, size or text were not as they should be), so nothing was saved.';

  @override
  String get extractErrorUnknown =>
      'The new file could not be made. Nothing was saved.';

  @override
  String get extractCancelled => 'Cancelled. Nothing was saved.';

  @override
  String get extractBackBlocked => 'Cancel the new file first.';

  @override
  String get extractFilesAction => 'Extract or delete pages';

  @override
  String get compressPickerTitle => 'Choose a PDF to compress';

  @override
  String get compressHint =>
      'Choose how much the pictures in the file are made smaller. The new file is a copy; this file does not change.';

  @override
  String get compressLevelLight => 'Light';

  @override
  String get compressLevelBalanced => 'Balanced';

  @override
  String get compressLevelStrong => 'Strong';

  @override
  String compressLevelDetail(int value, int number) {
    return 'Pictures up to $value dpi, JPEG quality $number';
  }

  @override
  String get compressAction => 'Compress';

  @override
  String get compressNote =>
      'Only the pictures are made smaller. The text, drawings, bookmarks, links, page labels, forms and file details stay as they are. A scan gets much smaller; a file without large pictures may not, and then no new file is made.';

  @override
  String get compressSignedBody =>
      'Compressing writes the whole file again. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.';

  @override
  String get compressProtected =>
      'This PDF is protected. Compressing it has not been made safe for protected files, and the app does not remove the protection without telling you, so it cannot be compressed.';

  @override
  String get compressWorking => 'Making the pictures smaller…';

  @override
  String get compressDoneTitle => 'File compressed';

  @override
  String compressDoneSizes(String first, String second) {
    return 'Before: $first · After: $second';
  }

  @override
  String compressDoneSaved(int value) {
    return 'Saved $value%';
  }

  @override
  String get compressErrorTitle => 'Could not compress';

  @override
  String compressErrorTooLarge(String needed, String available) {
    return 'This file ($needed) is bigger than the largest this tool takes on this phone ($available).';
  }

  @override
  String get compressErrorNothing =>
      'This file could not be made noticeably smaller (it has no large pictures, or they are already small), so no new file was made.';

  @override
  String get compressErrorInvalid =>
      'The new file did not pass its check (its pages, text, size or bookmarks were not as they should be), so nothing was saved.';

  @override
  String get compressErrorResources =>
      'The free space and memory of the phone could not be checked, so the compression did not start.';

  @override
  String get compressErrorUnknown =>
      'The compression failed. Nothing was saved.';

  @override
  String get compressCancelled => 'Compression cancelled. Nothing was saved.';

  @override
  String get compressBackBlocked => 'Cancel the compression first.';

  @override
  String get ocrActionExtractText => 'Extract text';

  @override
  String get ocrSetupMessage =>
      'Reads the text on the pages of this document. Everything happens on this phone; nothing is sent anywhere.';

  @override
  String get ocrLanguagesLabel => 'Languages in the document';

  @override
  String get ocrArabicBeta =>
      'Arabic reading is a beta. Check numbers, names and dates before you rely on them.';

  @override
  String get ocrReadButton => 'Read text';

  @override
  String get ocrReadAgain => 'Read again';

  @override
  String ocrReadingPage(int current, int total) {
    return 'Reading page $current of $total';
  }

  @override
  String get ocrPreparing => 'Getting ready…';

  @override
  String get ocrStopping => 'Stopping…';

  @override
  String get ocrKeepOpenNote =>
      'Keep the app open while it reads. The screen stays on. Stopping saves nothing.';

  @override
  String ocrPageOfTotal(int position, int total) {
    return 'Page $position of $total';
  }

  @override
  String ocrPage(int number) {
    return 'Page $number';
  }

  @override
  String get ocrPreviousPage => 'Previous page';

  @override
  String get ocrNextPage => 'Next page';

  @override
  String get ocrNoTextOnPage => 'No text was found on this page.';

  @override
  String get ocrFindHint => 'Find in the text';

  @override
  String get ocrFindClear => 'Clear';

  @override
  String ocrFindCount(int position, int count) {
    return '$position of $count';
  }

  @override
  String get ocrFindNone => 'No match';

  @override
  String get ocrFindNext => 'Next match';

  @override
  String get ocrFindPrevious => 'Previous match';

  @override
  String get ocrCopyPage => 'Copy this page';

  @override
  String get ocrCopyAll => 'Copy all text';

  @override
  String get ocrCopied => 'Text copied';

  @override
  String get ocrShareText => 'Share as a text file';

  @override
  String get ocrOpenDocument => 'Open document';

  @override
  String get ocrErrorEngine => 'The text could not be read. Try again.';

  @override
  String get ocrErrorUnsupported =>
      'This kind of document cannot be read for text.';

  @override
  String get ocrErrorPassword =>
      'This PDF is protected by a password, so its text cannot be read.';

  @override
  String get ocrErrorUnreadable => 'The file could not be opened.';

  @override
  String get ocrErrorFiles => 'The text could not be opened.';

  @override
  String get filesOpenTrash => 'Trash';

  @override
  String get trashTitle => 'Trash';

  @override
  String trashNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'Deleted documents stay here for $_temp0, then they are deleted for good.';
  }

  @override
  String get trashEmptyTitle => 'The trash is empty';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'Documents you delete wait here for $_temp0 before they are deleted for good.';
  }

  @override
  String get trashRestore => 'Restore';

  @override
  String get trashDeleteForever => 'Delete for good';

  @override
  String get trashEmptyAction => 'Empty the trash';

  @override
  String get trashDeleteTitle => 'Delete for good?';

  @override
  String trashDeleteMessage(String name) {
    return '“$name” and its files will be deleted for good. This cannot be undone.';
  }

  @override
  String get trashEmptyConfirmTitle => 'Empty the trash?';

  @override
  String trashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents',
      one: '1 document',
    );
    return '$_temp0 will be deleted for good. This cannot be undone.';
  }

  @override
  String trashRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents restored',
      one: 'Document restored',
    );
    return '$_temp0';
  }

  @override
  String trashDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents deleted for good',
      one: 'Deleted for good',
      zero: 'Nothing was deleted',
    );
    return '$_temp0';
  }

  @override
  String get trashPartial =>
      'Some documents could not be deleted. They are still in the trash.';

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Deleted today',
    );
    return '$_temp0';
  }

  @override
  String get ocrPickerTitle => 'Choose a document to read';

  @override
  String get ocrPickerEmpty =>
      'There are no documents to read yet. Import a PDF or a picture, or scan a page.';

  @override
  String get toolsGroupAssistant => 'Assistant';

  @override
  String get toolsRowAssistant => 'Document Assistant';

  @override
  String get assistantTitle => 'Document Assistant';

  @override
  String get assistantStartTitle => 'Ask about a document';

  @override
  String get assistantStartMessage =>
      'Choose a PDF or a scan from your library. The assistant reads it, summarizes it, and answers your questions using only what the document says.';

  @override
  String get assistantChooseDocument => 'Choose a document';

  @override
  String get assistantOnlineNote =>
      'The assistant needs an internet connection. Everything else in the app works without one.';

  @override
  String get assistantPickerTitle => 'Which document?';

  @override
  String get assistantPickerEmpty =>
      'There is no document to ask about yet. Import or scan a PDF first.';

  @override
  String get assistantConsentTitle => 'Send this document?';

  @override
  String assistantConsentMessage(String title, String name, String value) {
    return 'The text of “$title” will be sent over the internet to $name, through the server $value, to write the summary and answer your questions. Nothing is kept there. The rest of the app stays on your phone.';
  }

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantWritingSummary => 'Writing the summary…';

  @override
  String get assistantSummaryTitle => 'Summary';

  @override
  String assistantTruncated(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: 'its first $pages pages were',
      one: 'its first page was',
    );
    return 'The document is long, so only $_temp0 used.';
  }

  @override
  String get assistantComposerHint => 'Ask about the document';

  @override
  String get assistantThinking => 'Thinking…';

  @override
  String get assistantMenuNewChat => 'New conversation';

  @override
  String get assistantMenuChangeDocument => 'Change document';

  @override
  String get assistantMenuServer => 'Server address';

  @override
  String get assistantServerLabel => 'Address of the assistant server';

  @override
  String get assistantServerInvalid =>
      'Enter the secure address of the server, starting with https://.';

  @override
  String get assistantServerOk => 'Connected to the assistant server.';

  @override
  String get assistantServerDown =>
      'The assistant server cannot be reached. Check the internet and the server address.';

  @override
  String assistantServerNoKey(String name) {
    return 'The assistant server has no $name key yet.';
  }

  @override
  String get assistantErrorPassword =>
      'This PDF is protected by a password, so it cannot be read here.';

  @override
  String get assistantErrorUnreadable => 'This document could not be opened.';

  @override
  String get assistantErrorNoText => 'No text was found in this document.';

  @override
  String get assistantErrorReading => 'Reading the document failed. Try again.';

  @override
  String get assistantErrorBadAddress =>
      'The server address is missing or not valid. Set it from the menu.';

  @override
  String get assistantErrorNoConnection =>
      'No connection to the assistant. Check the internet and the server address, then try again.';

  @override
  String get assistantErrorTimeout =>
      'The assistant took too long to answer. Try again.';

  @override
  String assistantErrorNotConfigured(String name) {
    return 'The assistant server has no $name key yet.';
  }

  @override
  String get assistantErrorBusy =>
      'The service is busy right now. Wait a moment and try again.';

  @override
  String get assistantErrorTooLarge =>
      'This document is too large for the assistant.';

  @override
  String get assistantErrorBlocked =>
      'The service declined to answer about this content.';

  @override
  String get assistantErrorEmpty =>
      'The assistant returned no answer. Try again.';

  @override
  String get assistantErrorServer =>
      'Something went wrong at the server. Try again.';

  @override
  String get assistantReadyTitle => 'Your document is ready';

  @override
  String get assistantReadyHint =>
      'Tap the robot or the button to read the summary and ask your questions.';

  @override
  String get assistantOpenChat => 'Open chat';

  @override
  String get assistantRobotLabel => 'Assistant robot';

  @override
  String get assistantRobotHintChat => 'Opens the chat';

  @override
  String get assistantRobotHintChoose => 'Chooses a document';

  @override
  String get assistantStatusReady => 'Ready for your questions';

  @override
  String get assistantStatusAnswering => 'Answering…';

  @override
  String get homeAssistantSubtitle =>
      'Summarize a document and ask it questions';

  @override
  String get assistantErrorUnauthorized =>
      'The access code is missing or wrong. Enter it in Server address, from the menu.';

  @override
  String get assistantServerCodeLabel => 'Access code';

  @override
  String assistantServerUsed(String value) {
    return 'Server: $value';
  }

  @override
  String get assistantServerWaking =>
      'The server is waking up. This can take up to a minute…';

  @override
  String get assistantUploadHint => 'A PDF or scanned pages from your library';

  @override
  String get assistantStepRead => 'Read';

  @override
  String get assistantStepAnalyze => 'Analyze';

  @override
  String get assistantStepReady => 'Ready';

  @override
  String get assistantProblemNetwork => 'Connection lost';

  @override
  String get assistantProblemService => 'Server problem';

  @override
  String get assistantProblemAccess => 'Access needed';

  @override
  String get assistantProblemDocument => 'This document can\'t be used';

  @override
  String get assistantActionCopy => 'Copy';

  @override
  String get assistantActionCopied => 'Copied';

  @override
  String get assistantTypingLabel => 'The assistant is writing';

  @override
  String get assistantEmptyTitle => 'Ask anything about this document';

  @override
  String get assistantEmptyHint =>
      'Tap an idea, or write your own question below.';

  @override
  String get assistantExample1 => 'What are the key points?';

  @override
  String get assistantExample2 => 'Are there any dates or deadlines?';

  @override
  String get assistantExample3 => 'Who is mentioned in it?';

  @override
  String get ocrViewLabel => 'Text view';

  @override
  String get ocrViewOrganised => 'Organised';

  @override
  String get ocrViewOriginal => 'Original';

  @override
  String get ocrEditPage => 'Edit text';

  @override
  String ocrEditTitle(int number) {
    return 'Edit page $number';
  }

  @override
  String get ocrEditHint => 'The text of the page';

  @override
  String get ocrEditNote =>
      'The text as the engine read it is kept: switch to Original to see it.';

  @override
  String get ocrEditSaved => 'Changes saved';

  @override
  String get ocrEditRestored => 'Organised text restored';

  @override
  String get ocrEditReset => 'Restore organised text';

  @override
  String get ocrReadAgainEditedTitle => 'Replace your corrections?';

  @override
  String get ocrReadAgainEditedMessage =>
      'The pages you corrected will be read again, and your corrections will be lost.';

  @override
  String get ocrEdited => 'Edited by you';

  @override
  String get ocrShareOriginal => 'Share the original text';

  @override
  String get ocrNoLayoutNote =>
      'This page was read before the organised view existed, so it is shown as plain paragraphs. Read the document again to organise it.';

  @override
  String get ocrHeaderLabel => 'Page header';

  @override
  String get ocrFooterLabel => 'Page footer';

  @override
  String get ocrPageNumberLabel => 'Page number';

  @override
  String get ocrTableLabel => 'Table';
}

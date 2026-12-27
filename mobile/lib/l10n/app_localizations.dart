// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('tr'),
  ];

  /// Title of the settings screen and tooltip of the settings button.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings row and screen title for changing the interface language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSetting;

  /// Privacy line under the greeting on Home.
  ///
  /// In en, this message translates to:
  /// **'Your documents stay on this phone'**
  String get homePrivacyLine;

  /// Settings row and screen title for choosing light, dark or the system appearance.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeSetting;

  /// Appearance option: follow the phone's light or dark setting.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystem;

  /// Appearance option: always light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Appearance option: always dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Greeting at the top of Home, from 05:00 to 11:59.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// Greeting at the top of Home, from 12:00 to 17:59.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// Greeting at the top of Home, from 18:00 to 04:59.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// Title of the scan card on Home.
  ///
  /// In en, this message translates to:
  /// **'Scan document'**
  String get homeScanTitle;

  /// Line under the title of the scan card on Home.
  ///
  /// In en, this message translates to:
  /// **'Edges are detected automatically'**
  String get homeScanSubtitle;

  /// Heading of the PDF tools shortcuts on Home.
  ///
  /// In en, this message translates to:
  /// **'PDF tools'**
  String get homePdfToolsTitle;

  /// Link next to the PDF tools heading on Home.
  ///
  /// In en, this message translates to:
  /// **'All tools'**
  String get homeAllTools;

  /// Heading of the recent documents strip on Home.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get homeRecentTitle;

  /// Link next to the Recent heading on Home.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// Shortcut label for the tool that merges PDF files.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get toolMerge;

  /// Shortcut label for the tool that splits a PDF file.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get toolSplit;

  /// Shortcut label for the tool that makes a PDF file smaller.
  ///
  /// In en, this message translates to:
  /// **'Compress'**
  String get toolCompress;

  /// Shortcut label for the tool that turns images into a PDF file.
  ///
  /// In en, this message translates to:
  /// **'Images to PDF'**
  String get toolImagesToPdf;

  /// Message shown when a button leads to something that is not built yet.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t available yet'**
  String get notAvailableYet;

  /// Short date label: the document was changed today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// Short date label: the document was changed yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// Number of pages of a document.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pagesCount(int count);

  /// Label of the first tab of the bottom navigation: the Home screen with the scan card.
  ///
  /// In en, this message translates to:
  /// **'Desk'**
  String get navDesk;

  /// Label of the Files tab, and the title of the Files screen.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get navFiles;

  /// Label of the Tools tab, and the title of the Tools screen.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get navTools;

  /// Hint inside the search field of the Files screen.
  ///
  /// In en, this message translates to:
  /// **'Search names and document text'**
  String get filesSearchHint;

  /// What a screen reader says for the button that clears the search field.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get filesSearchClear;

  /// Button on the Files screen: show documents as a grid.
  ///
  /// In en, this message translates to:
  /// **'Show as grid'**
  String get filesViewAsGrid;

  /// Button on the Files screen: show documents as a list.
  ///
  /// In en, this message translates to:
  /// **'Show as list'**
  String get filesViewAsList;

  /// Title of the Files screen when there are no documents.
  ///
  /// In en, this message translates to:
  /// **'No documents yet'**
  String get filesEmptyTitle;

  /// Sentence under the title of the empty Files screen.
  ///
  /// In en, this message translates to:
  /// **'Documents you scan or import will appear here'**
  String get filesEmptyMessage;

  /// Title shown when a search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get filesNoResultsTitle;

  /// Sentence under the title when a search finds nothing because the library is empty.
  ///
  /// In en, this message translates to:
  /// **'There are no documents to search yet'**
  String get filesNoResultsMessage;

  /// Sentence under the title of the Tools screen: the tools are not built yet.
  ///
  /// In en, this message translates to:
  /// **'These tools arrive in a later update.'**
  String get toolsSoonNote;

  /// Heading of the group of tools that organize pages.
  ///
  /// In en, this message translates to:
  /// **'Organize'**
  String get toolsGroupOrganize;

  /// Heading of the group of tools that convert files.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get toolsGroupConvert;

  /// Heading of the group of tools that make files smaller.
  ///
  /// In en, this message translates to:
  /// **'Optimize'**
  String get toolsGroupOptimize;

  /// Heading of the group of tools that recognize text.
  ///
  /// In en, this message translates to:
  /// **'Recognize text'**
  String get toolsGroupRecognize;

  /// Row of the Tools screen: merge PDF files.
  ///
  /// In en, this message translates to:
  /// **'Merge PDFs'**
  String get toolsRowMerge;

  /// Row of the Tools screen: split a PDF file.
  ///
  /// In en, this message translates to:
  /// **'Split PDF'**
  String get toolsRowSplit;

  /// Row of the Tools screen: extract or delete pages.
  ///
  /// In en, this message translates to:
  /// **'Extract or delete pages'**
  String get toolsRowExtract;

  /// Row of the Tools screen: turn images into a PDF.
  ///
  /// In en, this message translates to:
  /// **'Images to PDF'**
  String get toolsRowImagesToPdf;

  /// Row of the Tools screen: turn a PDF into images.
  ///
  /// In en, this message translates to:
  /// **'PDF to images'**
  String get toolsRowPdfToImages;

  /// Row of the Tools screen: make a PDF smaller.
  ///
  /// In en, this message translates to:
  /// **'Compress PDF'**
  String get toolsRowCompress;

  /// Row of the Tools screen: recognize the text of a document.
  ///
  /// In en, this message translates to:
  /// **'Extract text'**
  String get toolsRowExtractText;

  /// Row of the Tools screen: make a PDF whose text can be searched.
  ///
  /// In en, this message translates to:
  /// **'Searchable PDF'**
  String get toolsRowSearchable;

  /// Button that opens the picker to bring documents into the library.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get filesImport;

  /// Title of the sheet that chooses the order of the documents.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get filesSortTitle;

  /// Sort option: the most recently changed first.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get filesSortNewest;

  /// Sort option: the least recently changed first.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get filesSortOldest;

  /// Sort option: by name from A to Z.
  ///
  /// In en, this message translates to:
  /// **'Name, A to Z'**
  String get filesSortNameAsc;

  /// Sort option: by name from Z to A.
  ///
  /// In en, this message translates to:
  /// **'Name, Z to A'**
  String get filesSortNameDesc;

  /// Sort option: the biggest file first.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get filesSortLargest;

  /// Sort option: the smallest file first.
  ///
  /// In en, this message translates to:
  /// **'Smallest first'**
  String get filesSortSmallest;

  /// Filter chip that shows every document.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filesFilterAll;

  /// Filter chip for PDF documents.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get filesCategoryPdf;

  /// Filter chip for pictures.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get filesCategoryImages;

  /// Filter chip for word-processor documents.
  ///
  /// In en, this message translates to:
  /// **'Word'**
  String get filesCategoryWord;

  /// Filter chip for spreadsheets.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheets'**
  String get filesCategorySpreadsheets;

  /// Filter chip for presentations.
  ///
  /// In en, this message translates to:
  /// **'Presentations'**
  String get filesCategoryPresentations;

  /// Filter chip for plain text files.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get filesCategoryText;

  /// What a screen reader says for the button that opens the actions of one document.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get filesMoreOptions;

  /// Action: send the document to another app.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get filesActionShare;

  /// Action: change the name of the document.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get filesActionRename;

  /// Action: move the document to the trash.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get filesActionDelete;

  /// Button that selects every document in the list.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get filesSelectAll;

  /// Button that leaves selection mode.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get filesCancelSelection;

  /// Cancel button of a sheet.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// Save button of a sheet.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// Title of the sheet that renames a document.
  ///
  /// In en, this message translates to:
  /// **'Rename document'**
  String get filesRenameTitle;

  /// Label of the name field of the rename sheet.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get filesRenameLabel;

  /// Error under the name field when it is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get filesRenameBlank;

  /// Error under the name field when the name is too long.
  ///
  /// In en, this message translates to:
  /// **'Use at most {max} characters'**
  String filesRenameTooLong(int max);

  /// Button of the message after a delete: brings the document back.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get filesUndo;

  /// Message when an action on a document did not work.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Please try again.'**
  String get filesActionFailed;

  /// Message when a document is pressed: opening is not built yet.
  ///
  /// In en, this message translates to:
  /// **'Opening documents isn\'t available yet'**
  String get filesPreviewNotAvailable;

  /// What a screen reader says while the documents load.
  ///
  /// In en, this message translates to:
  /// **'Loading documents'**
  String get filesLoadingLabel;

  /// Title of the Files screen when the library could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your documents'**
  String get filesErrorTitle;

  /// Sentence under the title when the library could not be read.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading the library. Your documents are still on this phone.'**
  String get filesErrorMessage;

  /// Button that tries to load the library again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get filesRetry;

  /// Sentence under "Nothing found" when documents exist but none matches.
  ///
  /// In en, this message translates to:
  /// **'No document matches. Try another word or category.'**
  String get filesNoMatchMessage;

  /// Button that clears the search and the category filter.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get filesClearFilters;

  /// Sentence under the title of the empty Files screen, with the import button.
  ///
  /// In en, this message translates to:
  /// **'Import PDF, image, Office and text files from this phone. They stay on it.'**
  String get filesEmptyImportMessage;

  /// Progress line while files are imported.
  ///
  /// In en, this message translates to:
  /// **'Importing {current} of {total}'**
  String filesImporting(int current, int total);

  /// Message after an import: how many documents were added.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 document imported} other{{count} documents imported}}'**
  String filesImportedCount(int count);

  /// Message after an import: files that were already in the library.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file was already in the library} other{{count} files were already in the library}}'**
  String filesImportDuplicates(int count);

  /// Message after an import: files that could not be imported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file couldn\'t be imported} other{{count} files couldn\'t be imported}}'**
  String filesImportFailures(int count);

  /// Message when the one file offered is of a type the app doesn't take.
  ///
  /// In en, this message translates to:
  /// **'This file type isn\'t supported'**
  String get filesImportUnsupported;

  /// Message when the one file offered is not what its name says.
  ///
  /// In en, this message translates to:
  /// **'The file is damaged or isn\'t what its name says'**
  String get filesImportDamaged;

  /// Message when the one file offered could not be read.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be read'**
  String get filesImportUnreadable;

  /// Message when the one file offered could not be stored.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be saved on this phone'**
  String get filesImportNotSaved;

  /// Message after documents are deleted, next to Undo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Document deleted} other{{count} documents deleted}}'**
  String filesDeleted(int count);

  /// How many documents are listed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 document} other{{count} documents}}'**
  String filesCount(int count);

  /// How many documents are selected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String filesSelectedCount(int count);

  /// A file size in bytes.
  ///
  /// In en, this message translates to:
  /// **'{value} B'**
  String fileSizeBytes(String value);

  /// A file size in kilobytes.
  ///
  /// In en, this message translates to:
  /// **'{value} KB'**
  String fileSizeKilobytes(String value);

  /// A file size in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{value} MB'**
  String fileSizeMegabytes(String value);

  /// A file size in gigabytes.
  ///
  /// In en, this message translates to:
  /// **'{value} GB'**
  String fileSizeGigabytes(String value);

  /// Label of the button that closes the scanner and goes back.
  ///
  /// In en, this message translates to:
  /// **'Close the scanner'**
  String get scannerClose;

  /// Label of the light button when the light is off.
  ///
  /// In en, this message translates to:
  /// **'Flash: off'**
  String get scannerFlashOff;

  /// Label of the light button when the flash fires only in the dark.
  ///
  /// In en, this message translates to:
  /// **'Flash: automatic'**
  String get scannerFlashAuto;

  /// Label of the light button when the light stays on.
  ///
  /// In en, this message translates to:
  /// **'Light: on'**
  String get scannerFlashTorch;

  /// Label of the round shutter button of the scanner.
  ///
  /// In en, this message translates to:
  /// **'Take a picture of the page'**
  String get scannerShutter;

  /// Hint over the camera while no page is in view.
  ///
  /// In en, this message translates to:
  /// **'Point at a page'**
  String get scannerHintSearching;

  /// Hint over the camera when a page is found.
  ///
  /// In en, this message translates to:
  /// **'Page found'**
  String get scannerHintFound;

  /// Label of the button that turns automatic capture off; the picture is taken by itself when the page is held still.
  ///
  /// In en, this message translates to:
  /// **'Auto-capture: on'**
  String get scannerAutoCaptureOn;

  /// Label of the button that turns automatic capture on; pictures are taken only with the shutter.
  ///
  /// In en, this message translates to:
  /// **'Auto-capture: off'**
  String get scannerAutoCaptureOff;

  /// Hint while the countdown to the automatic picture is running.
  ///
  /// In en, this message translates to:
  /// **'Hold still'**
  String get scannerHintHold;

  /// Label of the button that finishes the scan: the pages taken are kept and the scanner closes.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get scannerDone;

  /// Message shown after the scanner closes with pages taken: they are already saved as a scanned document in Files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page saved} other{{count} pages saved}}'**
  String scannerSaved(int count);

  /// Message when a picture was taken but could not be stored on the phone.
  ///
  /// In en, this message translates to:
  /// **'The page could not be saved. Check the free space on your phone, then try again.'**
  String get scannerSaveFailed;

  /// The name a new scanned document is given: the word for a scan, then the date and the time it was made.
  ///
  /// In en, this message translates to:
  /// **'Scan {date}, {time}'**
  String scannerDocumentTitle(DateTime date, DateTime time);

  /// Action on the message shown after a scan: opens the pages of the scan that was just saved.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get scannerView;

  /// Title of the full-screen view of one page of a scan: which page it is and how many there are.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String scanViewPageOf(int current, int total);

  /// Screen-reader label of one page in the grid of a scan's pages.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String scanViewPageNumber(int number);

  /// Shown in place of a page whose saved picture cannot be found.
  ///
  /// In en, this message translates to:
  /// **'The picture of this page is missing.'**
  String get scanViewPictureMissing;

  /// Shown when a scanned document has no pages to show.
  ///
  /// In en, this message translates to:
  /// **'This scan has no pages.'**
  String get scanViewEmpty;

  /// Shown when the pages of a scan cannot be read from the phone's storage.
  ///
  /// In en, this message translates to:
  /// **'The pages could not be opened.'**
  String get scanViewOpenFailed;

  /// Title of the document editor.
  ///
  /// In en, this message translates to:
  /// **'Edit scan'**
  String get editorTitle;

  /// Label of the button that leaves the document editor; the edits are already saved.
  ///
  /// In en, this message translates to:
  /// **'Close the editor'**
  String get editorClose;

  /// Tool of the editor: set the four corners of the page in the photo.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get editorCrop;

  /// Tool of the editor: turn the page a quarter turn.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get editorRotate;

  /// Button that keeps the crop that was set.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get editorApply;

  /// Crop button: put the frame on the page the app finds in the photo.
  ///
  /// In en, this message translates to:
  /// **'Auto-detect'**
  String get editorAutoDetect;

  /// Crop button: put the frame on the whole photo.
  ///
  /// In en, this message translates to:
  /// **'Full page'**
  String get editorFullPage;

  /// Crop button: back to the automatic crop, not turned.
  ///
  /// In en, this message translates to:
  /// **'Reset crop'**
  String get editorResetCrop;

  /// Shown while the app looks for the page in the photo.
  ///
  /// In en, this message translates to:
  /// **'Looking for the page'**
  String get editorDetecting;

  /// Message when Auto-detect finds no page.
  ///
  /// In en, this message translates to:
  /// **'No page was found. The whole photo is selected.'**
  String get editorNoPageFound;

  /// Message when an edit could not be stored.
  ///
  /// In en, this message translates to:
  /// **'The change could not be saved. Try again.'**
  String get editorSaveFailed;

  /// Message when the picture of a page could not be made.
  ///
  /// In en, this message translates to:
  /// **'This page could not be shown.'**
  String get editorPictureFailed;

  /// Screen-reader label of the small result shown while cropping.
  ///
  /// In en, this message translates to:
  /// **'Preview of the straightened page'**
  String get editorPreviewLabel;

  /// Hint over the photo while cropping.
  ///
  /// In en, this message translates to:
  /// **'Drag the corners to fit the page'**
  String get editorCropHint;

  /// Tool of the editor: choose how the page looks (original, auto, grayscale, black and white, magic color).
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get editorFilter;

  /// Tool of the editor: brightness, contrast and sharpness sliders.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get editorAdjust;

  /// Filter: the page as photographed.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get editorFilterOriginal;

  /// Filter: colors kept, brightness stretched so the page looks crisp.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get editorFilterAuto;

  /// Filter: shades of gray.
  ///
  /// In en, this message translates to:
  /// **'Grayscale'**
  String get editorFilterGrayscale;

  /// Filter: ink and paper only.
  ///
  /// In en, this message translates to:
  /// **'Black and white'**
  String get editorFilterBlackWhite;

  /// Optional filter: even white paper, shadows removed, colors kept. Never chosen automatically.
  ///
  /// In en, this message translates to:
  /// **'Magic Color'**
  String get editorFilterMagic;

  /// Switch: take the shadows out of the page before the filter.
  ///
  /// In en, this message translates to:
  /// **'Remove shadows'**
  String get editorRemoveShadows;

  /// Slider label.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get editorBrightness;

  /// Slider label.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get editorContrast;

  /// Slider label: how crisp the edges of the text are.
  ///
  /// In en, this message translates to:
  /// **'Sharpness'**
  String get editorSharpness;

  /// Button: put the filter and the sliders back to the page as it was captured. The crop and the turn stay.
  ///
  /// In en, this message translates to:
  /// **'Reset adjustments'**
  String get editorResetAdjustments;

  /// Title of the screen that shows all the pages of a scan as a grid, and tooltip of the button that opens it.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pagesTitle;

  /// Tile of the pages grid: opens the camera to add pages to this scan.
  ///
  /// In en, this message translates to:
  /// **'Add page'**
  String get pagesAdd;

  /// Button: look through the whole scan, page by page, in the order it will have.
  ///
  /// In en, this message translates to:
  /// **'Preview in order'**
  String get pagesPreview;

  /// Title of the preview of the whole scan in its final order.
  ///
  /// In en, this message translates to:
  /// **'Final order'**
  String get pagesPreviewTitle;

  /// Opens the read-only view of the photos as they were taken, without any edit.
  ///
  /// In en, this message translates to:
  /// **'Original photos'**
  String get pagesOriginals;

  /// Screen-reader label of the button on a page of the grid that opens its actions.
  ///
  /// In en, this message translates to:
  /// **'Options for page {number}'**
  String pagesTileOptions(int number);

  /// Page action: one place earlier in the scan.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get pagesMoveEarlier;

  /// Page action: one place later in the scan.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get pagesMoveLater;

  /// Page action: make it the first page.
  ///
  /// In en, this message translates to:
  /// **'Move to the start'**
  String get pagesMoveFirst;

  /// Page action: make it the last page.
  ///
  /// In en, this message translates to:
  /// **'Move to the end'**
  String get pagesMoveLast;

  /// Page action: take a new picture in place of this page.
  ///
  /// In en, this message translates to:
  /// **'Retake this page'**
  String get pagesReplace;

  /// Page action: delete the page (it can be brought back with Undo).
  ///
  /// In en, this message translates to:
  /// **'Delete page'**
  String get pagesDeletePage;

  /// Message after a page was deleted; it has an Undo button.
  ///
  /// In en, this message translates to:
  /// **'Page deleted'**
  String get pagesDeleted;

  /// Message after the last page was deleted, which deletes the whole scan; it has an Undo button.
  ///
  /// In en, this message translates to:
  /// **'Scan deleted'**
  String get pagesScanDeleted;

  /// Message after a page was replaced by a new picture; it has an Undo button.
  ///
  /// In en, this message translates to:
  /// **'Page replaced'**
  String get pagesReplaced;

  /// Announced after a page was moved to a new place in the scan.
  ///
  /// In en, this message translates to:
  /// **'Page moved to position {position}'**
  String pagesMoved(int position);

  /// Hint above the pages grid.
  ///
  /// In en, this message translates to:
  /// **'Hold a page and drag to reorder'**
  String get pagesDragHint;

  /// Shown on the camera when it takes one new picture in place of a page.
  ///
  /// In en, this message translates to:
  /// **'Retake page {number}'**
  String scannerRetake(int number);

  /// Title shown while the camera is opening.
  ///
  /// In en, this message translates to:
  /// **'Opening the camera'**
  String get scannerStarting;

  /// Reassurance shown while the camera opens, before the system asks for permission.
  ///
  /// In en, this message translates to:
  /// **'The camera is used only to scan your pages. Pictures never leave your phone.'**
  String get scannerStartingNote;

  /// Title when the person did not allow the camera.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off'**
  String get scannerDeniedTitle;

  /// Explains why the camera is needed after it was refused.
  ///
  /// In en, this message translates to:
  /// **'To scan a page, allow this app to use the camera. Nothing leaves your phone.'**
  String get scannerDeniedMessage;

  /// Button that asks again for the camera permission.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera'**
  String get scannerAllowCamera;

  /// Title when the phone no longer asks for the camera permission.
  ///
  /// In en, this message translates to:
  /// **'Camera access is blocked'**
  String get scannerBlockedTitle;

  /// Tells the person how to allow the camera in the phone settings.
  ///
  /// In en, this message translates to:
  /// **'Open your phone\'s Settings, choose Apps, then this app, then Permissions, and allow the camera. Then come back and try again.'**
  String get scannerBlockedMessage;

  /// Button that tries to open the camera again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get scannerTryAgain;

  /// Title when the device has no camera.
  ///
  /// In en, this message translates to:
  /// **'No camera available'**
  String get scannerNoCameraTitle;

  /// Explains that the device has no usable camera.
  ///
  /// In en, this message translates to:
  /// **'This device has no camera that the app can use.'**
  String get scannerNoCameraMessage;

  /// Title when the camera could not be started.
  ///
  /// In en, this message translates to:
  /// **'The camera could not start'**
  String get scannerFailedTitle;

  /// Suggests what to do when the camera could not start.
  ///
  /// In en, this message translates to:
  /// **'Close any other app that is using the camera, then try again.'**
  String get scannerFailedMessage;

  /// Message when a picture could not be taken.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be taken. Try again.'**
  String get scannerCaptureFailed;

  /// Count of pictures taken in this visit to the scanner, shown on the shutter bar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 picture taken} other{{count} pictures taken}}'**
  String scannerTakenCount(int count);

  /// Button in the editor that opens the completion screen of the document. Nothing is saved or sent by it.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get editorDone;

  /// Title of the completion screen that opens from Done in the editor.
  ///
  /// In en, this message translates to:
  /// **'Finish document'**
  String get exportTitle;

  /// Heading of the completion screen.
  ///
  /// In en, this message translates to:
  /// **'Happy with this document?'**
  String get exportQuestion;

  /// Reassurance under the heading of the completion screen.
  ///
  /// In en, this message translates to:
  /// **'Nothing is saved or sent until you choose an action below. Your scan and its edits are kept.'**
  String get exportNote;

  /// Heading of the strip of pages on the completion screen.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get exportPagesHeading;

  /// Button that lets the person choose which pages to export as images.
  ///
  /// In en, this message translates to:
  /// **'Choose pages'**
  String get exportChoosePages;

  /// Button that ends choosing pages.
  ///
  /// In en, this message translates to:
  /// **'Done choosing'**
  String get exportChoosePagesDone;

  /// How many pages are chosen for the image export.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page chosen} other{{count} pages chosen}}'**
  String exportSelectedCount(int count);

  /// Screen reader label of a chosen page tile.
  ///
  /// In en, this message translates to:
  /// **'Page {number}, chosen'**
  String exportPageChosen(int number);

  /// Screen reader label of a page tile that is not chosen.
  ///
  /// In en, this message translates to:
  /// **'Page {number}, not chosen'**
  String exportPageNotChosen(int number);

  /// Button that shows the pages one by one, in their final order, before exporting.
  ///
  /// In en, this message translates to:
  /// **'Preview the complete document'**
  String get exportPreview;

  /// Label of the name field.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get exportNameLabel;

  /// Help text under the name field.
  ///
  /// In en, this message translates to:
  /// **'Used for the PDF, the images and the document\'s name'**
  String get exportNameHint;

  /// Error: the name is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get exportNameEmpty;

  /// Error: the name is too long.
  ///
  /// In en, this message translates to:
  /// **'Use 100 characters or fewer'**
  String get exportNameTooLong;

  /// Error: the name has a character a file cannot have.
  ///
  /// In en, this message translates to:
  /// **'Remove these characters, and a dot at the end: \\ / : * ? \" < > |'**
  String get exportNameBadCharacters;

  /// Label of the quality choice.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get exportQualityLabel;

  /// The default quality.
  ///
  /// In en, this message translates to:
  /// **'High (200 dpi)'**
  String get exportQualityHigh;

  /// The smaller quality, chosen by the person.
  ///
  /// In en, this message translates to:
  /// **'Standard (150 dpi)'**
  String get exportQualityStandard;

  /// Note under the quality choice when High is chosen.
  ///
  /// In en, this message translates to:
  /// **'Best for printing and reading. Larger file.'**
  String get exportQualityHighNote;

  /// Note under the quality choice when Standard is chosen.
  ///
  /// In en, this message translates to:
  /// **'A smaller file and less memory. Fine for sharing.'**
  String get exportQualityStandardNote;

  /// Label of the page size choice.
  ///
  /// In en, this message translates to:
  /// **'Page size'**
  String get exportPaperLabel;

  /// Each page has the shape of the scan.
  ///
  /// In en, this message translates to:
  /// **'Fit to page'**
  String get exportPaperFit;

  /// Paper size name.
  ///
  /// In en, this message translates to:
  /// **'A4'**
  String get exportPaperA4;

  /// Paper size name.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get exportPaperLetter;

  /// Note under the page size choice for Fit to page.
  ///
  /// In en, this message translates to:
  /// **'Each page keeps the shape of your scan, with no margins.'**
  String get exportPaperFitNote;

  /// Note under the page size choice for A4.
  ///
  /// In en, this message translates to:
  /// **'A4 pages with a 10 mm margin.'**
  String get exportPaperA4Note;

  /// Note under the page size choice for Letter.
  ///
  /// In en, this message translates to:
  /// **'Letter pages with a 10 mm margin.'**
  String get exportPaperLetterNote;

  /// Button: makes the PDF and keeps it in Files.
  ///
  /// In en, this message translates to:
  /// **'Save as PDF'**
  String get exportSavePdf;

  /// Button: makes the PDF and opens the share sheet.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get exportSharePdf;

  /// Button: shares the pages as image files.
  ///
  /// In en, this message translates to:
  /// **'Export as images'**
  String get exportImages;

  /// Button when some pages are chosen: shares that many images.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Export 1 image} other{Export {count} images}}'**
  String exportImagesCount(int count);

  /// Button that goes back to the editor.
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get exportContinueEditing;

  /// Progress while the pages are made.
  ///
  /// In en, this message translates to:
  /// **'Preparing page {current} of {total}'**
  String exportPreparingPage(int current, int total);

  /// Progress while the PDF is written.
  ///
  /// In en, this message translates to:
  /// **'Writing the PDF…'**
  String get exportWritingPdf;

  /// Progress while the images are copied.
  ///
  /// In en, this message translates to:
  /// **'Preparing the images…'**
  String get exportPreparingImages;

  /// Message after Cancel.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled. Nothing was saved.'**
  String get exportCancelled;

  /// Message when Back is pressed during an export.
  ///
  /// In en, this message translates to:
  /// **'Cancel the export first.'**
  String get exportBackBlocked;

  /// Title of the result after Save as PDF.
  ///
  /// In en, this message translates to:
  /// **'PDF saved'**
  String get exportSavedTitle;

  /// The file name and size in the result.
  ///
  /// In en, this message translates to:
  /// **'{name}.pdf, {size}'**
  String exportSavedDetail(String name, String size);

  /// Note in the result after Save as PDF.
  ///
  /// In en, this message translates to:
  /// **'It is in Files, and your scan can still be edited.'**
  String get exportSavedNote;

  /// Title of the result after Share PDF.
  ///
  /// In en, this message translates to:
  /// **'PDF shared'**
  String get exportSharedTitle;

  /// Note in the result after Share PDF.
  ///
  /// In en, this message translates to:
  /// **'The share sheet took {name}.pdf.'**
  String exportSharedNote(String name);

  /// Title of the result after exporting images.
  ///
  /// In en, this message translates to:
  /// **'Images shared'**
  String get exportImagesTitle;

  /// Note in the result after exporting images.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 image went} other{{count} images went}} to the share sheet.'**
  String exportImagesNote(int count);

  /// Button in the result: shares the saved PDF.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get exportShare;

  /// Button in the result: saves a copy of the PDF where the person chooses.
  ///
  /// In en, this message translates to:
  /// **'Save a copy to phone'**
  String get exportSaveCopy;

  /// Message after the copy was saved.
  ///
  /// In en, this message translates to:
  /// **'Copy saved to your phone.'**
  String get exportCopySaved;

  /// Message when the copy could not be saved.
  ///
  /// In en, this message translates to:
  /// **'The copy could not be saved.'**
  String get exportCopyFailed;

  /// Button in the result: goes back to the app.
  ///
  /// In en, this message translates to:
  /// **'Return to {app}'**
  String exportReturn(String app);

  /// Button in the result: shows the options again.
  ///
  /// In en, this message translates to:
  /// **'Back to options'**
  String get exportAnother;

  /// Title of the error.
  ///
  /// In en, this message translates to:
  /// **'Export didn\'t finish'**
  String get exportErrorTitle;

  /// Error: the storage is full.
  ///
  /// In en, this message translates to:
  /// **'Your phone is out of storage space. Free some space and try again.'**
  String get exportErrorNoSpace;

  /// Error: a page could not be made.
  ///
  /// In en, this message translates to:
  /// **'A page couldn\'t be prepared. Try again; your scan is unchanged.'**
  String get exportErrorPage;

  /// Error: a file could not be written.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be written. Try again.'**
  String get exportErrorWrite;

  /// Error: the share sheet could not open.
  ///
  /// In en, this message translates to:
  /// **'The share sheet couldn\'t open. Try again.'**
  String get exportErrorShare;

  /// Error: nothing to export.
  ///
  /// In en, this message translates to:
  /// **'There are no pages to export.'**
  String get exportErrorNoPages;

  /// Error: anything else.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get exportErrorUnknown;

  /// Button on the error.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get exportRetry;

  /// Button that closes the error.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get exportDismiss;

  /// Button that chooses every page again.
  ///
  /// In en, this message translates to:
  /// **'All pages'**
  String get exportPagesAll;

  /// Screen reader label while a PDF is being opened.
  ///
  /// In en, this message translates to:
  /// **'Opening…'**
  String get viewerOpening;

  /// Button in the PDF viewer that asks for a page number.
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get viewerGoToPage;

  /// Label of the page number field.
  ///
  /// In en, this message translates to:
  /// **'Page number'**
  String get viewerPageNumberLabel;

  /// Error when the page number is not a page of the PDF.
  ///
  /// In en, this message translates to:
  /// **'Enter a page from 1 to {total}'**
  String viewerPageNumberInvalid(int total);

  /// Button that goes to the page typed.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get viewerGo;

  /// Title of the password question.
  ///
  /// In en, this message translates to:
  /// **'This PDF is protected'**
  String get viewerPasswordTitle;

  /// Explains the password question and that the password is not kept.
  ///
  /// In en, this message translates to:
  /// **'Enter the password to open {title}. It is only used to open the file and is not saved.'**
  String viewerPasswordNote(String title);

  /// Label of the password field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get viewerPasswordLabel;

  /// Error when the password is wrong.
  ///
  /// In en, this message translates to:
  /// **'That password didn\'t work. Try again.'**
  String get viewerPasswordWrong;

  /// Button that opens the PDF with the password typed.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get viewerPasswordOpen;

  /// Title when a PDF cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'This PDF can\'t be opened'**
  String get viewerFailedTitle;

  /// Reason: the file is damaged or not a PDF.
  ///
  /// In en, this message translates to:
  /// **'The file is damaged or isn\'t a PDF.'**
  String get viewerFailedDamaged;

  /// Reason: the file could not be read.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be read. It may have been moved or deleted.'**
  String get viewerFailedUnreadable;

  /// Button that opens the PDF again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get viewerRetry;

  /// Action in the menu of a scan that has a PDF: opens it in the viewer.
  ///
  /// In en, this message translates to:
  /// **'View PDF'**
  String get filesActionViewPdf;

  /// Button in the result of Save as PDF: opens the PDF in the viewer.
  ///
  /// In en, this message translates to:
  /// **'Open file'**
  String get exportOpenFile;

  /// Title of the merge screen.
  ///
  /// In en, this message translates to:
  /// **'Merge PDFs'**
  String get mergeTitle;

  /// Title of the merge screen before any file is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose the PDFs to merge'**
  String get mergeEmptyTitle;

  /// Explains the merge screen before any file is chosen.
  ///
  /// In en, this message translates to:
  /// **'Pick two or more PDFs. They are joined in the order you set, and the originals are not changed.'**
  String get mergeEmptyBody;

  /// Button that opens the list of PDFs to add to the merge.
  ///
  /// In en, this message translates to:
  /// **'Add PDFs'**
  String get mergeAdd;

  /// How many files are in the merge list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String mergeCount(int count);

  /// Summary under the merge list: the count and the total size.
  ///
  /// In en, this message translates to:
  /// **'{files} · about {size}'**
  String mergeSummary(String files, String size);

  /// Label of the name field of the merge screen.
  ///
  /// In en, this message translates to:
  /// **'Name of the merged PDF'**
  String get mergeNameLabel;

  /// Button that starts the merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeAction;

  /// Why Merge is off with fewer than two files.
  ///
  /// In en, this message translates to:
  /// **'Add at least two PDFs to merge.'**
  String get mergeNeedTwo;

  /// The most files one merge takes.
  ///
  /// In en, this message translates to:
  /// **'You can merge up to {count} files at a time.'**
  String mergeLimit(int count);

  /// Name of the button that moves a file up in the merge list.
  ///
  /// In en, this message translates to:
  /// **'Move {name} up'**
  String mergeMoveUp(String name);

  /// Name of the button that moves a file down in the merge list.
  ///
  /// In en, this message translates to:
  /// **'Move {name} down'**
  String mergeMoveDown(String name);

  /// Name of the button that removes a file from the merge list.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the list'**
  String mergeRemove(String name);

  /// Name of the drag handle of a row of the merge list.
  ///
  /// In en, this message translates to:
  /// **'Drag to move {name}'**
  String mergeDragHandle(String name);

  /// Position of a row in the merge list, for a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Number {position} of {total}'**
  String mergePosition(int position, int total);

  /// Title of the list of PDFs to add to the merge.
  ///
  /// In en, this message translates to:
  /// **'Choose PDFs'**
  String get mergePickerTitle;

  /// Button that adds the chosen PDFs to the merge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 file} other{Add {count} files}}'**
  String mergePickerAdd(int count);

  /// Said when every PDF of the library is already in the merge.
  ///
  /// In en, this message translates to:
  /// **'There are no other PDFs in your library to add.'**
  String get mergePickerEmpty;

  /// How many more files the merge list takes.
  ///
  /// In en, this message translates to:
  /// **'You can add {count} more.'**
  String mergePickerRoom(int count);

  /// Progress while the files of a merge are opened.
  ///
  /// In en, this message translates to:
  /// **'Opening file {done} of {total}'**
  String mergeOpening(int done, int total);

  /// Progress while PDFium builds the merged file (no percentage).
  ///
  /// In en, this message translates to:
  /// **'Putting the pages together…'**
  String get mergeAssembling;

  /// Progress while the merged file is written.
  ///
  /// In en, this message translates to:
  /// **'Writing the merged PDF'**
  String get mergeWriting;

  /// Title of the result of a merge.
  ///
  /// In en, this message translates to:
  /// **'PDFs merged'**
  String get mergeDoneTitle;

  /// What the merged PDF holds.
  ///
  /// In en, this message translates to:
  /// **'{pages, plural, =1{1 page} other{{pages} pages}} from {files}, {size}'**
  String mergeDoneDetail(int pages, String files, String size);

  /// Said after a merge.
  ///
  /// In en, this message translates to:
  /// **'The originals were not changed. The merged PDF is in Files.'**
  String get mergeDoneNote;

  /// Button that opens the merged PDF in the viewer.
  ///
  /// In en, this message translates to:
  /// **'Open the PDF'**
  String get mergeOpenFile;

  /// Button that leaves the result of a merge.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mergeDone;

  /// Title of a failed merge.
  ///
  /// In en, this message translates to:
  /// **'Could not merge'**
  String get mergeErrorTitle;

  /// Error: the number of files is wrong.
  ///
  /// In en, this message translates to:
  /// **'Choose between 2 and {max} PDFs.'**
  String mergeErrorCount(int max);

  /// Error: a file is gone.
  ///
  /// In en, this message translates to:
  /// **'{name} is no longer in your library.'**
  String mergeErrorMissing(String name);

  /// Error: a file is gone (name unknown).
  ///
  /// In en, this message translates to:
  /// **'A file is no longer in your library.'**
  String get mergeErrorMissingGeneric;

  /// Error: a file cannot be read.
  ///
  /// In en, this message translates to:
  /// **'{name} could not be read. It may be damaged.'**
  String mergeErrorUnreadable(String name);

  /// Error: a file cannot be read (name unknown).
  ///
  /// In en, this message translates to:
  /// **'A file could not be read. It may be damaged.'**
  String get mergeErrorUnreadableGeneric;

  /// Error: a file is not a PDF.
  ///
  /// In en, this message translates to:
  /// **'Only PDF files can be merged.'**
  String get mergeErrorKind;

  /// Error: a password is needed.
  ///
  /// In en, this message translates to:
  /// **'A protected file needs its password.'**
  String get mergeErrorPassword;

  /// Error: a file changed during the merge.
  ///
  /// In en, this message translates to:
  /// **'A file changed while merging. Try again.'**
  String get mergeErrorChanged;

  /// Error: the result failed its check.
  ///
  /// In en, this message translates to:
  /// **'The merged PDF did not pass its check, so nothing was saved.'**
  String get mergeErrorInvalid;

  /// Error: the storage filled up during the merge.
  ///
  /// In en, this message translates to:
  /// **'The phone ran out of space. Nothing was saved.'**
  String get mergeErrorNoSpace;

  /// Why the merge does not start: free space.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space: about {needed} are needed and {available} are free. Free some space or choose fewer files.'**
  String mergeErrorSpace(String needed, String available);

  /// Why the merge does not start: memory.
  ///
  /// In en, this message translates to:
  /// **'Not enough memory for these files: about {needed} are needed and {available} are available. Close other apps or choose fewer or smaller files.'**
  String mergeErrorMemory(String needed, String available);

  /// Why the merge does not start: the phone could not be asked.
  ///
  /// In en, this message translates to:
  /// **'The free space and memory of the phone could not be checked, so the merge did not start.'**
  String get mergeErrorResources;

  /// Error: anything else.
  ///
  /// In en, this message translates to:
  /// **'The merge failed. Nothing was saved.'**
  String get mergeErrorUnknown;

  /// Said after the person cancelled a merge.
  ///
  /// In en, this message translates to:
  /// **'Merge cancelled. Nothing was saved.'**
  String get mergeCancelled;

  /// Title of the question asked when a protected file is merged.
  ///
  /// In en, this message translates to:
  /// **'The merged PDF will not be protected'**
  String get mergeUnprotectedTitle;

  /// Body of the question asked when a protected file is merged.
  ///
  /// In en, this message translates to:
  /// **'At least one of these files is protected by a password. The merged PDF is saved without a password. The original files keep their protection.'**
  String get mergeUnprotectedBody;

  /// Button that agrees to an unprotected result.
  ///
  /// In en, this message translates to:
  /// **'Merge without protection'**
  String get mergeUnprotectedContinue;

  /// Action of the selection in Files that opens the merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeFilesAction;

  /// Progress while the merged file is checked.
  ///
  /// In en, this message translates to:
  /// **'Checking the merged PDF'**
  String get mergeChecking;

  /// Said when Back is pressed while a merge runs.
  ///
  /// In en, this message translates to:
  /// **'Cancel the merge first.'**
  String get mergeBackBlocked;

  /// Title of the split screen.
  ///
  /// In en, this message translates to:
  /// **'Split PDF'**
  String get splitTitle;

  /// Title of the list of PDFs of the split.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF to split'**
  String get splitPickerTitle;

  /// How many pages the file to split has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String splitSourcePages(int count);

  /// Said when the page count of a protected file is not known yet.
  ///
  /// In en, this message translates to:
  /// **'Protected: the pages are counted when the file is opened.'**
  String get splitSourceProtected;

  /// Said while the file to split is opened to count its pages.
  ///
  /// In en, this message translates to:
  /// **'Counting the pages…'**
  String get splitLoading;

  /// Said when the file to split cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'This file could not be read. It may be damaged.'**
  String get splitLoadFailed;

  /// The split mode: one file per range of pages.
  ///
  /// In en, this message translates to:
  /// **'Ranges'**
  String get splitModeRanges;

  /// The split mode: one file per page.
  ///
  /// In en, this message translates to:
  /// **'Every page'**
  String get splitModeEvery;

  /// Label of the field of ranges.
  ///
  /// In en, this message translates to:
  /// **'Pages for each file'**
  String get splitRangesLabel;

  /// Hint of the field of ranges.
  ///
  /// In en, this message translates to:
  /// **'For example 1-3, 5, 8-12'**
  String get splitRangesHint;

  /// Explains the ranges mode.
  ///
  /// In en, this message translates to:
  /// **'Each range becomes its own PDF.'**
  String get splitRangesHelp;

  /// Explains the every page mode.
  ///
  /// In en, this message translates to:
  /// **'Each page becomes its own PDF.'**
  String get splitEveryHelp;

  /// How many files the split will make.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file will be made} other{{count} files will be made}}'**
  String splitCount(int count);

  /// Said when the page count is not known yet.
  ///
  /// In en, this message translates to:
  /// **'The number of files is known when the file is opened.'**
  String get splitCountUnknown;

  /// Label of the name field of the split.
  ///
  /// In en, this message translates to:
  /// **'Name for the new files'**
  String get splitNameLabel;

  /// Button that starts the split.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get splitAction;

  /// Why Split is off when no range is typed.
  ///
  /// In en, this message translates to:
  /// **'Type the pages for each file.'**
  String get splitNeedRanges;

  /// A range is empty.
  ///
  /// In en, this message translates to:
  /// **'A range is empty. Remove the extra comma.'**
  String get splitProblemEmptyItem;

  /// A piece is not a page.
  ///
  /// In en, this message translates to:
  /// **'\"{text}\" is not a page or a range of pages.'**
  String splitProblemInvalid(String text);

  /// Page zero.
  ///
  /// In en, this message translates to:
  /// **'\"{text}\": the first page is 1.'**
  String splitProblemZero(String text);

  /// A range written backwards.
  ///
  /// In en, this message translates to:
  /// **'\"{text}\" goes backwards. Write it from the lower page to the higher.'**
  String splitProblemReversed(String text);

  /// A page after the last.
  ///
  /// In en, this message translates to:
  /// **'\"{text}\": the file has only {count, plural, =1{1 page} other{{count} pages}}.'**
  String splitProblemOutOfRange(String text, int count);

  /// The same range twice.
  ///
  /// In en, this message translates to:
  /// **'{first} is written twice.'**
  String splitProblemDuplicate(String first);

  /// Two ranges that overlap.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} share pages. Ranges cannot overlap.'**
  String splitProblemOverlap(String first, String second);

  /// Too many ranges.
  ///
  /// In en, this message translates to:
  /// **'That would make {count} files; at most {max} can be made at a time.'**
  String splitTooManyRanges(int count, int max);

  /// Every page on a file with too many pages.
  ///
  /// In en, this message translates to:
  /// **'This file has {count} pages. Every page makes at most {max} files; use ranges instead.'**
  String splitTooManyPages(int count, int max);

  /// Why the split does not start or stops: free space.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space: about {needed} are needed and {available} are free. Free some space and try again.'**
  String splitErrorSpace(String needed, String available);

  /// Why the split does not start: memory.
  ///
  /// In en, this message translates to:
  /// **'Not enough memory for this file: about {needed} are needed and {available} are available. Close other apps and try again.'**
  String splitErrorMemory(String needed, String available);

  /// Why the split does not start: the phone could not be asked.
  ///
  /// In en, this message translates to:
  /// **'The free space and memory of the phone could not be checked, so the split did not start.'**
  String get splitErrorResources;

  /// Progress while the file to split is opened.
  ///
  /// In en, this message translates to:
  /// **'Opening the file'**
  String get splitOpening;

  /// Progress while the files of a split are made.
  ///
  /// In en, this message translates to:
  /// **'Making file {done} of {total}'**
  String splitMaking(int done, int total);

  /// Progress while the new files are checked and kept.
  ///
  /// In en, this message translates to:
  /// **'Saving the new files'**
  String get splitSaving;

  /// Title of the result of a split.
  ///
  /// In en, this message translates to:
  /// **'PDF split'**
  String get splitDoneTitle;

  /// What a split made: the number of files and their size together.
  ///
  /// In en, this message translates to:
  /// **'{files}, {size}'**
  String splitDoneDetail(String files, String size);

  /// Said after a split.
  ///
  /// In en, this message translates to:
  /// **'The original was not changed. The new files are in Files.'**
  String get splitDoneNote;

  /// Button that moves all the files of a split to the trash.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete the new file} other{Delete all {count} new files}}'**
  String splitDeleteAll(int count);

  /// Said after all the files of a split were deleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The new file was moved to the trash.} other{{count} new files were moved to the trash.}}'**
  String splitDeleted(int count);

  /// Button that brings back all the files of a split.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get splitUndo;

  /// Title of a failed split.
  ///
  /// In en, this message translates to:
  /// **'Could not split'**
  String get splitErrorTitle;

  /// Error: the file cannot be read.
  ///
  /// In en, this message translates to:
  /// **'{name} could not be read. It may be damaged.'**
  String splitErrorUnreadable(String name);

  /// Error: the file cannot be read (name unknown).
  ///
  /// In en, this message translates to:
  /// **'The file could not be read. It may be damaged.'**
  String get splitErrorUnreadableGeneric;

  /// Error: the file is gone.
  ///
  /// In en, this message translates to:
  /// **'The file is no longer in your library.'**
  String get splitErrorMissing;

  /// Error: a password is needed.
  ///
  /// In en, this message translates to:
  /// **'A protected file needs its password.'**
  String get splitErrorPassword;

  /// Error: the file changed during the split.
  ///
  /// In en, this message translates to:
  /// **'The file changed while it was being split. Try again.'**
  String get splitErrorChanged;

  /// Error: a result failed its check.
  ///
  /// In en, this message translates to:
  /// **'A new file did not pass its check, so nothing was saved.'**
  String get splitErrorInvalid;

  /// Error: the storage filled up during the split.
  ///
  /// In en, this message translates to:
  /// **'The phone ran out of space. Nothing was saved.'**
  String get splitErrorNoSpace;

  /// Error: a range is after the last page.
  ///
  /// In en, this message translates to:
  /// **'The file has only {count, plural, =1{1 page} other{{count} pages}}. Check the ranges.'**
  String splitErrorPages(int count);

  /// Error: too many files.
  ///
  /// In en, this message translates to:
  /// **'That would make {needed} files; the most that can be made at a time is {available}.'**
  String splitErrorTooMany(int needed, int available);

  /// Error: anything else.
  ///
  /// In en, this message translates to:
  /// **'The split failed. Nothing was saved.'**
  String get splitErrorUnknown;

  /// Said after the person cancelled a split.
  ///
  /// In en, this message translates to:
  /// **'Split cancelled. Nothing was saved.'**
  String get splitCancelled;

  /// Said when Back is pressed while a split runs.
  ///
  /// In en, this message translates to:
  /// **'Cancel the split first.'**
  String get splitBackBlocked;

  /// Title of the question asked when a protected file is split.
  ///
  /// In en, this message translates to:
  /// **'The new files will not be protected'**
  String get splitUnprotectedTitle;

  /// Body of the question asked when a protected file is split.
  ///
  /// In en, this message translates to:
  /// **'This file is protected by a password. The new files are saved without a password. The original keeps its protection.'**
  String get splitUnprotectedBody;

  /// Button that agrees to unprotected new files.
  ///
  /// In en, this message translates to:
  /// **'Split without protection'**
  String get splitUnprotectedContinue;

  /// Title of the question asked when the outputs would be far larger than the source.
  ///
  /// In en, this message translates to:
  /// **'The new files will be much larger'**
  String get splitLargeTitle;

  /// Body of the question asked when the outputs would be far larger than the source.
  ///
  /// In en, this message translates to:
  /// **'The pages share large parts of the file, and every new file carries its own copy. The new files would take about {size} in all, against {source} for the original. Continue?'**
  String splitLargeBody(String size, String source);

  /// Button that agrees to much larger outputs.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get splitLargeContinue;

  /// Action of Files that opens the split.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get splitFilesAction;

  /// Button that chooses another file to split.
  ///
  /// In en, this message translates to:
  /// **'Change file'**
  String get splitChange;

  /// Button that chooses the file to split.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF'**
  String get splitChoose;

  /// Empty state of the split screen.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF, then say which pages become separate files.'**
  String get splitEmptyBody;

  /// How many files a split made.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String splitFiles(int count);

  /// Title of the rotate screen.
  ///
  /// In en, this message translates to:
  /// **'Rotate pages'**
  String get rotateTitle;

  /// Title of the list of PDFs of the rotate tool.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF to rotate'**
  String get rotatePickerTitle;

  /// Empty state of the rotate screen.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF, then turn the pages that are the wrong way round.'**
  String get rotateEmptyBody;

  /// Button that chooses the file to rotate.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF'**
  String get rotateChoose;

  /// Button that chooses another file to rotate.
  ///
  /// In en, this message translates to:
  /// **'Change file'**
  String get rotateChange;

  /// Said while the file to rotate is opened.
  ///
  /// In en, this message translates to:
  /// **'Opening the file…'**
  String get rotateOpening;

  /// Said when the file to rotate cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'This file could not be opened. It may be damaged.'**
  String get rotateOpenFailed;

  /// Said when the person gave up the password of the file to rotate.
  ///
  /// In en, this message translates to:
  /// **'A protected file needs its password before its pages can be shown.'**
  String get rotatePasswordNeeded;

  /// Button that asks for the password again.
  ///
  /// In en, this message translates to:
  /// **'Enter the password'**
  String get rotateEnterPassword;

  /// The pages and the size of the file to rotate.
  ///
  /// In en, this message translates to:
  /// **'{pages}, {size}'**
  String rotateSourceDetail(String pages, String size);

  /// How many pages a file has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String rotatePageCount(int count);

  /// Hint under the pages of the rotate screen.
  ///
  /// In en, this message translates to:
  /// **'Tap pages to select them, then turn them. Nothing changes until you press Rotate.'**
  String get rotateHint;

  /// How many pages are selected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No page selected} =1{1 page selected} other{{count} pages selected}}'**
  String rotateSelected(int count);

  /// Button that selects every page.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get rotateSelectAll;

  /// Button that clears the selection of pages.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get rotateClearSelection;

  /// Button that turns the selected pages a quarter turn to the left.
  ///
  /// In en, this message translates to:
  /// **'Turn left'**
  String get rotateLeft;

  /// Button that turns the selected pages a quarter turn to the right.
  ///
  /// In en, this message translates to:
  /// **'Turn right'**
  String get rotateRight;

  /// Button that undoes the last turn.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get rotateUndo;

  /// Button that does the undone turn again.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get rotateRedo;

  /// Button that puts every page back as it was.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get rotateReset;

  /// Name of a page in the grid of the rotate screen.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String rotatePageTile(int number);

  /// Name of a page that is turned, for a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Page {number}, turned {value} degrees clockwise'**
  String rotatePageTurned(int number, int value);

  /// Button on a page that turns only that page to the right.
  ///
  /// In en, this message translates to:
  /// **'Turn page {number} right'**
  String rotateTurnPage(int number);

  /// How many pages will be turned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page will be turned} other{{count} pages will be turned}}'**
  String rotateChangedCount(int count);

  /// Why Rotate is off: no page is turned yet.
  ///
  /// In en, this message translates to:
  /// **'Turn at least one page.'**
  String get rotateNoChange;

  /// Said while the file is read for a signature and the phone for space and memory.
  ///
  /// In en, this message translates to:
  /// **'Checking the file…'**
  String get rotateChecking;

  /// Label of the name field of the rotate screen.
  ///
  /// In en, this message translates to:
  /// **'Name for the new file'**
  String get rotateNameLabel;

  /// Button that starts the rotation.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get rotateAction;

  /// Note shown on the rotate screen for a signed file.
  ///
  /// In en, this message translates to:
  /// **'This file is digitally signed. The new file will not be the signed document.'**
  String get rotateSignedNote;

  /// Title of the question asked before a signed file is rotated.
  ///
  /// In en, this message translates to:
  /// **'This file is digitally signed'**
  String get rotateSignedTitle;

  /// Body of the question asked before a signed file is rotated.
  ///
  /// In en, this message translates to:
  /// **'Turning pages changes the document. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.'**
  String get rotateSignedBody;

  /// Button that agrees to rotate a signed file into a new copy.
  ///
  /// In en, this message translates to:
  /// **'Make a new copy'**
  String get rotateSignedContinue;

  /// Progress while the pages are turned and the file is encoded.
  ///
  /// In en, this message translates to:
  /// **'Turning the pages…'**
  String get rotateTurning;

  /// Progress while the new file is written.
  ///
  /// In en, this message translates to:
  /// **'Writing the new file'**
  String get rotateWriting;

  /// Progress while the new file is opened again and checked.
  ///
  /// In en, this message translates to:
  /// **'Checking the new file'**
  String get rotateCheckingResult;

  /// Progress while the new file is kept.
  ///
  /// In en, this message translates to:
  /// **'Saving the new file'**
  String get rotateSaving;

  /// Title of the result of a rotation.
  ///
  /// In en, this message translates to:
  /// **'Pages turned'**
  String get rotateDoneTitle;

  /// How many pages of the file were turned.
  ///
  /// In en, this message translates to:
  /// **'Pages turned: {current} of {total}'**
  String rotateDoneDetail(int current, int total);

  /// Said after a rotation.
  ///
  /// In en, this message translates to:
  /// **'The original was not changed. The new file is in Files.'**
  String get rotateDoneNote;

  /// Said after a signed file was rotated.
  ///
  /// In en, this message translates to:
  /// **'The original keeps its signature. That signature does not apply to the new file.'**
  String get rotateDoneSigned;

  /// Button that moves the new file to the trash.
  ///
  /// In en, this message translates to:
  /// **'Delete the new file'**
  String get rotateDeleteNew;

  /// Said after the new file was deleted.
  ///
  /// In en, this message translates to:
  /// **'The new file was moved to the trash.'**
  String get rotateDeleted;

  /// Title of a failed rotation.
  ///
  /// In en, this message translates to:
  /// **'Could not rotate'**
  String get rotateErrorTitle;

  /// Why the rotation does not start: free space.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space: about {needed} are needed and {available} are free. Free some space and try again.'**
  String rotateErrorSpace(String needed, String available);

  /// Why the rotation does not start: memory.
  ///
  /// In en, this message translates to:
  /// **'Not enough memory for this file: about {needed} are needed and {available} are available. Close other apps and try again.'**
  String rotateErrorMemory(String needed, String available);

  /// Why the rotation does not start: the phone could not be asked.
  ///
  /// In en, this message translates to:
  /// **'The free space and memory of the phone could not be checked, so the rotation did not start.'**
  String get rotateErrorResources;

  /// Error: the file cannot be read.
  ///
  /// In en, this message translates to:
  /// **'{name} could not be read. It may be damaged.'**
  String rotateErrorUnreadable(String name);

  /// Error: the file cannot be read (name unknown).
  ///
  /// In en, this message translates to:
  /// **'The file could not be read. It may be damaged.'**
  String get rotateErrorUnreadableGeneric;

  /// Error: the file is gone.
  ///
  /// In en, this message translates to:
  /// **'The file is no longer in your library.'**
  String get rotateErrorMissing;

  /// Error: a password is needed.
  ///
  /// In en, this message translates to:
  /// **'A protected file needs its password.'**
  String get rotateErrorPassword;

  /// Error: the file changed.
  ///
  /// In en, this message translates to:
  /// **'The file is not the one that was shown (it changed or has other pages). Open it again.'**
  String get rotateErrorChanged;

  /// Error: a result failed its check.
  ///
  /// In en, this message translates to:
  /// **'The new file did not pass its check (its pages, bookmarks or protection were not as they should be), so nothing was saved.'**
  String get rotateErrorInvalid;

  /// Error: the storage filled up during the rotation.
  ///
  /// In en, this message translates to:
  /// **'The phone ran out of space. Nothing was saved.'**
  String get rotateErrorNoSpace;

  /// Error: anything else.
  ///
  /// In en, this message translates to:
  /// **'The rotation failed. Nothing was saved.'**
  String get rotateErrorUnknown;

  /// Said after the person cancelled a rotation.
  ///
  /// In en, this message translates to:
  /// **'Rotation cancelled. Nothing was saved.'**
  String get rotateCancelled;

  /// Said when Back is pressed while a rotation runs.
  ///
  /// In en, this message translates to:
  /// **'Cancel the rotation first.'**
  String get rotateBackBlocked;

  /// Action of Files that opens the rotate tool.
  ///
  /// In en, this message translates to:
  /// **'Rotate pages'**
  String get rotateFilesAction;

  /// Row of the Tools screen: rotate pages.
  ///
  /// In en, this message translates to:
  /// **'Rotate pages'**
  String get toolsRowRotate;

  /// Title of the reorder screen.
  ///
  /// In en, this message translates to:
  /// **'Reorder pages'**
  String get reorderTitle;

  /// Title of the list of PDFs of the reorder tool.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF to reorder'**
  String get reorderPickerTitle;

  /// Hint above the pages of the reorder screen.
  ///
  /// In en, this message translates to:
  /// **'Drag a page by its handle, or use the arrows, to move it. Nothing changes until you press Save order.'**
  String get reorderHint;

  /// Button that makes the new file with the new order.
  ///
  /// In en, this message translates to:
  /// **'Save order'**
  String get reorderAction;

  /// Name of the handle that drags a page.
  ///
  /// In en, this message translates to:
  /// **'Drag page {number}'**
  String reorderDragHandle(int number);

  /// Name of the button that moves a page one place earlier.
  ///
  /// In en, this message translates to:
  /// **'Move page {number} up'**
  String reorderMoveUp(int number);

  /// Name of the button that moves a page one place later.
  ///
  /// In en, this message translates to:
  /// **'Move page {number} down'**
  String reorderMoveDown(int number);

  /// Where a page is in the new order.
  ///
  /// In en, this message translates to:
  /// **'Place {current} of {total}'**
  String reorderPosition(int current, int total);

  /// How many pages are no longer where they were.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page changed place} other{{count} pages changed place}}'**
  String reorderChangedCount(int count);

  /// Said while no page was moved.
  ///
  /// In en, this message translates to:
  /// **'Move at least one page.'**
  String get reorderNoChange;

  /// Body of the question asked before a signed file is reordered.
  ///
  /// In en, this message translates to:
  /// **'Changing the order of the pages changes the document. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.'**
  String get reorderSignedBody;

  /// Progress while the pages are moved and the file is encoded.
  ///
  /// In en, this message translates to:
  /// **'Reordering the pages…'**
  String get reorderMoving;

  /// Title of the result of a reordering.
  ///
  /// In en, this message translates to:
  /// **'Pages reordered'**
  String get reorderDoneTitle;

  /// How many pages of the file changed place.
  ///
  /// In en, this message translates to:
  /// **'Pages that changed place: {current} of {total}'**
  String reorderDoneDetail(int current, int total);

  /// Title of the error of a reordering.
  ///
  /// In en, this message translates to:
  /// **'Could not reorder'**
  String get reorderErrorTitle;

  /// Error: the resources could not be read.
  ///
  /// In en, this message translates to:
  /// **'The free space and memory of the phone could not be checked, so the reordering did not start.'**
  String get reorderErrorResources;

  /// Error: a result failed its check.
  ///
  /// In en, this message translates to:
  /// **'The new file did not pass its check (its pages, their order, bookmarks or protection were not as they should be), so nothing was saved.'**
  String get reorderErrorInvalid;

  /// Error: something else went wrong.
  ///
  /// In en, this message translates to:
  /// **'The reordering failed. Nothing was saved.'**
  String get reorderErrorUnknown;

  /// Said after a reordering was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Reordering cancelled. Nothing was saved.'**
  String get reorderCancelled;

  /// Said when Back is pressed during a reordering.
  ///
  /// In en, this message translates to:
  /// **'Cancel the reordering first.'**
  String get reorderBackBlocked;

  /// Action of Files that opens the reorder tool.
  ///
  /// In en, this message translates to:
  /// **'Reorder pages'**
  String get reorderFilesAction;

  /// Row of the Tools screen: reorder pages.
  ///
  /// In en, this message translates to:
  /// **'Reorder pages'**
  String get toolsRowReorder;

  /// Said when the PDF to reorder is protected.
  ///
  /// In en, this message translates to:
  /// **'This PDF is protected. The new file cannot keep the password protection, and the app does not remove it without telling you, so its pages cannot be reordered.'**
  String get reorderProtected;

  /// Note above the pages of the reorder screen: what the new file does not carry over.
  ///
  /// In en, this message translates to:
  /// **'The new file keeps the pages and their content. It does not keep the bookmarks, page labels or form fields of the original.'**
  String get reorderLosesNote;

  /// Title of the extract or delete screen.
  ///
  /// In en, this message translates to:
  /// **'Extract or delete pages'**
  String get extractTitle;

  /// Title of the list of PDFs of the extract or delete tool.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF'**
  String get extractPickerTitle;

  /// Choice: the new file has the chosen pages.
  ///
  /// In en, this message translates to:
  /// **'Extract'**
  String get extractModeExtract;

  /// Choice: the new file has every page but the chosen ones.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get extractModeDelete;

  /// Hint above the pages when Extract is chosen.
  ///
  /// In en, this message translates to:
  /// **'Tap the pages you want in the new file. Nothing changes until you press Make new file.'**
  String get extractHintExtract;

  /// Hint above the pages when Delete is chosen.
  ///
  /// In en, this message translates to:
  /// **'Tap the pages you want to leave out of the new file. Nothing changes until you press Make new file.'**
  String get extractHintDelete;

  /// How many pages the new file will have.
  ///
  /// In en, this message translates to:
  /// **'The new file will have {current} of {total} pages'**
  String extractSummary(int current, int total);

  /// Said while no page is chosen and Extract is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one page to extract.'**
  String get extractNeedExtract;

  /// Said while no page is chosen and Delete is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one page to delete.'**
  String get extractNeedDelete;

  /// Said when every page is chosen and Extract is chosen.
  ///
  /// In en, this message translates to:
  /// **'Every page is chosen. Extracting all of them would only copy the file.'**
  String get extractAllExtract;

  /// Said when every page is chosen and Delete is chosen.
  ///
  /// In en, this message translates to:
  /// **'Every page is chosen. A file must keep at least one page.'**
  String get extractAllDelete;

  /// Button that makes the new file.
  ///
  /// In en, this message translates to:
  /// **'Make new file'**
  String get extractAction;

  /// Note above the pages of the extract or delete screen: what the new file does not carry over.
  ///
  /// In en, this message translates to:
  /// **'The new file keeps the pages and their content, web links and notes. It does not keep the bookmarks, links to pages, page labels, form fields, title, author or accessibility tags of the original.'**
  String get extractLosesNote;

  /// Body of the question asked before a signed file is used.
  ///
  /// In en, this message translates to:
  /// **'Making a new file from some pages changes the document. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.'**
  String get extractSignedBody;

  /// Said when the PDF is protected.
  ///
  /// In en, this message translates to:
  /// **'This PDF is protected. The new file cannot keep the password protection, and the app does not remove it without telling you, so its pages cannot be extracted or deleted.'**
  String get extractProtected;

  /// Progress while the pages are copied and the file is encoded.
  ///
  /// In en, this message translates to:
  /// **'Making the new file…'**
  String get extractWorking;

  /// Title of the result.
  ///
  /// In en, this message translates to:
  /// **'New file made'**
  String get extractDoneTitle;

  /// How many pages of the file are in the new file.
  ///
  /// In en, this message translates to:
  /// **'Pages in the new file: {current} of {total}'**
  String extractDoneDetail(int current, int total);

  /// Title of the error.
  ///
  /// In en, this message translates to:
  /// **'Could not make the new file'**
  String get extractErrorTitle;

  /// Error: the resources could not be read.
  ///
  /// In en, this message translates to:
  /// **'The free space and memory of the phone could not be checked, so nothing was made.'**
  String get extractErrorResources;

  /// Error: a result failed its check.
  ///
  /// In en, this message translates to:
  /// **'The new file did not pass its check (its pages, their order, size or text were not as they should be), so nothing was saved.'**
  String get extractErrorInvalid;

  /// Error: something else went wrong.
  ///
  /// In en, this message translates to:
  /// **'The new file could not be made. Nothing was saved.'**
  String get extractErrorUnknown;

  /// Said after the run was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Nothing was saved.'**
  String get extractCancelled;

  /// Said when Back is pressed during the run.
  ///
  /// In en, this message translates to:
  /// **'Cancel the new file first.'**
  String get extractBackBlocked;

  /// Action of Files that opens the extract or delete tool.
  ///
  /// In en, this message translates to:
  /// **'Extract or delete pages'**
  String get extractFilesAction;

  /// Title of the list of PDFs of the compress tool.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF to compress'**
  String get compressPickerTitle;

  /// Hint above the choice of the level of the compress screen.
  ///
  /// In en, this message translates to:
  /// **'Choose how much the pictures in the file are made smaller. The new file is a copy; this file does not change.'**
  String get compressHint;

  /// Compress level: the smallest change.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get compressLevelLight;

  /// Compress level: the default.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get compressLevelBalanced;

  /// Compress level: the smallest files.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get compressLevelStrong;

  /// What the chosen level does to the pictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures up to {value} dpi, JPEG quality {number}'**
  String compressLevelDetail(int value, int number);

  /// Button that makes the compressed copy.
  ///
  /// In en, this message translates to:
  /// **'Compress'**
  String get compressAction;

  /// Note above the button of the compress screen: what is changed and what is not.
  ///
  /// In en, this message translates to:
  /// **'Only the pictures are made smaller. The text, drawings, bookmarks, links, page labels, forms and file details stay as they are. A scan gets much smaller; a file without large pictures may not, and then no new file is made.'**
  String get compressNote;

  /// Body of the question asked before a signed file is compressed.
  ///
  /// In en, this message translates to:
  /// **'Compressing writes the whole file again. The new file is not the signed document, and its signature must not be relied on as valid. The original file is not changed and keeps its signature.'**
  String get compressSignedBody;

  /// Said when the PDF to compress is protected.
  ///
  /// In en, this message translates to:
  /// **'This PDF is protected. Compressing it has not been made safe for protected files, and the app does not remove the protection without telling you, so it cannot be compressed.'**
  String get compressProtected;

  /// Progress while the pictures are written again.
  ///
  /// In en, this message translates to:
  /// **'Making the pictures smaller…'**
  String get compressWorking;

  /// Title of the result of a compression.
  ///
  /// In en, this message translates to:
  /// **'File compressed'**
  String get compressDoneTitle;

  /// The size of the file before and after the compression.
  ///
  /// In en, this message translates to:
  /// **'Before: {first} · After: {second}'**
  String compressDoneSizes(String first, String second);

  /// How much smaller the new file is, in percent.
  ///
  /// In en, this message translates to:
  /// **'Saved {value}%'**
  String compressDoneSaved(int value);

  /// Title of the error of a compression.
  ///
  /// In en, this message translates to:
  /// **'Could not compress'**
  String get compressErrorTitle;

  /// Error: the file is too big for the tool.
  ///
  /// In en, this message translates to:
  /// **'This file ({needed}) is bigger than the largest this tool takes on this phone ({available}).'**
  String compressErrorTooLarge(String needed, String available);

  /// Error: the compression gained nothing.
  ///
  /// In en, this message translates to:
  /// **'This file could not be made noticeably smaller (it has no large pictures, or they are already small), so no new file was made.'**
  String get compressErrorNothing;

  /// Error: a result failed its check.
  ///
  /// In en, this message translates to:
  /// **'The new file did not pass its check (its pages, text, size or bookmarks were not as they should be), so nothing was saved.'**
  String get compressErrorInvalid;

  /// Error: the resources could not be read.
  ///
  /// In en, this message translates to:
  /// **'The free space and memory of the phone could not be checked, so the compression did not start.'**
  String get compressErrorResources;

  /// Error: something else went wrong.
  ///
  /// In en, this message translates to:
  /// **'The compression failed. Nothing was saved.'**
  String get compressErrorUnknown;

  /// Said after a compression was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Compression cancelled. Nothing was saved.'**
  String get compressCancelled;

  /// Said when Back is pressed during a compression.
  ///
  /// In en, this message translates to:
  /// **'Cancel the compression first.'**
  String get compressBackBlocked;

  /// Action in the document menu: read the text of the pages.
  ///
  /// In en, this message translates to:
  /// **'Extract text'**
  String get ocrActionExtractText;

  /// Text under the title of the text screen before any text was read.
  ///
  /// In en, this message translates to:
  /// **'Reads the text on the pages of this document. Everything happens on this phone; nothing is sent anywhere.'**
  String get ocrSetupMessage;

  /// Label above the language chips of the text reading.
  ///
  /// In en, this message translates to:
  /// **'Languages in the document'**
  String get ocrLanguagesLabel;

  /// Note shown when Arabic is chosen: Arabic reading is a beta.
  ///
  /// In en, this message translates to:
  /// **'Arabic reading is a beta. Check numbers, names and dates before you rely on them.'**
  String get ocrArabicBeta;

  /// Button: start reading the text.
  ///
  /// In en, this message translates to:
  /// **'Read text'**
  String get ocrReadButton;

  /// Menu item and button: read the text again.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get ocrReadAgain;

  /// Progress of the text reading.
  ///
  /// In en, this message translates to:
  /// **'Reading page {current} of {total}'**
  String ocrReadingPage(int current, int total);

  /// Progress while the reading starts.
  ///
  /// In en, this message translates to:
  /// **'Getting ready…'**
  String get ocrPreparing;

  /// Shown while a cancelled reading stops.
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get ocrStopping;

  /// Note while reading: keep the app open.
  ///
  /// In en, this message translates to:
  /// **'Keep the app open while it reads. The screen stays on. Stopping saves nothing.'**
  String get ocrKeepOpenNote;

  /// Which page of the text is shown.
  ///
  /// In en, this message translates to:
  /// **'Page {position} of {total}'**
  String ocrPageOfTotal(int position, int total);

  /// Page label in a search result.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String ocrPage(int number);

  /// Button: previous page of the text.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get ocrPreviousPage;

  /// Button: next page of the text.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get ocrNextPage;

  /// Shown when a page has no text.
  ///
  /// In en, this message translates to:
  /// **'No text was found on this page.'**
  String get ocrNoTextOnPage;

  /// Hint of the field that finds words in the text.
  ///
  /// In en, this message translates to:
  /// **'Find in the text'**
  String get ocrFindHint;

  /// Label of the button that clears the find field.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get ocrFindClear;

  /// Position of the current match.
  ///
  /// In en, this message translates to:
  /// **'{position} of {count}'**
  String ocrFindCount(int position, int count);

  /// Shown when the words are not in the text.
  ///
  /// In en, this message translates to:
  /// **'No match'**
  String get ocrFindNone;

  /// Button: next match.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get ocrFindNext;

  /// Button: previous match.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get ocrFindPrevious;

  /// Menu item: copy the text of this page.
  ///
  /// In en, this message translates to:
  /// **'Copy this page'**
  String get ocrCopyPage;

  /// Menu item: copy the text of every page.
  ///
  /// In en, this message translates to:
  /// **'Copy all text'**
  String get ocrCopyAll;

  /// Message after copying text.
  ///
  /// In en, this message translates to:
  /// **'Text copied'**
  String get ocrCopied;

  /// Menu item: share the text as a .txt file.
  ///
  /// In en, this message translates to:
  /// **'Share as a text file'**
  String get ocrShareText;

  /// Menu item: open the document itself.
  ///
  /// In en, this message translates to:
  /// **'Open document'**
  String get ocrOpenDocument;

  /// Error: the reading failed.
  ///
  /// In en, this message translates to:
  /// **'The text could not be read. Try again.'**
  String get ocrErrorEngine;

  /// Error: the kind of document has no pages to read.
  ///
  /// In en, this message translates to:
  /// **'This kind of document cannot be read for text.'**
  String get ocrErrorUnsupported;

  /// Error: the PDF has a password.
  ///
  /// In en, this message translates to:
  /// **'This PDF is protected by a password, so its text cannot be read.'**
  String get ocrErrorPassword;

  /// Error: the file could not be opened.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get ocrErrorUnreadable;

  /// Message when the text screen cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'The text could not be opened.'**
  String get ocrErrorFiles;

  /// Tooltip of the button that opens the trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get filesOpenTrash;

  /// Title of the trash screen.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// Note on top of the trash: how long a deleted document waits.
  ///
  /// In en, this message translates to:
  /// **'Deleted documents stay here for {count, plural, =1{1 day} other{{count} days}}, then they are deleted for good.'**
  String trashNote(int count);

  /// Title when the trash is empty.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty'**
  String get trashEmptyTitle;

  /// Text when the trash is empty.
  ///
  /// In en, this message translates to:
  /// **'Documents you delete wait here for {count, plural, =1{1 day} other{{count} days}} before they are deleted for good.'**
  String trashEmptyMessage(int count);

  /// Action: bring a document back from the trash.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trashRestore;

  /// Action: delete a document for good.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get trashDeleteForever;

  /// Action and button: delete everything in the trash for good.
  ///
  /// In en, this message translates to:
  /// **'Empty the trash'**
  String get trashEmptyAction;

  /// Title of the question before deleting one document for good.
  ///
  /// In en, this message translates to:
  /// **'Delete for good?'**
  String get trashDeleteTitle;

  /// Text of the question before deleting one document for good.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its files will be deleted for good. This cannot be undone.'**
  String trashDeleteMessage(String name);

  /// Title of the question before emptying the trash.
  ///
  /// In en, this message translates to:
  /// **'Empty the trash?'**
  String get trashEmptyConfirmTitle;

  /// Text of the question before emptying the trash.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 document} other{{count} documents}} will be deleted for good. This cannot be undone.'**
  String trashEmptyConfirmMessage(int count);

  /// Message after bringing documents back from the trash.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Document restored} other{{count} documents restored}}'**
  String trashRestored(int count);

  /// Message after deleting documents for good.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing was deleted} =1{Deleted for good} other{{count} documents deleted for good}}'**
  String trashDeleted(int count);

  /// Message when some documents could not be deleted for good.
  ///
  /// In en, this message translates to:
  /// **'Some documents could not be deleted. They are still in the trash.'**
  String get trashPartial;

  /// How many days a document in the trash has left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Deleted today} =1{1 day left} other{{count} days left}}'**
  String trashDaysLeft(int count);

  /// Title of the list in which a document is chosen to read its text.
  ///
  /// In en, this message translates to:
  /// **'Choose a document to read'**
  String get ocrPickerTitle;

  /// Shown when no document of the library can be read for text.
  ///
  /// In en, this message translates to:
  /// **'There are no documents to read yet. Import a PDF or a picture, or scan a page.'**
  String get ocrPickerEmpty;

  /// Group of the Tools tab with the document assistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get toolsGroupAssistant;

  /// Row of the Tools tab that opens the document assistant.
  ///
  /// In en, this message translates to:
  /// **'Document Assistant'**
  String get toolsRowAssistant;

  /// Title of the document assistant screen.
  ///
  /// In en, this message translates to:
  /// **'Document Assistant'**
  String get assistantTitle;

  /// Heading of the assistant before a document is chosen.
  ///
  /// In en, this message translates to:
  /// **'Ask about a document'**
  String get assistantStartTitle;

  /// Explains what the assistant does.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF or a scan from your library. The assistant reads it, summarizes it, and answers your questions using only what the document says.'**
  String get assistantStartMessage;

  /// Button that opens the list of documents.
  ///
  /// In en, this message translates to:
  /// **'Choose a document'**
  String get assistantChooseDocument;

  /// Says the assistant needs the internet and nothing else does.
  ///
  /// In en, this message translates to:
  /// **'The assistant needs an internet connection. Everything else in the app works without one.'**
  String get assistantOnlineNote;

  /// Title of the list of documents to ask about.
  ///
  /// In en, this message translates to:
  /// **'Which document?'**
  String get assistantPickerTitle;

  /// Shown when the library has nothing to ask about.
  ///
  /// In en, this message translates to:
  /// **'There is no document to ask about yet. Import or scan a PDF first.'**
  String get assistantPickerEmpty;

  /// Title of the question asked before a document is sent.
  ///
  /// In en, this message translates to:
  /// **'Send this document?'**
  String get assistantConsentTitle;

  /// Says what is sent and where, before anything is sent.
  ///
  /// In en, this message translates to:
  /// **'The text of “{title}” will be sent over the internet to {name}, through the server {value}, to write the summary and answer your questions. Nothing is kept there. The rest of the app stays on your phone.'**
  String assistantConsentMessage(String title, String name, String value);

  /// Button that sends.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get assistantSend;

  /// Shown while the summary is being written.
  ///
  /// In en, this message translates to:
  /// **'Writing the summary…'**
  String get assistantWritingSummary;

  /// Heading of the summary card.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get assistantSummaryTitle;

  /// Warns that only the first pages of a long document were used.
  ///
  /// In en, this message translates to:
  /// **'The document is long, so only {pages, plural, =1{its first page was} other{its first {pages} pages were}} used.'**
  String assistantTruncated(int pages);

  /// Hint of the question field.
  ///
  /// In en, this message translates to:
  /// **'Ask about the document'**
  String get assistantComposerHint;

  /// Shown while the answer is being written.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get assistantThinking;

  /// Menu item: start the conversation again.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get assistantMenuNewChat;

  /// Menu item: choose another document.
  ///
  /// In en, this message translates to:
  /// **'Change document'**
  String get assistantMenuChangeDocument;

  /// Menu item: set the address of the assistant server.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get assistantMenuServer;

  /// Label of the server address field.
  ///
  /// In en, this message translates to:
  /// **'Address of the assistant server'**
  String get assistantServerLabel;

  /// Shown when the typed server address is refused.
  ///
  /// In en, this message translates to:
  /// **'Enter the secure address of the server, starting with https://.'**
  String get assistantServerInvalid;

  /// Status line: the service answers.
  ///
  /// In en, this message translates to:
  /// **'Connected to the assistant server.'**
  String get assistantServerOk;

  /// Status line: the service cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'The assistant server cannot be reached. Check the internet and the server address.'**
  String get assistantServerDown;

  /// Status line: the service has no key.
  ///
  /// In en, this message translates to:
  /// **'The assistant server has no {name} key yet.'**
  String assistantServerNoKey(String name);

  /// Error: the PDF needs a password.
  ///
  /// In en, this message translates to:
  /// **'This PDF is protected by a password, so it cannot be read here.'**
  String get assistantErrorPassword;

  /// Error: the document cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'This document could not be opened.'**
  String get assistantErrorUnreadable;

  /// Error: no text in the document.
  ///
  /// In en, this message translates to:
  /// **'No text was found in this document.'**
  String get assistantErrorNoText;

  /// Error: reading the pages failed.
  ///
  /// In en, this message translates to:
  /// **'Reading the document failed. Try again.'**
  String get assistantErrorReading;

  /// Error: the server address is missing or invalid.
  ///
  /// In en, this message translates to:
  /// **'The server address is missing or not valid. Set it from the menu.'**
  String get assistantErrorBadAddress;

  /// Error: no connection.
  ///
  /// In en, this message translates to:
  /// **'No connection to the assistant. Check the internet and the server address, then try again.'**
  String get assistantErrorNoConnection;

  /// Error: the answer took too long.
  ///
  /// In en, this message translates to:
  /// **'The assistant took too long to answer. Try again.'**
  String get assistantErrorTimeout;

  /// Error: the server has no key.
  ///
  /// In en, this message translates to:
  /// **'The assistant server has no {name} key yet.'**
  String assistantErrorNotConfigured(String name);

  /// Error: the service is busy or over its quota.
  ///
  /// In en, this message translates to:
  /// **'The service is busy right now. Wait a moment and try again.'**
  String get assistantErrorBusy;

  /// Error: the document is too large.
  ///
  /// In en, this message translates to:
  /// **'This document is too large for the assistant.'**
  String get assistantErrorTooLarge;

  /// Error: the service declined.
  ///
  /// In en, this message translates to:
  /// **'The service declined to answer about this content.'**
  String get assistantErrorBlocked;

  /// Error: no answer came back.
  ///
  /// In en, this message translates to:
  /// **'The assistant returned no answer. Try again.'**
  String get assistantErrorEmpty;

  /// Error: the server failed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong at the server. Try again.'**
  String get assistantErrorServer;

  /// Heading when the document is ready.
  ///
  /// In en, this message translates to:
  /// **'Your document is ready'**
  String get assistantReadyTitle;

  /// Tells how to open the chat.
  ///
  /// In en, this message translates to:
  /// **'Tap the robot or the button to read the summary and ask your questions.'**
  String get assistantReadyHint;

  /// Button that opens the chat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get assistantOpenChat;

  /// Name of the robot for a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Assistant robot'**
  String get assistantRobotLabel;

  /// Screen reader hint: the robot opens the chat.
  ///
  /// In en, this message translates to:
  /// **'Opens the chat'**
  String get assistantRobotHintChat;

  /// Screen reader hint: the robot chooses a document.
  ///
  /// In en, this message translates to:
  /// **'Chooses a document'**
  String get assistantRobotHintChoose;

  /// Status line of the chat: waiting for a question.
  ///
  /// In en, this message translates to:
  /// **'Ready for your questions'**
  String get assistantStatusReady;

  /// Status line of the chat: the answer is coming.
  ///
  /// In en, this message translates to:
  /// **'Answering…'**
  String get assistantStatusAnswering;

  /// The line of the assistant card on Home.
  ///
  /// In en, this message translates to:
  /// **'Summarize a document and ask it questions'**
  String get homeAssistantSubtitle;

  /// Error: the access code is missing or wrong.
  ///
  /// In en, this message translates to:
  /// **'The access code is missing or wrong. Enter it in Server address, from the menu.'**
  String get assistantErrorUnauthorized;

  /// Label of the access code field.
  ///
  /// In en, this message translates to:
  /// **'Access code'**
  String get assistantServerCodeLabel;

  /// Says which server was tried.
  ///
  /// In en, this message translates to:
  /// **'Server: {value}'**
  String assistantServerUsed(String value);

  /// Shown when the service takes long to answer (a free host waking up).
  ///
  /// In en, this message translates to:
  /// **'The server is waking up. This can take up to a minute…'**
  String get assistantServerWaking;

  /// Under the picture of the page on the first screen.
  ///
  /// In en, this message translates to:
  /// **'A PDF or scanned pages from your library'**
  String get assistantUploadHint;

  /// First step of the work: reading the document.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get assistantStepRead;

  /// Second step of the work: the service analyzes it.
  ///
  /// In en, this message translates to:
  /// **'Analyze'**
  String get assistantStepAnalyze;

  /// Last step of the work: the summary is ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get assistantStepReady;

  /// Heading of a lost connection.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get assistantProblemNetwork;

  /// Heading of a problem on the service.
  ///
  /// In en, this message translates to:
  /// **'Server problem'**
  String get assistantProblemService;

  /// Heading when the access code is missing or wrong.
  ///
  /// In en, this message translates to:
  /// **'Access needed'**
  String get assistantProblemAccess;

  /// Heading when the document cannot be used.
  ///
  /// In en, this message translates to:
  /// **'This document can\'t be used'**
  String get assistantProblemDocument;

  /// Copies a text.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get assistantActionCopy;

  /// Shown for a moment after a text was copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get assistantActionCopied;

  /// Read out while the assistant writes an answer.
  ///
  /// In en, this message translates to:
  /// **'The assistant is writing'**
  String get assistantTypingLabel;

  /// Heading of the chat before the first question.
  ///
  /// In en, this message translates to:
  /// **'Ask anything about this document'**
  String get assistantEmptyTitle;

  /// Under the heading of the empty chat.
  ///
  /// In en, this message translates to:
  /// **'Tap an idea, or write your own question below.'**
  String get assistantEmptyHint;

  /// A question to try.
  ///
  /// In en, this message translates to:
  /// **'What are the key points?'**
  String get assistantExample1;

  /// A question to try.
  ///
  /// In en, this message translates to:
  /// **'Are there any dates or deadlines?'**
  String get assistantExample2;

  /// A question to try.
  ///
  /// In en, this message translates to:
  /// **'Who is mentioned in it?'**
  String get assistantExample3;

  /// The two ways to see the text of a page: organised, or as the engine read it.
  ///
  /// In en, this message translates to:
  /// **'Text view'**
  String get ocrViewLabel;

  /// A choice: the page with its headings, lists and tables told apart.
  ///
  /// In en, this message translates to:
  /// **'Organised'**
  String get ocrViewOrganised;

  /// A choice: the text exactly as the engine read it.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get ocrViewOriginal;

  /// Menu item and button: correct the text of the page by hand.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get ocrEditPage;

  /// Title of the screen where the text of a page is corrected.
  ///
  /// In en, this message translates to:
  /// **'Edit page {number}'**
  String ocrEditTitle(int number);

  /// Label of the field with the text being corrected.
  ///
  /// In en, this message translates to:
  /// **'The text of the page'**
  String get ocrEditHint;

  /// Reassurance under the edit field: the original is not lost.
  ///
  /// In en, this message translates to:
  /// **'The text as the engine read it is kept: switch to Original to see it.'**
  String get ocrEditNote;

  /// Shown after the corrected text was saved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get ocrEditSaved;

  /// Shown after the correction was removed.
  ///
  /// In en, this message translates to:
  /// **'Organised text restored'**
  String get ocrEditRestored;

  /// Button and menu item: throw away the correction and show the organised text again.
  ///
  /// In en, this message translates to:
  /// **'Restore organised text'**
  String get ocrEditReset;

  /// Title of the question asked before a document with corrected pages is read again.
  ///
  /// In en, this message translates to:
  /// **'Replace your corrections?'**
  String get ocrReadAgainEditedTitle;

  /// What happens when a document with corrected pages is read again.
  ///
  /// In en, this message translates to:
  /// **'The pages you corrected will be read again, and your corrections will be lost.'**
  String get ocrReadAgainEditedMessage;

  /// Small tag on a page whose text was corrected by hand.
  ///
  /// In en, this message translates to:
  /// **'Edited by you'**
  String get ocrEdited;

  /// Menu item: send the text as the engine read it, as a text file.
  ///
  /// In en, this message translates to:
  /// **'Share the original text'**
  String get ocrShareOriginal;

  /// A note on a page that has no layout (read before it was kept).
  ///
  /// In en, this message translates to:
  /// **'This page was read before the organised view existed, so it is shown as plain paragraphs. Read the document again to organise it.'**
  String get ocrNoLayoutNote;

  /// Name of the line at the top of a page that repeats from page to page.
  ///
  /// In en, this message translates to:
  /// **'Page header'**
  String get ocrHeaderLabel;

  /// Name of the line at the bottom of a page.
  ///
  /// In en, this message translates to:
  /// **'Page footer'**
  String get ocrFooterLabel;

  /// Name of the number printed on a page.
  ///
  /// In en, this message translates to:
  /// **'Page number'**
  String get ocrPageNumberLabel;

  /// Name of a table in the organised text, for a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get ocrTableLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

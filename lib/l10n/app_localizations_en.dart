// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Snappaper';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDone => 'Done';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonRedo => 'Redo';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonClose => 'Close';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonBack => 'Back';

  @override
  String get commonNext => 'Next';

  @override
  String get commonSkip => 'Skip';

  @override
  String get commonTryAgain => 'Try again';

  @override
  String get commonMoreOptions => 'More options';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonWorking => 'Working…';

  @override
  String get commonSaving => 'Saving…';

  @override
  String get commonPreparing => 'Preparing…';

  @override
  String get commonApplying => 'Applying…';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonShare => 'Share';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonNew => 'New';

  @override
  String get commonKeepEditing => 'Keep editing';

  @override
  String get commonDiscard => 'Discard';

  @override
  String get commonDiscardChangesTitle => 'Discard changes?';

  @override
  String get commonDiscardChangesMessage =>
      'Your changes have not been applied.';

  @override
  String get commonDiscardUnsavedMessage => 'Your changes have not been saved.';

  @override
  String get commonCopiedToClipboard => 'Copied to clipboard';

  @override
  String get commonSelectAll => 'Select all';

  @override
  String get commonDeselectAll => 'Deselect all';

  @override
  String commonSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String commonPageIndexOfTotal(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String commonPageNumber(int number) {
    return 'Page $number';
  }

  @override
  String commonWasPageNumber(int number) {
    return 'was page $number';
  }

  @override
  String commonActiveLabel(String label) {
    return '$label, active';
  }

  @override
  String get commonPreviousPage => 'Previous page';

  @override
  String get commonNextPage => 'Next page';

  @override
  String get commonCompare => 'Compare';

  @override
  String get commonCompareOriginal => 'Compare with original';

  @override
  String get commonReview => 'Review';

  @override
  String get commonAll => 'All';

  @override
  String get commonPages => 'Pages';

  @override
  String commonOfTotal(int selected, int total) {
    return '$selected of $total';
  }

  @override
  String get commonScan => 'Scan';

  @override
  String get commonGallery => 'Gallery';

  @override
  String get commonAuto => 'Auto';

  @override
  String get commonCrop => 'Crop';

  @override
  String get commonFilter => 'Filter';

  @override
  String get commonAdjust => 'Adjust';

  @override
  String get commonRetake => 'Retake';

  @override
  String get commonRotateLeft => 'Rotate left';

  @override
  String get commonRotateRight => 'Rotate right';

  @override
  String get commonRename => 'Rename';

  @override
  String get commonSearchHint => 'Search titles and scanned text';

  @override
  String get commonClearSearch => 'Clear search';

  @override
  String get commonSaveToDevice => 'Save to device';

  @override
  String get commonSaveInProgress => 'A save is already in progress.';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String resultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String dateToday(String time) {
    return 'Today, $time';
  }

  @override
  String dateYesterday(String time) {
    return 'Yesterday, $time';
  }

  @override
  String dateMonthDayTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String get errorSystem => 'a system error occurred';

  @override
  String get errorFileIo => 'the file could not be read or written';

  @override
  String get errorUnsupportedFormat => 'the file is not in a supported format';

  @override
  String get errorOutOfMemory => 'the device ran out of memory';

  @override
  String get errorTimeout => 'it took too long';

  @override
  String get errorUnexpected => 'Could not finish that. Try again.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String settingsLanguageSystemSummary(String language) {
    return 'System default ($language)';
  }

  @override
  String get languagePickerTitle => 'Language';

  @override
  String get languageSystemDefault => 'System default';

  @override
  String languageSystemSubtitle(String language) {
    return 'Matches your device ($language)';
  }

  @override
  String get languageNameEn => 'English';

  @override
  String get languageNameMs => 'Malay';

  @override
  String get languageNameTa => 'Tamil';

  @override
  String get languageNameZhHans => 'Simplified Chinese';

  @override
  String get languageNameZhHant => 'Traditional Chinese';

  @override
  String get settingsSectionCamera => 'Camera';

  @override
  String get settingsAutoCapture => 'Auto-capture';

  @override
  String get settingsCameraQuality => 'Camera quality';

  @override
  String get settingsQualityFast => 'Fast';

  @override
  String get settingsQualityHd => 'HD';

  @override
  String get settingsQualityMax => 'Max';

  @override
  String get settingsQualityFastName => 'Fast (1080p)';

  @override
  String get settingsQualityHdName => 'HD (4K)';

  @override
  String get settingsQualityMaxName => 'Maximum';

  @override
  String get settingsQualityFastDesc =>
      '1080p. The smoothest live outline; small print is a little softer.';

  @override
  String get settingsQualityHdDesc =>
      '4K. Sharp text on a full page with a smooth outline. Recommended.';

  @override
  String get settingsQualityMaxDesc =>
      'The camera\'s maximum. Sharpest for small or distant pages; the outline can lag on some phones.';

  @override
  String settingsQualityReducedNote(String chosen, String active) {
    return '$chosen ran slowly on this phone, so the camera is using $active. Pick $chosen again to retry.';
  }

  @override
  String get settingsAutoAdjustQuality => 'Auto-adjust quality';

  @override
  String get settingsAutoAdjustQualitySubtitle =>
      'Lowers the quality if this phone can\'t keep up';

  @override
  String get settingsSectionMore => 'More';

  @override
  String get settingsHomeWidgets => 'Home screen widgets';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsDeveloperOptions => 'Developer options';

  @override
  String get settingsSectionYourData => 'Your data';

  @override
  String get settingsDeleteAllData => 'Delete all my data';

  @override
  String get settingsDeleteAllDataTitle => 'Delete all my data?';

  @override
  String get settingsDeleteAllDataMessage =>
      'This removes every document, signature and setting from this device, including your acceptance of the Terms and Privacy Policy. It cannot be undone, and there is no backup.';

  @override
  String get settingsDeleteAllDataConfirm => 'Delete everything';

  @override
  String get settingsDeletingAllData => 'Deleting all data…';

  @override
  String get settingsDeleteAllDataError =>
      'Some data could not be removed. Please try again.';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersion(String version, String build) {
    return 'Version $version+$build';
  }

  @override
  String get aboutVersionUnavailable => 'Version unavailable';

  @override
  String get aboutTaglineTitle => 'Your pocket scanner';

  @override
  String get aboutTaglineBody =>
      'Photos of paper become clean, flat PDF pages.';

  @override
  String get aboutSectionFeatures => 'Features';

  @override
  String get aboutFeatureCropTitle => 'Auto-crop scanning';

  @override
  String get aboutFeatureCropDesc =>
      'Edges found and straightened, even on a pile or in shadow.';

  @override
  String get aboutFeatureFiltersTitle => 'Clean-up filters';

  @override
  String get aboutFeatureFiltersDesc =>
      'No shadow, black and white, grayscale.';

  @override
  String get aboutFeatureOcrTitle => 'Text recognition';

  @override
  String get aboutFeatureOcrDesc =>
      'Read the text on a page and send it to Word.';

  @override
  String get aboutFeaturePdfTitle => 'PDF, sign and share';

  @override
  String get aboutFeaturePdfDesc => 'Combine pages, sign and share.';

  @override
  String get aboutSectionLegal => 'Legal';

  @override
  String get aboutPrivacyPolicy => 'Privacy Policy';

  @override
  String get aboutTermsOfService => 'Terms of Service';

  @override
  String get aboutReplayIntro => 'Replay intro';

  @override
  String get aboutOpenSourceLicenses => 'Open-source licences';

  @override
  String get aboutDevOffSnack => 'Developer options turned off.';

  @override
  String get aboutDevOnSnack =>
      'Developer options turned on. Find them in Settings.';

  @override
  String get aboutDevEnableTitle => 'Turn on developer options?';

  @override
  String get aboutDevEnableBody =>
      'These options are for testing the scanner. Changing them can make scanning slower or less accurate. You can turn them off again at any time.';

  @override
  String get aboutDevEnableConfirm => 'Turn on';

  @override
  String get consentSaveError =>
      'Could not save your choice. Please try again.';

  @override
  String get consentTitleReconsent => 'We updated our terms';

  @override
  String get consentTitleFirst => 'Before you start';

  @override
  String consentIntroReconsent(String appName) {
    return 'Please review the updated documents to keep using $appName.';
  }

  @override
  String consentIntroFirst(String appName) {
    return '$appName scans and stores your documents on this phone. Here is what that means:';
  }

  @override
  String get consentPointLocal =>
      'Your scans stay on this device. They are not uploaded anywhere.';

  @override
  String get consentPointNoTracking =>
      'No accounts, ads, analytics or tracking.';

  @override
  String get consentPointNoBackup =>
      'There is no backup. Export or share copies of anything you need to keep.';

  @override
  String get consentAgreePrefix => 'I agree to the ';

  @override
  String get consentAgreeMiddle => ' and ';

  @override
  String get consentAgreeSuffix => '.';

  @override
  String get consentAgeConfirm => 'I am 13 or older.';

  @override
  String get consentContinue => 'Agree and continue';

  @override
  String get consentDeclineNote => 'If you do not agree, please close the app.';

  @override
  String get onboardingSlide1Title => 'Scan a page in seconds';

  @override
  String onboardingSlide1Body(String appName) {
    return '$appName finds the edges of a page in the camera view and straightens it for you.';
  }

  @override
  String get onboardingSlide2Title => 'Clean it up, then share';

  @override
  String get onboardingSlide2Body =>
      'Adjust the page, read its text, sign it, and export it as a PDF when you are ready.';

  @override
  String get onboardingSlide3Title => 'Your scans stay with you';

  @override
  String get onboardingSlide3Point1 =>
      'Your scans are stored on this device. The app has no server to upload them to.';

  @override
  String get onboardingSlide3Point2 =>
      'The camera is used when you scan, and your photo library only when you pick or save a photo.';

  @override
  String get onboardingSlide3Point3 =>
      'A file leaves the app only when you share, export or save it.';

  @override
  String get onboardingConsentAccepted =>
      'You accepted the Terms of Service and Privacy Policy.';

  @override
  String onboardingConsentAcceptedAt(String date) {
    return 'You accepted the Terms of Service and Privacy Policy ($date).';
  }

  @override
  String get onboardingConsentNotAccepted =>
      'You have not accepted the current Terms of Service and Privacy Policy.';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String get onboardingSampleBadge => 'SAMPLE';

  @override
  String get onboardingScanPreviewLabel =>
      'Sample: a page outlined by the scanner';

  @override
  String get onboardingLibraryPreviewLabel =>
      'Sample: a document in the library with PDF and share actions';

  @override
  String get onboardingSampleDocument => 'Sample document';

  @override
  String legalLastUpdated(String date) {
    return 'Last Updated: $date';
  }

  @override
  String get legalCopyTooltip => 'Copy text';

  @override
  String get legalEmailTooltip => 'Email the developer';

  @override
  String legalNoEmailApp(String email) {
    return 'No email app found. Address copied: $email';
  }

  @override
  String get licensesTitle => 'Open-source licences';

  @override
  String get licensesLoadError => 'Could not load open-source licences.';

  @override
  String get licensesOtherGroup => 'Other';

  @override
  String get homeDocumentsTitle => 'Documents';

  @override
  String get homeNoDocsToSearch => 'There are no documents to search yet.';

  @override
  String get homeDocUnavailable => 'That document is no longer available.';

  @override
  String get homeNeedTwoToMerge => 'You need at least two documents to merge.';

  @override
  String get homeMergeDocuments => 'Merge documents';

  @override
  String get homeUpdateFavFailed => 'Could not update favorites';

  @override
  String get homeLoadError => 'Could not load your documents';

  @override
  String get homeCancelSelection => 'Cancel selection';

  @override
  String get homeSharePdfs => 'Share PDFs';

  @override
  String get homeMergeTooltip => 'Merge into one document';

  @override
  String get homeListView => 'List view';

  @override
  String get homeGridView => 'Grid view';

  @override
  String get homeSortTooltip => 'Sort';

  @override
  String get homeSortByHeader => 'Sort by';

  @override
  String get sortNewest => 'Newest first';

  @override
  String get sortOldest => 'Oldest first';

  @override
  String get sortNameAsc => 'Name (A–Z)';

  @override
  String get sortNameDesc => 'Name (Z–A)';

  @override
  String get sortMostPages => 'Most pages';

  @override
  String get sortFewestPages => 'Fewest pages';

  @override
  String homeFilterAll(int count) {
    return 'All ($count)';
  }

  @override
  String homeFilterFavorites(int count) {
    return 'Favorites ($count)';
  }

  @override
  String get homeFavAdd => 'Add to favorites';

  @override
  String get homeFavRemove => 'Remove from favorites';

  @override
  String get homeBadgeText => 'Text';

  @override
  String homeEnhancingBadge(int ready, int total) {
    return 'Enhancing $ready/$total';
  }

  @override
  String get homeFoundInText => 'Found in scanned text';

  @override
  String get homeEmptyTitle => 'Scan your first document';

  @override
  String get homeEmptySubtitle =>
      'Scan a page or import photos to get started.';

  @override
  String get homeEmptyStartScan => 'Start scanning';

  @override
  String get homeEmptyImportGallery => 'Import from gallery';

  @override
  String get homeNoFavoritesTitle => 'No favorites yet';

  @override
  String get homeNoFavoritesBody =>
      'Tap the star on a document to pin it here.';

  @override
  String homeNoResultsFor(String query) {
    return 'No results for “$query”';
  }

  @override
  String get homeNoMatchesTitle => 'No matches';

  @override
  String get homeOnlyFavoritesSearched => 'Only your favorites were searched.';

  @override
  String get homeNoResultsBody =>
      'Check the spelling or try fewer words. Search also looks inside text you have extracted.';

  @override
  String get homeSearchAllDocs => 'Search all documents';

  @override
  String get homeLoadingDocs => 'Loading your documents';

  @override
  String homeDeleteDocTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count documents?',
      one: 'Delete document?',
    );
    return '$_temp0';
  }

  @override
  String homeDeleteDocMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They will be removed from this device. You can still undo right after.',
      one: 'It will be removed from this device. You can still undo right after.',
    );
    return '$_temp0';
  }

  @override
  String homeDeletedSingleSnack(String title) {
    return 'Deleted “$title”';
  }

  @override
  String homeDeletedMultiSnack(int count) {
    return 'Deleted $count documents';
  }

  @override
  String homeImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count files. Find them in the library.',
      one: 'Imported 1 file.',
    );
    return '$_temp0';
  }

  @override
  String homeImportFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String homeSaveScanFailed(String error) {
    return 'Could not save the scan: $error';
  }

  @override
  String homeOpeningPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Opening $count photos…',
      one: 'Opening 1 photo…',
    );
    return '$_temp0';
  }

  @override
  String homeOpenFilePickerFailed(String error) {
    return 'Could not open the file picker: $error';
  }

  @override
  String get homeFileTypeUnsupported => 'That file type is not supported.';

  @override
  String homeFileTypeAllowed(String extensions) {
    return 'Please choose a .$extensions file.';
  }

  @override
  String homeFileEmpty(String name) {
    return '“$name” is empty.';
  }

  @override
  String get homeFileTooLarge => 'This file is larger than 100 MB.';

  @override
  String homeCouldNotReadFile(String error) {
    return 'Could not read that file: $error';
  }

  @override
  String homeImportingFile(String name) {
    return 'Importing $name…';
  }

  @override
  String homeBusySingleDoc(String title) {
    return '“$title” is still being enhanced.';
  }

  @override
  String homeBusyMultiDocs(int count) {
    return '$count documents are still being enhanced.';
  }

  @override
  String get homePreparingPdf => 'Preparing PDF…';

  @override
  String homePreparePdfFailed(String error) {
    return 'Could not prepare the PDF ($error).';
  }

  @override
  String get homeNoPdfToShare => 'The selected documents have no PDF to share.';

  @override
  String homeShareFailed(String error) {
    return 'Could not share ($error).';
  }

  @override
  String homeMergeDialogTitle(int count) {
    return 'Merge $count documents?';
  }

  @override
  String get homeMergeDialogBody =>
      'Their pages are combined, in the order you selected them, into one new document and PDF. \"Replace originals\" deletes the original documents (you can undo right after).';

  @override
  String get homeMergeKeepOriginals => 'Keep originals';

  @override
  String get homeMergeReplaceOriginals => 'Replace originals';

  @override
  String get homeMergingOverlay => 'Merging documents…';

  @override
  String homeMergeFailed(String error) {
    return 'Merge failed: $error';
  }

  @override
  String get toolSectionScan => 'Scan';

  @override
  String get toolSectionImport => 'Import';

  @override
  String get toolSectionConvert => 'Convert';

  @override
  String get toolSectionEdit => 'Edit';

  @override
  String get toolSectionUtilities => 'Utilities';

  @override
  String get toolScanDocument => 'Scan document';

  @override
  String get toolIdCard => 'ID card';

  @override
  String get toolImportImages => 'Import images';

  @override
  String get toolImportFile => 'Import file';

  @override
  String get toolWordToPdf => 'Word to PDF';

  @override
  String get toolPowerpointToPdf => 'PowerPoint to PDF';

  @override
  String get toolExcelToPdf => 'Excel to PDF';

  @override
  String get toolTextToPdf => 'Text to PDF';

  @override
  String get toolPdfToWord => 'PDF to Word';

  @override
  String get toolPdfToExcel => 'PDF to Excel';

  @override
  String get toolPdfToText => 'PDF to text';

  @override
  String get toolPdfToImages => 'PDF to images';

  @override
  String get toolSearchDocuments => 'Search documents';

  @override
  String get toolMergeDocuments => 'Merge documents';

  @override
  String get toolSign => 'Sign';

  @override
  String get toolEraser => 'Eraser';

  @override
  String get toolRemoveInk => 'Remove ink';

  @override
  String get toolRemoveFingers => 'Remove fingers';

  @override
  String get toolCrop => 'Crop';

  @override
  String get toolFilter => 'Filter';

  @override
  String get toolAdjust => 'Adjust';

  @override
  String get toolEditText => 'Edit text';

  @override
  String get toolReorderPages => 'Reorder pages';

  @override
  String get toolManagePages => 'Manage pages';

  @override
  String get toolRename => 'Rename';

  @override
  String get toolsMoreTools => 'More tools';

  @override
  String get toolsQuickTools => 'Quick tools';

  @override
  String get toolsEditQuickTools => 'Edit Quick tools';

  @override
  String get toolsPreviewHeader => 'Preview';

  @override
  String toolsInQuickToolsHeader(int count, int max) {
    return 'In Quick tools ($count of $max)';
  }

  @override
  String get toolsOnlyMoreShown => 'Only More tools is shown.';

  @override
  String get toolsAddToQuickTools => 'Add to Quick tools';

  @override
  String get toolsQuickToolsFullNote =>
      'Quick tools is full. Remove one to add another.';

  @override
  String get toolsQuickToolsFullSnack =>
      'Quick tools is full. Remove one first.';

  @override
  String toolsAddedToQuick(String label) {
    return '$label added to Quick tools';
  }

  @override
  String toolsRemovedFromQuick(String label) {
    return '$label removed from Quick tools';
  }

  @override
  String toolsAddTooltip(String label) {
    return 'Add $label to Quick tools';
  }

  @override
  String toolsRemoveTooltip(String label) {
    return 'Remove $label from Quick tools';
  }

  @override
  String get chooseDocEmpty => 'No documents yet';

  @override
  String chooseDocEmptyMinPages(int minPages) {
    return 'No documents with $minPages or more pages';
  }

  @override
  String get chooseDocNoMatch => 'No matching documents';

  @override
  String chooseDocMergePosition(int position) {
    return 'Merge position $position';
  }

  @override
  String chooseDocMergeAction(int count) {
    return 'Merge $count documents';
  }

  @override
  String get chooseDocPickTwoOrMore => 'Pick two or more';

  @override
  String get chooseDocFromDevice => 'Choose file from device';

  @override
  String get widgetsScreenTitle => 'Home screen widgets';

  @override
  String get widgetQuickScan => 'Quick scan';

  @override
  String get widgetLibrary => 'Library';

  @override
  String get widgetRecentScans => 'Recent scans';

  @override
  String widgetPinFailed(String appName) {
    return 'Could not open the launcher prompt. Long-press your home screen, choose Widgets, then $appName.';
  }

  @override
  String get widgetOnHomeScreen => 'On your home screen';

  @override
  String get widgetAdded => 'Added';

  @override
  String get widgetConfirming => 'Confirming';

  @override
  String get widgetAddToHome => 'Add to home screen';

  @override
  String widgetIosNote(String appName) {
    return 'To add a widget, touch and hold your home screen, tap +, then choose $appName.';
  }

  @override
  String widgetAndroidNote(String appName) {
    return 'To add a widget, long-press your home screen, choose Widgets, then $appName.';
  }

  @override
  String get cameraAutoCapture => 'Auto-capture';

  @override
  String get cameraAutoOn => 'Auto-capture on';

  @override
  String get cameraAutoOff => 'Auto-capture off';

  @override
  String get cameraFlashTooltip => 'Flash';

  @override
  String get cameraOptionsTooltip => 'Camera options';

  @override
  String get cameraQualityMaxSubtitle => 'Sharpest, slower outline';

  @override
  String cameraReviewPagesSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Review $count captured pages',
      one: 'Review 1 captured page',
    );
    return '$_temp0';
  }

  @override
  String get cameraFinishingPages => 'Finishing your pages…';

  @override
  String get cameraTakePhoto => 'Take photo';

  @override
  String get cameraNoCameraFound => 'No camera was found on this device.';

  @override
  String cameraProblemDenied(String appName) {
    return 'Camera access is turned off for $appName. Allow it in Settings, then come back to scan.';
  }

  @override
  String get cameraProblemRestricted =>
      'Camera access is restricted on this device, for example by Screen Time or a work profile. Ask whoever manages the device to allow it.';

  @override
  String cameraProblemOpenFailed(String detail) {
    return 'Could not open the camera: $detail';
  }

  @override
  String get cameraOpenSettings => 'Open Settings';

  @override
  String cameraOpenSettingsFailed(String appName) {
    return 'Could not open Settings. Open it yourself and allow the camera for $appName.';
  }

  @override
  String get cameraSteppedDown1080 =>
      'Switched to 1080p so the outline stays smooth. Change it in the camera menu.';

  @override
  String get cameraSteppedDown4k =>
      'Switched to HD (4K) so the outline stays smooth. Change it in the camera menu.';

  @override
  String cameraCaptureFailed(String error) {
    return 'Could not take the photo: $error';
  }

  @override
  String get cameraDiscardTitle => 'Discard captured pages?';

  @override
  String cameraDiscardMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count pages you captured will be lost.',
      one: 'The page you captured will be lost.',
    );
    return '$_temp0';
  }

  @override
  String get cameraKeepScanning => 'Keep scanning';

  @override
  String cameraHintIdPlace(String side) {
    return '$side: place the card inside the frame';
  }

  @override
  String cameraHintIdUnclear(String side) {
    return '$side: edges unclear, tap to capture';
  }

  @override
  String cameraHintIdHold(String side) {
    return '$side: hold steady…';
  }

  @override
  String cameraHintIdDetectedAuto(String side) {
    return '$side: card detected, hold steady to auto-capture';
  }

  @override
  String cameraHintIdDetectedManual(String side) {
    return '$side: card detected, tap to capture';
  }

  @override
  String get cameraHintDetectorOff =>
      'Auto-detect is off: frame the page and tap the shutter';

  @override
  String get cameraHintNoEdges =>
      'No page edges found: try a plain, contrasting background';

  @override
  String get cameraHintLooking => 'Looking for the page…';

  @override
  String get cameraHintUnclear => 'Edges unclear: tap to capture';

  @override
  String get cameraHintHoldSteady => 'Hold steady…';

  @override
  String get cameraHintFoundAuto => 'Page found: hold steady to auto-capture';

  @override
  String get cameraHintFoundManual => 'Page found: tap to capture';

  @override
  String get shotReviewPageRemoved => 'Page removed';

  @override
  String get shotReviewEmpty => 'No pages yet';

  @override
  String get shotReviewNotCropped => 'Not cropped';

  @override
  String shotReviewDeletePage(int number) {
    return 'Delete page $number';
  }

  @override
  String get cropDiscardMessage =>
      'The crop you just adjusted will not be applied.';

  @override
  String get cropLoadError => 'Could not load this image for cropping.';

  @override
  String get cropAutoDetect => 'Auto detect';

  @override
  String get cropFullImage => 'Full image';

  @override
  String get cropOutlineCheck =>
      'Check the outline. Drag the corners onto the page edge.';

  @override
  String get cropOutlineNotFound =>
      'No page found. Drag the corners onto the page edge.';

  @override
  String get filterOriginal => 'Original';

  @override
  String get filterNoShadow => 'No shadow';

  @override
  String get filterBwShort => 'B&W';

  @override
  String get filterBw => 'Black & white';

  @override
  String get filterGrayscale => 'Grayscale';

  @override
  String get filterCustom => 'Custom';

  @override
  String get adjustBrightness => 'Brightness';

  @override
  String get adjustBrightnessDesc => 'Lighter or darker overall.';

  @override
  String get adjustContrast => 'Contrast';

  @override
  String get adjustContrastDesc => 'Separates text from the paper.';

  @override
  String get adjustSharpness => 'Sharpness';

  @override
  String get adjustSharpnessDesc => 'Crisper text and line edges.';

  @override
  String get adjustShadows => 'Shadows';

  @override
  String get adjustShadowsDesc =>
      'Evens out shadows and uneven lighting across the page.';

  @override
  String get adjustGlare => 'Glare';

  @override
  String get adjustGlareDesc =>
      'Brings back text washed out by a bright reflection.';

  @override
  String get adjustShowThrough => 'Show-through';

  @override
  String get adjustShowThroughDesc =>
      'Hides the text printed on the other side of thin paper.';

  @override
  String adjustResetToolTooltip(String tool) {
    return 'Reset $tool';
  }

  @override
  String filterSignedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count chosen pages are signed. Changing their filter removes the signatures.',
      one: 'One chosen page is signed. Changing its filter removes the signature.',
    );
    return '$_temp0';
  }

  @override
  String get pageSelectTitle => 'Select pages';

  @override
  String get pageSelectApplyTitle => 'Apply to pages';

  @override
  String get enhanceNotInChosen => 'Not in the chosen pages';

  @override
  String get enhancePagesToApply => 'Pages to apply';

  @override
  String enhanceOpenPageFailed(String error) {
    return 'Could not open this page: $error';
  }

  @override
  String get eraserClearTitle => 'Clear all erasing?';

  @override
  String get eraserClearBody =>
      'Everything you have erased so far will be undone.';

  @override
  String get eraserClearAll => 'Clear all';

  @override
  String get eraserLookingFingers => 'Looking for fingers…';

  @override
  String eraserRemovedFingers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count fingers',
      one: 'Removed 1 finger',
    );
    return '$_temp0';
  }

  @override
  String get eraserNoFingersBorders =>
      'No fingers found along the page borders';

  @override
  String get eraserNoFingersDetected => 'No fingers detected on page borders';

  @override
  String eraserRemoveFingersFailed(String error) {
    return 'Could not remove fingers: $error';
  }

  @override
  String get eraserRemovingPen => 'Removing pen…';

  @override
  String get eraserNoPenUnderBrush =>
      'No pen found under the brush. Brush right over the writing.';

  @override
  String eraserRemovePenFailed(String error) {
    return 'Could not remove pen: $error';
  }

  @override
  String eraserSaveFailed(String error) {
    return 'Could not save: $error';
  }

  @override
  String get eraserPanOnTooltip => 'Move and zoom is on. Tap to draw again';

  @override
  String get eraserPanOffTooltip => 'Move and zoom the page';

  @override
  String get eraserBrushSize => 'Brush size';

  @override
  String eraserBrushPx(int px) {
    return '$px px';
  }

  @override
  String eraserBrushSemantics(int px) {
    return 'Brush size $px pixels';
  }

  @override
  String get eraserPenHint =>
      'Paint over the writing, then tap Remove pen. Table lines and print outside the brush stay.';

  @override
  String get eraserPenOnly => 'Pen only';

  @override
  String get eraserRemovePen => 'Remove pen';

  @override
  String get eraserMatchPaper => 'Match paper';

  @override
  String get eraserPureWhite => 'Pure white';

  @override
  String get eraserHintPan => 'Drag to move · pinch to zoom';

  @override
  String get eraserHintDraw => 'Draw over what you want to erase';

  @override
  String docNeedsMinPages(int count) {
    return 'This document needs at least $count pages.';
  }

  @override
  String get docNoPages => 'This document has no pages.';

  @override
  String get docStillPreparing =>
      'Pages are still being prepared. Try again in a moment.';

  @override
  String get docOpenPdf => 'Open PDF';

  @override
  String docOpenPdfFailed(String message) {
    return 'Could not open PDF: $message';
  }

  @override
  String get docNoPdfAvailable => 'No PDF file available for this document.';

  @override
  String get docBuildPdfFailed => 'Could not build the PDF';

  @override
  String get docReorderMinPages => 'Reordering needs at least 2 pages.';

  @override
  String get docManageMinPages => 'Managing pages needs at least 2 pages.';

  @override
  String get docAddPages => 'Add pages';

  @override
  String get docScanMorePages => 'Scan more pages';

  @override
  String docAddPagesFailed(String error) {
    return 'Could not add pages: $error';
  }

  @override
  String get docAddPagesFailedPrefix => 'Could not add pages';

  @override
  String docFilteringPage(int current, int total) {
    return 'Filtering page $current of $total…';
  }

  @override
  String get docAddingPages => 'Adding pages…';

  @override
  String docAddedPagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count pages',
      one: 'Added 1 page',
    );
    return '$_temp0';
  }

  @override
  String get docDeletingPage => 'Deleting page…';

  @override
  String docDeletePageFailed(String error) {
    return 'Could not delete page: $error';
  }

  @override
  String docPageDeletedSingle(int number) {
    return 'Page $number deleted';
  }

  @override
  String docPagesDeletedMulti(int count) {
    return '$count pages deleted';
  }

  @override
  String get docUndoDeleteChanged =>
      'Document changed; could not undo page delete.';

  @override
  String docRestorePageFailed(String error) {
    return 'Could not restore page: $error';
  }

  @override
  String docRenameFailed(String error) {
    return 'Could not rename: $error';
  }

  @override
  String get docDeleteOnlyPageTitle => 'Delete the only page?';

  @override
  String get docDeleteOnlyPageMsg =>
      'This is the only page, so the whole document will be deleted. You can still undo right after.';

  @override
  String get docDeleteDocumentTitle => 'Delete document?';

  @override
  String get docDeleteDocumentMsg =>
      'The document and its PDF will be removed from this device. You can still undo right after.';

  @override
  String docEnhancingSubtitle(int ready, int total) {
    return 'Enhancing $ready of $total pages';
  }

  @override
  String get docEnhancingSemantics => 'Enhancing pages';

  @override
  String get docEnhancingPill => 'Enhancing…';

  @override
  String get docRemoveSignature => 'Remove signature';

  @override
  String get docDeleteThisPage => 'Delete this page';

  @override
  String get docDeleteDocument => 'Delete document';

  @override
  String get docToolbarAdd => 'Add';

  @override
  String get docToolbarToWord => 'To Word';

  @override
  String get docEditTabImages => 'Images';

  @override
  String get docEditTabMarkup => 'Markup';

  @override
  String get docEditTabPage => 'Page';

  @override
  String get docEditRemoveSign => 'Remove signature';

  @override
  String get docEditReorder => 'Reorder';

  @override
  String get docEditManage => 'Manage';

  @override
  String get docEditDeletePage => 'Delete page';

  @override
  String get docReorderHintSnack => 'Add a second page to reorder pages.';

  @override
  String get docManageHintSnack => 'Add a second page to manage pages.';

  @override
  String get docNoImagesFound => 'No images found';

  @override
  String get docLoadingPage => 'Loading page';

  @override
  String get docRenameTitle => 'Rename document';

  @override
  String get docRenameFieldLabel => 'Document name';

  @override
  String get docCropConfirmTitle => 'Crop this page?';

  @override
  String get docCropConfirmSignature =>
      'Cropping rebuilds the page from the original photo, so its signature will be removed.';

  @override
  String get docCropConfirmRetouched =>
      'Cropping rebuilds the page from the original photo, so its erased or cleaned areas will be removed.';

  @override
  String get docCropConfirmFilter =>
      'Cropping rebuilds the page from the original photo, so its filter adjustments will be removed.';

  @override
  String get docCropAnyway => 'Crop anyway';

  @override
  String get docCroppingBusy => 'Cropping…';

  @override
  String get docCropFailedPrefix => 'Could not crop';

  @override
  String get docFilterNeedsOriginal =>
      'Filters need the original photo, which this document does not have. Use Adjust instead.';

  @override
  String get docDiscardEditsTitle => 'Discard page edits?';

  @override
  String docDiscardEditsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'This rebuilds the pages from their originals, which removes the signatures or erased areas on $count of them.',
      one: 'This rebuilds a page from its original, which removes its signature or erased areas.',
    );
    return '$_temp0';
  }

  @override
  String get docApplyAnyway => 'Apply anyway';

  @override
  String docApplyingPage(int current, int total) {
    return 'Applying to page $current of $total…';
  }

  @override
  String get docFilterFailedPrefix => 'Could not apply the filter';

  @override
  String get docAdjustFailedPrefix => 'Could not apply the changes';

  @override
  String get docAddingSigBusy => 'Adding signature…';

  @override
  String get docAddSigFailedPrefix => 'Could not add the signature';

  @override
  String docSigAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count signatures added',
      one: 'Signature added',
    );
    return '$_temp0';
  }

  @override
  String get docRemoveSigTitle => 'Remove signatures?';

  @override
  String docRemoveSigRetouched(int number) {
    return 'Every signature on page $number will be removed. Areas you erased or cleaned on this page will also come back.';
  }

  @override
  String docRemoveSigPlain(int number) {
    return 'Every signature on page $number will be removed. The rest of the page stays as it is.';
  }

  @override
  String get docRemovingSigBusy => 'Removing signature…';

  @override
  String get docRemoveSigFailedPrefix => 'Could not remove the signature';

  @override
  String get docUndoPageChanged =>
      'The page has changed since, so this cannot be undone.';

  @override
  String get docEditUndone => 'Edit undone';

  @override
  String docUndoFailed(String error) {
    return 'Could not undo: $error';
  }

  @override
  String get docApplyingEraserBusy => 'Applying eraser…';

  @override
  String get docApplyEraserFailedPrefix => 'Could not apply eraser';

  @override
  String get docPageErased => 'Page erased';

  @override
  String get docScanningFingersBusy => 'Scanning for fingers on borders…';

  @override
  String docFingerRemovedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fingers removed',
      one: 'Finger removed',
    );
    return '$_temp0';
  }

  @override
  String get docKeptPageAsWas => 'Kept the page as it was';

  @override
  String get docRemovingFingersBusy => 'Removing fingers…';

  @override
  String get docRemoveFingersFailedPrefix => 'Could not remove fingers';

  @override
  String get docRemovingInkBusy => 'Removing ink…';

  @override
  String get docNoColoredInk => 'No coloured ink found on this page';

  @override
  String get docNoDarkInk => 'No dark ink found on this page';

  @override
  String get docInkRemoved => 'Ink removed';

  @override
  String get docRemoveInkFailedPrefix => 'Could not remove ink';

  @override
  String docRemoveInkFailed(String error) {
    return 'Could not remove ink: $error';
  }

  @override
  String get inkSheetBrushTitle => 'Brush over the writing';

  @override
  String get inkSheetBrushDesc =>
      'Pen or pencil under the brush only; print stays.';

  @override
  String get inkSheetColorTitle => 'Coloured pen, automatic';

  @override
  String get inkSheetColorDesc =>
      'Blue, red, green or purple ink on the whole page.';

  @override
  String get inkSheetDarkTitle => 'All dark ink, automatic';

  @override
  String get inkSheetDarkDesc =>
      'Every dark mark on the page, print included. Notebook pages only.';

  @override
  String get shareSaveToGallery => 'Save to gallery';

  @override
  String shareSavedFile(String name) {
    return 'Saved $name';
  }

  @override
  String shareSaveFailed(String error) {
    return 'Could not save the file ($error). Try Share instead.';
  }

  @override
  String shareFileFailed(String error) {
    return 'Could not share the file ($error).';
  }

  @override
  String get sharePdfLabel => 'PDF';

  @override
  String get sharePdfPrepareRetry =>
      'Could not prepare the PDF. Please try again.';

  @override
  String get shareImagesLabel => 'Images';

  @override
  String get sharePhotoPermission =>
      'Allow photo access to save pages to the gallery.';

  @override
  String shareSavedToGallery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saved $count pages to gallery',
      one: 'Saved to gallery',
    );
    return '$_temp0';
  }

  @override
  String shareGalleryFailed(String error) {
    return 'Could not save to the gallery: $error';
  }

  @override
  String sharePicturesFailed(String error) {
    return 'Could not share the pictures ($error).';
  }

  @override
  String sharePrepareImagesFailed(String error) {
    return 'Could not prepare the images: $error';
  }

  @override
  String get shareWordDoc => 'Word document';

  @override
  String get shareWordPictures => 'Word document (pictures)';

  @override
  String get shareExcelTable => 'Excel table';

  @override
  String get shareTextFile => 'Text file';

  @override
  String shareReadingPage(int page, int total) {
    return 'Reading page $page of $total…';
  }

  @override
  String shareExportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get shareConvertToHeader => 'Convert to';

  @override
  String get shareWordEditableRow => 'Word, editable text (.docx)';

  @override
  String get shareWordPicturesRow => 'Word, page pictures (.docx)';

  @override
  String get shareExcelRow => 'Excel table (.xlsx), beta';

  @override
  String get shareTextRow => 'Text file (.txt)';

  @override
  String get ocrLangLatin => 'English / Latin';

  @override
  String ocrJoinPageHeader(int number) {
    return '— Page $number —';
  }

  @override
  String get ocrTitle => 'Extracted text';

  @override
  String get ocrRescanTooltip => 'Scan text again';

  @override
  String get ocrDiscardTitle => 'Discard your edits?';

  @override
  String get ocrDiscardBody =>
      'Scanning again replaces the text you edited on this screen.';

  @override
  String get ocrScanAgain => 'Scan again';

  @override
  String ocrFailed(String error) {
    return 'Text recognition failed. $error';
  }

  @override
  String get ocrSaveFailed => 'Could not save the text. Please try again.';

  @override
  String get ocrTextCopied => 'Text copied';

  @override
  String get ocrNoTextToShare => 'There is no text to share';

  @override
  String get ocrShareFailed => 'Could not share the text';

  @override
  String get ocrShareTextButton => 'Share text';

  @override
  String get ocrReadingText => 'Reading text…';

  @override
  String get ocrReadingDeviceNote =>
      'Done on your device, nothing is uploaded.';

  @override
  String get ocrReadingSemantics => 'Reading text';

  @override
  String get ocrCouldNotRead => 'Could not read text';

  @override
  String get ocrNoTextFound => 'No text found';

  @override
  String get ocrNoTextHint =>
      'Try the Black & white filter or a sharper, better-lit scan. If the page is in Chinese, switch the language above. Handwriting is not supported.';

  @override
  String ocrStats(int words, int chars) {
    String _temp0 = intl.Intl.pluralLogic(
      words,
      locale: localeName,
      other: '$words words',
      one: '1 word',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chars,
      locale: localeName,
      other: '$chars characters',
      one: '1 character',
    );
    return '$_temp0 · $_temp1 · tap to edit';
  }

  @override
  String get pageManagerTitle => 'Manage pages';

  @override
  String get pageManagerHint =>
      'Tap pages to select them, then split or delete.';

  @override
  String get pageManagerSplitToNew => 'Split to new';

  @override
  String get pageManagerSplitFailed => 'Split failed';

  @override
  String get pageManagerDeleteFailed => 'Delete failed';

  @override
  String pageManagerDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count pages?',
      one: 'Delete 1 page?',
    );
    return '$_temp0';
  }

  @override
  String get pageManagerCannotUndo => 'This cannot be undone.';

  @override
  String get pageReorderTitle => 'Reorder pages';

  @override
  String get pageReorderHint => 'Press and drag a page to move it.';

  @override
  String pageReorderSaveFailed(String error) {
    return 'Could not save order: $error';
  }

  @override
  String get pageReorderDiscardMsg => 'The new page order will not be saved.';

  @override
  String get idCardScreenTitle => 'ID card & passport';

  @override
  String get idCardScreenIntro =>
      'Scan each side and get both on one A4 page, at the real card size, ready to print or send as a PDF.';

  @override
  String get idTemplateIdCard => 'ID card';

  @override
  String get idTemplateDrivers => 'Driver\'s licence';

  @override
  String get idTemplatePassport => 'Passport';

  @override
  String get idTemplateBankCard => 'Bank card';

  @override
  String get idTemplateBusinessCard => 'Business card';

  @override
  String get idSideFront => 'Front';

  @override
  String get idSideBack => 'Back';

  @override
  String get idSidePhotoPage => 'Photo page';

  @override
  String idHintOneSide(int width, int height) {
    return '$width × $height mm · one side';
  }

  @override
  String idHintTwoSides(int width, int height) {
    return '$width × $height mm · front & back';
  }

  @override
  String get idCropAutoFailed =>
      'Couldn\'t crop a side automatically. Tap the picture to set the corners.';

  @override
  String idOnlyOneSideCaptured(int count) {
    return 'Only $count side captured. Scan the other below.';
  }

  @override
  String idOpenGalleryFailed(String error) {
    return 'Could not open the gallery: $error';
  }

  @override
  String get idEdgesNotFound =>
      'Couldn\'t find the card edges. Tap the picture to adjust the crop.';

  @override
  String idCropSideFailed(String error) {
    return 'Could not crop side: $error';
  }

  @override
  String idRotateFailed(String error) {
    return 'Could not rotate: $error';
  }

  @override
  String idCreatePageFailed(String error) {
    return 'Could not create the page: $error';
  }

  @override
  String idCroppingSide(String side) {
    return 'Cropping $side…';
  }

  @override
  String get idBuildingPage => 'Building your page…';

  @override
  String get idDiscardMessage => 'The sides you captured will be discarded.';

  @override
  String get idScanBothSides => 'Scan both sides in one go';

  @override
  String get idEnhanceColors => 'Enhance colours';

  @override
  String get idEnhanceColorsDesc => 'Removes shadows and glare';

  @override
  String get idPreviewLabel => 'Preview of the PDF page';

  @override
  String get idCreatePdf => 'Create PDF';

  @override
  String idCaptureMoreSides(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Capture $count more sides',
      one: 'Capture 1 more side',
    );
    return '$_temp0';
  }

  @override
  String get idPlaceCardPlaceholder => 'Place the card on a flat, dark surface';

  @override
  String get idTapToCrop => 'Tap to crop';

  @override
  String get idTurnUpsideDown => 'Turn upside down';

  @override
  String get watermarkTitle => 'Anti-theft watermark';

  @override
  String get watermarkSubtitleOn => 'Stamped across every card';

  @override
  String get watermarkSubtitleOff => 'Stops your ID copy being reused';

  @override
  String watermarkEditSemantics(String text) {
    return 'Edit watermark text: $text';
  }

  @override
  String get watermarkSheetTitle => 'Watermark text';

  @override
  String get watermarkSheetDesc =>
      'Say who the copy is for and why. A copy marked this way is much harder to reuse for anything else.';

  @override
  String get watermarkFieldLabel => 'Stamp text';

  @override
  String get watermarkAddDate => 'Add today’s date';

  @override
  String get watermarkApply => 'Apply watermark';

  @override
  String get sigDrawTitle => 'Draw signature';

  @override
  String get sigDrawHint =>
      'Sign inside the box with your finger or a stylus. You only do this once: it is saved on this phone for every page.';

  @override
  String get sigDrawingAreaSemantics => 'Signature drawing area';

  @override
  String get sigSignHere => '×  Sign here';

  @override
  String get sigInkLabel => 'Ink';

  @override
  String sigInkColorSemantics(String color) {
    return '$color ink';
  }

  @override
  String get sigInkBlack => 'Black';

  @override
  String get sigInkBlue => 'Blue';

  @override
  String get sigInkRed => 'Red';

  @override
  String get sigUndoStrokeTooltip => 'Undo last stroke';

  @override
  String get sigSaveButton => 'Save signature';

  @override
  String get sigDrawFirstSnack => 'Draw your whole signature first.';

  @override
  String sigSaveFailed(String error) {
    return 'Could not save the signature: $error';
  }

  @override
  String get sigDiscardDrawMsg => 'The signature you drew will not be saved.';

  @override
  String get sigMaxLimitSnack =>
      'You can keep up to 6 signatures. Delete one first.';

  @override
  String get sigDeleteTitle => 'Delete this signature?';

  @override
  String get sigDeleteBody =>
      'It is removed from this phone, and from this page if you placed it. Pages you already signed keep it.';

  @override
  String get sigPageTitle => 'Signature';

  @override
  String sigPageTitleCount(int count) {
    return 'Signatures ($count)';
  }

  @override
  String get sigDiscardPlacedMsg =>
      'The signatures you placed will not be added.';

  @override
  String get sigStraighten => 'Straighten';

  @override
  String get sigHintTapToEdit => 'Tap a signature to edit it';

  @override
  String get sigHintDragResize =>
      'Drag to move · pinch or use the corner dot to resize';

  @override
  String get sigSizeLabel => 'Size';

  @override
  String sigSizeSemantics(int percent) {
    return 'Signature size $percent percent of page width';
  }

  @override
  String get sigDeleteFromPageSemantics =>
      'Delete this signature from the page';

  @override
  String get sigResizeRotateSemantics => 'Resize and rotate signature';

  @override
  String get sigDrawNewSemantics => 'Draw a new signature';

  @override
  String get sigSavedSemantics => 'Saved signature';

  @override
  String get sigDeleteTooltip => 'Delete signature';

  @override
  String serviceDefaultScanTitle(String timestamp) {
    return 'Scan $timestamp';
  }

  @override
  String serviceDefaultMergedTitle(String timestamp) {
    return 'Merged $timestamp';
  }

  @override
  String serviceDefaultSplitTitle(String title) {
    return '$title (split)';
  }

  @override
  String get serviceStillProcessing =>
      'Pages are still being enhanced. Try again in a moment.';

  @override
  String get serviceDocNotFound => 'This document no longer exists.';

  @override
  String get servicePhotosUnreadable => 'The photos could not be read.';

  @override
  String get serviceNothingToAdd => 'Nothing to add to the document.';

  @override
  String get serviceNoOriginalsToFilter =>
      'This document has no original pages to re-filter.';

  @override
  String get serviceNoOriginalToRestore =>
      'This page has no original to restore.';

  @override
  String get serviceNoPagesCaptured => 'No pages were captured.';

  @override
  String get serviceNeedAtLeastOnePage => 'A document needs at least one page.';

  @override
  String get serviceNothingToMerge => 'Nothing to merge.';

  @override
  String get serviceSplitSelectionInvalid =>
      'Select some, but not all, pages to split.';

  @override
  String get serviceDeleteWholeDocInstead =>
      'Delete the whole document instead.';

  @override
  String get serviceBackupUnavailable => 'Backup is no longer available.';

  @override
  String get exportNoTextWord =>
      'No text was found. Try the Black & white filter, or use “Word (page pictures)”.';

  @override
  String get exportNoTextExcel => 'No table or text was found on these pages.';

  @override
  String get exportNoTextPlain => 'No text was found.';

  @override
  String exportExcelSheetName(int number) {
    return 'Page $number';
  }

  @override
  String get importFileNoData => 'This file has no data.';

  @override
  String get importEnhancingImage => 'Enhancing image…';

  @override
  String importOldOfficeUnsupported(String ext, String newExt) {
    return 'Old .$ext files cannot be opened here. Open it in its app and save it as .$newExt first.';
  }

  @override
  String importUnsupportedExt(String ext) {
    return '.$ext files are not supported yet.';
  }

  @override
  String get importFileEmpty => 'This file is empty.';

  @override
  String get importConvertingPdf => 'Converting to PDF…';

  @override
  String get importPdfNoPages => 'This PDF has no pages.';

  @override
  String importPdfTooManyPages(int count, int max) {
    return 'This PDF has $count pages; the limit is $max. Split it into smaller files first.';
  }

  @override
  String importReadingPdfPage(int current, int total) {
    return 'Reading page $current of $total…';
  }

  @override
  String importPdfPageFailed(int number) {
    return 'Could not read page $number of the PDF.';
  }

  @override
  String incomingOldOffice(String name, String ext, String newExt) {
    return '“$name” is an old .$ext file. Save it as .$newExt first, then open it again.';
  }

  @override
  String incomingUnsupportedType(String name, String appName) {
    return '“$name” is not a file type $appName can open.';
  }

  @override
  String get officeEmptySlide => '(no text on this slide)';

  @override
  String officePartOfTotal(String name, int part, int total) {
    return '$name (part $part of $total)';
  }

  @override
  String officeRowsTruncated(int max) {
    return '… rows after $max are not shown';
  }

  @override
  String officeDefaultSheetName(int number) {
    return 'Sheet $number';
  }

  @override
  String get officeFileTooLarge =>
      'This file is too large to convert on the device.';

  @override
  String get officePartDamaged =>
      'Part of this file is damaged or too large to read.';

  @override
  String officePackageEmpty(String kind) {
    return 'This $kind file is empty or damaged.';
  }

  @override
  String officePasswordProtected(String kind) {
    return 'This $kind file is password-protected or in an old format. Remove the password, or save it in the newer format, then try again.';
  }

  @override
  String officeInvalidFile(String kind) {
    return 'This is not a valid $kind file.';
  }

  @override
  String officeDamagedFile(String kind) {
    return 'This $kind file is damaged and cannot be read.';
  }

  @override
  String get officeNoSlides => 'No slides were found in this presentation.';

  @override
  String officeTooManySlides(int count, int max) {
    return 'This presentation has $count slides; the limit is $max.';
  }

  @override
  String get officeNoSlideText =>
      'No text was found on these slides. They may contain only pictures.';

  @override
  String get officeInvalidExcel => 'This is not a valid Excel file.';

  @override
  String get officeNoWorkbookData => 'No data was found in this workbook.';

  @override
  String privacyTitle(String appName) {
    return 'Privacy Policy for $appName';
  }

  @override
  String privacyIntro(String appName) {
    return '$appName (the \"app\") is a document scanner that works on your device. It is published by Neoh Kai Zhi, an individual developer based in Malaysia (\"we\", \"us\", or \"our\"). This Privacy Policy explains what the app does with your information. In short: there are no accounts, no ads, no analytics and no tracking, and the app has no servers that receive your documents.';
  }

  @override
  String get privacyS1Title => 'What Stays on Your Device';

  @override
  String privacyS1L1(String appName) {
    return '$appName keeps the following in its private app storage on your phone:';
  }

  @override
  String get privacyS1L2 =>
      '• The photos and pages you scan or import, including ID cards, contracts and anything else you choose to scan.';

  @override
  String get privacyS1L3 =>
      '• Text recognised from your pages (OCR) and the search index built from it.';

  @override
  String get privacyS1L4 => '• Signatures you draw.';

  @override
  String get privacyS1L5 =>
      '• Document titles, favourites and your settings, such as theme, camera options and sort order.';

  @override
  String get privacyS1L6 =>
      '• A record of which version of these documents you accepted, and when; that you confirmed you are 13 or older (only that yes, never your age or birthdate); and whether you finished the intro.';

  @override
  String get privacyS1L7 => 'We cannot see, receive or recover any of this.';

  @override
  String get privacyS2Title => 'Permissions';

  @override
  String get privacyS2L1 =>
      '• **Camera:** used only to scan documents. No audio is recorded.';

  @override
  String get privacyS2L2 =>
      '• **Photos and files:** used only when you import a photo or file, and to save a scan to your gallery when you ask the app to. On Android 9 and older, the app asks for storage write access only for that \"save to gallery\" action.';

  @override
  String get privacyS2L3 =>
      'The app does not use your location, contacts or microphone.';

  @override
  String get privacyS3Title => 'No Accounts, Ads, Analytics or Tracking';

  @override
  String privacyS3L1(String appName) {
    return '$appName has no accounts or sign-in, shows no ads, and contains no advertising, analytics, crash-reporting or attribution components. It does not build a profile of you and does not track you across apps or websites.';
  }

  @override
  String get privacyS4Title => 'Third-Party Components';

  @override
  String privacyS4L1(String appName) {
    return '• **Google ML Kit text recognition** reads the text on your pages on your device, using models bundled in the app. $appName does not send your images or recognised text to Google or anyone else.';
  }

  @override
  String get privacyS4L2 =>
      '• **Diagnostics:** Google documents that the ML Kit SDK may send diagnostic information to Google over HTTPS: device information such as manufacturer, model and operating system version, app information such as package name and version, performance metrics, and per-installation identifiers that are not intended to identify you or your device. This is not your document content.';

  @override
  String privacyS4L3(String appName) {
    return '• **Android:** release builds of $appName do not request network permission, so this diagnostic traffic cannot be sent.';
  }

  @override
  String get privacyS4L4 =>
      '• **iPhone and iPad:** the operating system does not let an app switch its network access off, so ML Kit may send the diagnostics described above. Google describes its practices at developers.google.com/ml-kit/ios-data-disclosure and developers.google.com/ml-kit/android-data-disclosure.';

  @override
  String get privacyS4L5 => 'We do not receive any of this information.';

  @override
  String get privacyS5Title => 'Home Screen Widgets';

  @override
  String get privacyS5L1 =>
      'The widgets show how many documents you have, your favourites and the date of your last scan. The \"Recent scans\" widget also shows the titles and page counts of your latest documents on your home screen, where other people may see them. If a title is sensitive, rename the document or do not add that widget.';

  @override
  String privacyS5L2(String appName) {
    return 'Widget data stays on your device and is shared only between $appName and its own widgets.';
  }

  @override
  String get privacyS6Title => 'Sharing and Exporting';

  @override
  String privacyS6L1(String appName) {
    return 'Nothing leaves your device unless you export or share it. When you share a PDF or image, it goes to the app you pick in the system share sheet, and that app\'s own privacy policy applies. $appName does not see where you send it.';
  }

  @override
  String get privacyS6L2 =>
      'Tapping the email button in the app opens your email app with a new message to the address in the Contact section. Nothing is sent until you send it yourself.';

  @override
  String get privacyS7Title => 'Backups, Retention and Deletion';

  @override
  String get privacyS7L1 =>
      '• Documents are kept until you delete them or uninstall the app. Deleting a document removes its files from the app. A recoverable copy may stay in temporary storage for a few hours so that Undo works, and is then cleaned up automatically.';

  @override
  String get privacyS7L2 =>
      '• Uninstalling the app deletes everything it stored.';

  @override
  String get privacyS7L3 =>
      '• The app\'s data is excluded from cloud and device backups on both Android and iOS. If you lose, reset or replace your phone, or uninstall the app, your scans cannot be restored. Export or share copies of anything you need to keep.';

  @override
  String get privacyS7L4 =>
      '• Settings, then \"Delete all my data\" removes all documents, signatures and settings from the app at once. That includes the record of your acceptance, so the app asks you to accept these documents again. It cannot be undone.';

  @override
  String get privacyS7L5 =>
      '• Because we hold no data about you on any server, there is nothing for us to access, correct or delete on your behalf. You can do all of that yourself in the app.';

  @override
  String get privacyS8Title => 'Security';

  @override
  String privacyS8L1(String appName) {
    return 'Your documents sit in the app\'s private storage, protected by your phone\'s operating system and, if you have set one, your screen lock and device encryption. $appName does not add its own encryption on top.';
  }

  @override
  String get privacyS8L2 =>
      'Documents such as IDs are sensitive: use a screen lock and be careful where you share exported copies. No method of storage is completely secure, and we cannot guarantee absolute security.';

  @override
  String get privacyS9Title => 'Children';

  @override
  String privacyS9L1(String appName) {
    return '$appName is not directed at children under 13, and we do not knowingly collect personal information from anyone. The app asks you to confirm that you are 13 or older. That answer is self-declared: the app cannot check it, and it keeps only your yes, not your age or birthdate.';
  }

  @override
  String get privacyS10Title => 'Changes to This Policy';

  @override
  String get privacyS10L1 =>
      'If the app\'s behaviour changes in a way that affects this policy, for example by adding a feature that sends data off your device, we will update this policy before that version is released and change the \"Last Updated\" date. If the change matters, the app will ask you to accept the new version before you continue.';

  @override
  String get privacyS11Title => 'Contact Information';

  @override
  String get privacyS11L1 =>
      'If you have questions about this Privacy Policy, please contact us at:';

  @override
  String get privacyS11L2 =>
      '• **Publisher:** Neoh Kai Zhi (individual developer)';

  @override
  String privacyS11L3(String email) {
    return '• **Email:** $email';
  }

  @override
  String get privacyS11L4 =>
      'Please do not email scanned documents or other personal information.';

  @override
  String termsTitle(String appName) {
    return 'Terms of Service for $appName';
  }

  @override
  String termsIntro(String appName) {
    return 'Welcome to $appName. $appName is published by Neoh Kai Zhi, an individual developer based in Malaysia (\"we\", \"us\", or \"our\"). Please read these Terms of Service (\"Terms\") carefully before using the application. By downloading, accessing, or using $appName, you acknowledge that you have read and understood these Terms. If you do not agree with these Terms, please do not use the application.';
  }

  @override
  String get termsS1Title => 'About the App';

  @override
  String termsS1L1(String appName) {
    return '$appName is a document scanner. It finds page edges, straightens and enhances photos, recognises text, adds signatures and exports PDFs and other files, all on your device. It has no accounts and no cloud service. It is published by Neoh Kai Zhi, an individual developer.';
  }

  @override
  String get termsS2Title => 'Eligibility';

  @override
  String termsS2L1(String appName) {
    return 'You must be at least 13 years old to use $appName. The app asks you to confirm this when you first accept these Terms. The answer is self-declared and is not verified, and the app keeps only your yes, not your age or birthdate.';
  }

  @override
  String get termsS3Title => 'Your Content';

  @override
  String termsS3L1(String appName) {
    return 'You own your documents. $appName does not upload them, we receive no copy, and we claim no rights over them. You are responsible for the content you scan, store and share.';
  }

  @override
  String get termsS4Title => 'Acceptable Use';

  @override
  String termsS4L1(String appName) {
    return 'You agree not to use $appName to:';
  }

  @override
  String get termsS4L2 =>
      '• Scan, copy or alter documents you have no right to copy, or to forge, falsify or tamper with identity documents, certificates or official records.';

  @override
  String get termsS4L3 =>
      '• Infringe the copyright, privacy or other rights of others.';

  @override
  String get termsS4L4 => '• Break any law that applies to you.';

  @override
  String get termsS4L5 =>
      'The ID card mode is meant for making copies you are entitled to make. When you share a copy of an ID, consider adding the watermark option and share it only with the party that needs it.';

  @override
  String get termsS5Title => 'Your Responsibility for Your Data';

  @override
  String termsS5L1(String appName) {
    return '$appName stores documents only on your device and excludes them from backups (see the Privacy Policy). If you lose, reset or replace your phone, or uninstall the app, your documents are gone and cannot be recovered. Export or share copies of anything important.';
  }

  @override
  String get termsS5L2 =>
      'You are also responsible for securing your device, for example with a screen lock.';

  @override
  String get termsS6Title => 'Accuracy of Scans and Text Recognition';

  @override
  String get termsS6L1 =>
      'Edge detection, image enhancement and text recognition are automatic and can make mistakes. Check scanned pages and recognised text before relying on them for anything important, such as legal, financial or medical purposes.';

  @override
  String termsS6L2(String appName) {
    return 'Whether a scan is accepted as a valid copy is decided by the organisation you give it to, not by $appName.';
  }

  @override
  String get termsS7Title => 'Licence and Ownership';

  @override
  String termsS7L1(String appName) {
    return 'You may install and use $appName for your own personal or business use. Do not copy, resell or redistribute the app or remove notices from it, except as applicable law allows.';
  }

  @override
  String termsS7L2(String appName) {
    return '$appName includes third-party open-source components under their own licences, listed in the app under Settings, Open-source licences.';
  }

  @override
  String get termsS8Title => 'Disclaimer of Warranties';

  @override
  String termsS8L1(String appName) {
    return '$appName is provided on an **\"AS IS\"** and **\"AS AVAILABLE\"** basis, to the maximum extent permitted by applicable law.';
  }

  @override
  String get termsS8L2 => 'We do not guarantee that:';

  @override
  String get termsS8L3 =>
      '• The application will meet your specific requirements.';

  @override
  String get termsS8L4 =>
      '• The application will always be available, uninterrupted, secure, or error-free.';

  @override
  String get termsS8L5 =>
      '• Scans, enhancements, exports or recognised text will always be complete, accurate or suitable for a particular purpose.';

  @override
  String get termsS9Title => 'Limitation of Liability';

  @override
  String termsS9L1(String appName) {
    return 'To the maximum extent permitted by applicable law, we will not be responsible for losses or damages arising from or related to your use of, or inability to use, the application.';
  }

  @override
  String get termsS9L2 =>
      'This includes, to the extent permitted by law, losses or consequences arising from:';

  @override
  String get termsS9L3 =>
      '• Lost, deleted or unrecoverable documents, including after a device is lost, reset or replaced.';

  @override
  String get termsS9L4 =>
      '• Reliance on scans or recognised text that turn out to be inaccurate or incomplete.';

  @override
  String get termsS9L5 => '• Sharing a document with another app or person.';

  @override
  String get termsS9L6 =>
      '• Device, operating system or storage problems outside our control.';

  @override
  String get termsS9L7 =>
      'Nothing in these Terms is intended to exclude or limit any liability or legal right that cannot lawfully be excluded or limited under applicable law.';

  @override
  String get termsS10Title => 'App Modifications & Discontinuation';

  @override
  String termsS10L1(String appName) {
    return 'We may modify, update, suspend, restrict, or discontinue any feature or functionality of $appName at any time, and we are not obligated to maintain any particular feature indefinitely.';
  }

  @override
  String get termsS11Title => 'Changes to These Terms';

  @override
  String get termsS11L1 =>
      'We may update these Terms from time to time. When changes are made, the updated Terms will be made available within the app and the \"Last Updated\" date will be revised.';

  @override
  String get termsS11L2 =>
      'If the Terms change in a way that matters, the app will ask you to accept the new version before you continue, and it keeps a record of the version you accepted.';

  @override
  String termsS11L3(String appName) {
    return 'If you continue to use $appName after updated Terms have been made available, your use of the application will be subject to the updated Terms, to the extent permitted by applicable law.';
  }

  @override
  String get termsS12Title => 'Governing Law';

  @override
  String get termsS12L2 =>
      'Translations of these Terms and of the Privacy Policy are provided for convenience. If a translation differs from the English version, the English version applies, unless the law where you live says otherwise.';

  @override
  String get termsS12L1 =>
      'These Terms are governed by the laws of Malaysia, except where the mandatory consumer protection laws of your own country override this and give you additional rights.';

  @override
  String get termsS13Title => 'Contact Information';

  @override
  String termsS13L1(String appName) {
    return 'If you have questions, concerns, or feedback regarding these Terms of Service or the operation of $appName, please contact us at:';
  }

  @override
  String get termsS13L2 =>
      '• **Publisher:** Neoh Kai Zhi (individual developer)';

  @override
  String termsS13L3(String email) {
    return '• **Email:** $email';
  }

  @override
  String get commonOk => 'OK';

  @override
  String errorWidgetDebug(String detail) {
    return 'This part of the screen could not be shown.\n\n$detail';
  }

  @override
  String get errorWidgetRelease =>
      'This part of the screen could not be shown. Go back and try again.';

  @override
  String errorWithReason(String prefix, String reason) {
    return '$prefix: $reason';
  }

  @override
  String docMetaSubtitle(String pages, String filter, String date) {
    return '$pages, $filter, $date';
  }

  @override
  String idDefaultDocTitle(String template, String date, String time) {
    return '$template $date, $time';
  }

  @override
  String aboutDevTapCountdown(int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining more taps to toggle developer options.',
      one: 'One more tap to toggle developer options.',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsResetSnack => 'Options reset';

  @override
  String get devTurnOffSubtitle => 'Turning off resets every option.';

  @override
  String get devSectionDetection => 'Detection';

  @override
  String get devLearnedModelTitle => 'Learned page model';

  @override
  String get devLearnedModelSubtitle =>
      'Finds the page first; the classical detector is the fallback.';

  @override
  String get devModelThreads => 'Model threads';

  @override
  String get devLiveModelTitle => 'Model in live preview';

  @override
  String get devLiveModelSubtitle => 'The camera outline uses the same model.';

  @override
  String get devWorkersTitle => 'Workers';

  @override
  String devWorkersAutoHint(int count) {
    return 'Auto = $count';
  }

  @override
  String get devNativeCodecTitle => 'Native photo codec';

  @override
  String get devNativeCodecSubtitle =>
      'The phone decodes and encodes photos (Android).';

  @override
  String get devNativeWarpTitle => 'Native page cut';

  @override
  String get devNativeWarpSubtitle =>
      'The phone cuts the page from the full photo.';

  @override
  String get devTimingTitle => 'Timing summary';

  @override
  String get devTimingSubtitle => 'Time per stage after an import.';

  @override
  String get devDetectorBenchmarkTitle => 'Detector benchmark';

  @override
  String get devDetectorBenchmarkSubtitle => 'Label photos, measure detectors';

  @override
  String get devModelSpeedTitle => 'Model speed';

  @override
  String get devCheckingModel => 'Checking model file…';

  @override
  String get devNoModelFile => 'No model file';

  @override
  String devModelFileSize(String mb) {
    return 'Model file · $mb MB';
  }

  @override
  String get devModelFileUnreadable => 'Model file unreadable';

  @override
  String get devReloadModelTitle => 'Reload model';

  @override
  String get devReloadModelSubtitle =>
      'Use the newest bundled or override model now';

  @override
  String get devLoadingModel => 'Loading the model…';

  @override
  String get devMeasuring => 'Measuring…';

  @override
  String get devModelOpenFailed =>
      'The model could not be opened (missing, damaged or not supported on this phone).';

  @override
  String devMeasureFailed(String error) {
    return 'The measurement failed: $error';
  }

  @override
  String incomingTooManyFiles(int count) {
    return 'Only the first $count files were opened.';
  }

  @override
  String incomingNotSharedAsFile(String name) {
    return '“$name” was not shared as a file, so it cannot be opened.';
  }

  @override
  String incomingFileTooLarge(String name) {
    return '“$name” is larger than 100 MB.';
  }

  @override
  String incomingShareTooLarge(String name) {
    return '“$name” would go over the 300 MB limit for one share.';
  }

  @override
  String incomingCouldNotRead(String name) {
    return '“$name” could not be read.';
  }

  @override
  String get incomingSharedTextFailed => 'The shared text could not be opened.';

  @override
  String get incomingSharedTextName => 'Shared text';

  @override
  String get errorNotEnoughSpace => 'not enough storage space';

  @override
  String get errorNoAppToOpen => 'no app found to open this file';

  @override
  String get errorFileNotFound => 'the file could not be found';

  @override
  String get errorPermissionDenied => 'permission was denied';

  @override
  String get errorNoFilePicker => 'could not open the system file picker';

  @override
  String get defaultDocumentFileName => 'document';

  @override
  String get consentPointNoTrackingIos =>
      'No accounts, ads, or tracking. On iOS, Google ML Kit text recognition may send basic diagnostics to Google (never your documents).';

  @override
  String get pageManagerDeleteUndoNote =>
      'The selected pages will be removed from this document. You can undo this right after.';

  @override
  String get commonSelect => 'Select';

  @override
  String get commonCancelling => 'Cancelling…';

  @override
  String get homeImportCancelled => 'Import cancelled';

  @override
  String get cameraFlashOff => 'Flash: off';

  @override
  String get cameraFlashAuto => 'Flash: auto';

  @override
  String get cameraFlashOn => 'Flash: on';

  @override
  String get cropCornerTopLeft => 'Top-left corner';

  @override
  String get cropCornerTopRight => 'Top-right corner';

  @override
  String get cropCornerBottomRight => 'Bottom-right corner';

  @override
  String get cropCornerBottomLeft => 'Bottom-left corner';

  @override
  String cropCornerSemantics(String corner, int x, int y) {
    return '$corner, $x% from left, $y% from top';
  }

  @override
  String get cropMoveLeft => 'Move left';

  @override
  String get cropMoveRight => 'Move right';

  @override
  String get cropMoveUp => 'Move up';

  @override
  String get cropMoveDown => 'Move down';
}

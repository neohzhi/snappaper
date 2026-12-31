// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_zh.dart';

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
    Locale('en'),
    Locale('ms'),
    Locale('ta'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// App title
  ///
  /// In en, this message translates to:
  /// **'Snappaper'**
  String get appTitle;

  /// Cancel button
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Done button
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// Save button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Delete button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Undo action
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// Redo action
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get commonRedo;

  /// Reset action
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get commonReset;

  /// Apply button
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get commonApply;

  /// Close tooltip
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Clear button/tooltip
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// Back button
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// Next button
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// Skip button
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get commonSkip;

  /// Retry button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// More options menu tooltip
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get commonMoreOptions;

  /// Generic loading label
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// Generic working overlay label
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get commonWorking;

  /// Saving status label
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get commonSaving;

  /// Preparing status label
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get commonPreparing;

  /// Applying status label
  ///
  /// In en, this message translates to:
  /// **'Applying…'**
  String get commonApplying;

  /// Edit action
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// Share action
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get commonShare;

  /// Copy action
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// Remove action
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// New item action
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get commonNew;

  /// Keep editing button
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get commonKeepEditing;

  /// Discard button
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get commonDiscard;

  /// Discard dialog title
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get commonDiscardChangesTitle;

  /// Default discard dialog body
  ///
  /// In en, this message translates to:
  /// **'Your changes have not been applied.'**
  String get commonDiscardChangesMessage;

  /// Default unsaved discard body
  ///
  /// In en, this message translates to:
  /// **'Your changes have not been saved.'**
  String get commonDiscardUnsavedMessage;

  /// Copied snackbar
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get commonCopiedToClipboard;

  /// Select all action
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get commonSelectAll;

  /// Deselect all action
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get commonDeselectAll;

  /// Count of selected items
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String commonSelectedCount(int count);

  /// Page X of Y label
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String commonPageIndexOfTotal(int current, int total);

  /// Page number label
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String commonPageNumber(int number);

  /// Previous page index label
  ///
  /// In en, this message translates to:
  /// **'was page {number}'**
  String commonWasPageNumber(int number);

  /// Semantics suffix when control is active
  ///
  /// In en, this message translates to:
  /// **'{label}, active'**
  String commonActiveLabel(String label);

  /// Previous page tooltip
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get commonPreviousPage;

  /// Next page tooltip
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get commonNextPage;

  /// Compare button label
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get commonCompare;

  /// Compare semantics label
  ///
  /// In en, this message translates to:
  /// **'Compare with original'**
  String get commonCompareOriginal;

  /// Review screen title
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get commonReview;

  /// All filter chip
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// Pages label
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get commonPages;

  /// X of Y short counter
  ///
  /// In en, this message translates to:
  /// **'{selected} of {total}'**
  String commonOfTotal(int selected, int total);

  /// Scan verb label
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get commonScan;

  /// Gallery button label
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get commonGallery;

  /// Auto compact label
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get commonAuto;

  /// Crop verb label
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get commonCrop;

  /// Filter label
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get commonFilter;

  /// Adjust label
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get commonAdjust;

  /// Retake verb label
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get commonRetake;

  /// Rotate left tooltip
  ///
  /// In en, this message translates to:
  /// **'Rotate left'**
  String get commonRotateLeft;

  /// Rotate right tooltip
  ///
  /// In en, this message translates to:
  /// **'Rotate right'**
  String get commonRotateRight;

  /// Rename action
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get commonRename;

  /// Search field placeholder
  ///
  /// In en, this message translates to:
  /// **'Search titles and scanned text'**
  String get commonSearchHint;

  /// Clear search tooltip
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get commonClearSearch;

  /// Save to device title/action
  ///
  /// In en, this message translates to:
  /// **'Save to device'**
  String get commonSaveToDevice;

  /// Error when save already running
  ///
  /// In en, this message translates to:
  /// **'A save is already in progress.'**
  String get commonSaveInProgress;

  /// Plural page count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pageCount(int count);

  /// Plural search result count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String resultCount(int count);

  /// Today with formatted time
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String dateToday(String time);

  /// Yesterday with formatted time
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {time}'**
  String dateYesterday(String time);

  /// Month day with formatted time
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String dateMonthDayTime(String date, String time);

  /// Generic platform error
  ///
  /// In en, this message translates to:
  /// **'a system error occurred'**
  String get errorSystem;

  /// File read/write error
  ///
  /// In en, this message translates to:
  /// **'the file could not be read or written'**
  String get errorFileIo;

  /// Unsupported format error
  ///
  /// In en, this message translates to:
  /// **'the file is not in a supported format'**
  String get errorUnsupportedFormat;

  /// Out of memory error
  ///
  /// In en, this message translates to:
  /// **'the device ran out of memory'**
  String get errorOutOfMemory;

  /// Timeout error
  ///
  /// In en, this message translates to:
  /// **'it took too long'**
  String get errorTimeout;

  /// Unexpected error
  ///
  /// In en, this message translates to:
  /// **'Could not finish that. Try again.'**
  String get errorUnexpected;

  /// Settings screen title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Appearance section header
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// Theme setting label
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// System theme segment
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// Light theme segment
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Dark theme segment
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Language setting row title
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Language row subtitle when system default is active
  ///
  /// In en, this message translates to:
  /// **'System default ({language})'**
  String settingsLanguageSystemSummary(String language);

  /// Language picker bottom sheet title
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languagePickerTitle;

  /// System default language card title
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystemDefault;

  /// System default card subtitle showing resolved OS language
  ///
  /// In en, this message translates to:
  /// **'Matches your device ({language})'**
  String languageSystemSubtitle(String language);

  /// Localized name for English
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageNameEn;

  /// Localized name for Malay
  ///
  /// In en, this message translates to:
  /// **'Malay'**
  String get languageNameMs;

  /// Localized name for Tamil
  ///
  /// In en, this message translates to:
  /// **'Tamil'**
  String get languageNameTa;

  /// Localized name for Simplified Chinese
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get languageNameZhHans;

  /// Localized name for Traditional Chinese
  ///
  /// In en, this message translates to:
  /// **'Traditional Chinese'**
  String get languageNameZhHant;

  /// Camera section header
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get settingsSectionCamera;

  /// Auto-capture switch title
  ///
  /// In en, this message translates to:
  /// **'Auto-capture'**
  String get settingsAutoCapture;

  /// Camera quality row title
  ///
  /// In en, this message translates to:
  /// **'Camera quality'**
  String get settingsCameraQuality;

  /// Fast quality segment
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get settingsQualityFast;

  /// HD quality segment
  ///
  /// In en, this message translates to:
  /// **'HD'**
  String get settingsQualityHd;

  /// Max quality segment
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get settingsQualityMax;

  /// Fast quality full name
  ///
  /// In en, this message translates to:
  /// **'Fast (1080p)'**
  String get settingsQualityFastName;

  /// HD quality full name
  ///
  /// In en, this message translates to:
  /// **'HD (4K)'**
  String get settingsQualityHdName;

  /// Maximum quality full name
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get settingsQualityMaxName;

  /// Fast quality description
  ///
  /// In en, this message translates to:
  /// **'1080p. The smoothest live outline; small print is a little softer.'**
  String get settingsQualityFastDesc;

  /// HD quality description
  ///
  /// In en, this message translates to:
  /// **'4K. Sharp text on a full page with a smooth outline. Recommended.'**
  String get settingsQualityHdDesc;

  /// Max quality description
  ///
  /// In en, this message translates to:
  /// **'The camera\'s maximum. Sharpest for small or distant pages; the outline can lag on some phones.'**
  String get settingsQualityMaxDesc;

  /// Notice when camera quality was automatically stepped down
  ///
  /// In en, this message translates to:
  /// **'{chosen} ran slowly on this phone, so the camera is using {active}. Pick {chosen} again to retry.'**
  String settingsQualityReducedNote(String chosen, String active);

  /// Auto-adjust quality switch title
  ///
  /// In en, this message translates to:
  /// **'Auto-adjust quality'**
  String get settingsAutoAdjustQuality;

  /// Auto-adjust quality subtitle
  ///
  /// In en, this message translates to:
  /// **'Lowers the quality if this phone can\'t keep up'**
  String get settingsAutoAdjustQualitySubtitle;

  /// More section header
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get settingsSectionMore;

  /// Home screen widgets row title
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets'**
  String get settingsHomeWidgets;

  /// About row title
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// Developer options row title
  ///
  /// In en, this message translates to:
  /// **'Developer options'**
  String get settingsDeveloperOptions;

  /// Your data section header
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get settingsSectionYourData;

  /// Delete all data row title
  ///
  /// In en, this message translates to:
  /// **'Delete all my data'**
  String get settingsDeleteAllData;

  /// Delete all data dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete all my data?'**
  String get settingsDeleteAllDataTitle;

  /// Delete all data dialog body
  ///
  /// In en, this message translates to:
  /// **'This removes every document, signature and setting from this device, including your acceptance of the Terms and Privacy Policy. It cannot be undone, and there is no backup.'**
  String get settingsDeleteAllDataMessage;

  /// Delete all data confirm button
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get settingsDeleteAllDataConfirm;

  /// Deleting all data progress label
  ///
  /// In en, this message translates to:
  /// **'Deleting all data…'**
  String get settingsDeletingAllData;

  /// Delete all data error snackbar
  ///
  /// In en, this message translates to:
  /// **'Some data could not be removed. Please try again.'**
  String get settingsDeleteAllDataError;

  /// About screen title
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// App version label
  ///
  /// In en, this message translates to:
  /// **'Version {version}+{build}'**
  String aboutVersion(String version, String build);

  /// Version unavailable fallback
  ///
  /// In en, this message translates to:
  /// **'Version unavailable'**
  String get aboutVersionUnavailable;

  /// About tagline title
  ///
  /// In en, this message translates to:
  /// **'Your pocket scanner'**
  String get aboutTaglineTitle;

  /// About tagline body
  ///
  /// In en, this message translates to:
  /// **'Photos of paper become clean, flat PDF pages.'**
  String get aboutTaglineBody;

  /// Features section header
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get aboutSectionFeatures;

  /// Feature 1 title
  ///
  /// In en, this message translates to:
  /// **'Auto-crop scanning'**
  String get aboutFeatureCropTitle;

  /// Feature 1 description
  ///
  /// In en, this message translates to:
  /// **'Edges found and straightened, even on a pile or in shadow.'**
  String get aboutFeatureCropDesc;

  /// Feature 2 title
  ///
  /// In en, this message translates to:
  /// **'Clean-up filters'**
  String get aboutFeatureFiltersTitle;

  /// Feature 2 description
  ///
  /// In en, this message translates to:
  /// **'No shadow, black and white, grayscale.'**
  String get aboutFeatureFiltersDesc;

  /// Feature 3 title
  ///
  /// In en, this message translates to:
  /// **'Text recognition'**
  String get aboutFeatureOcrTitle;

  /// Feature 3 description
  ///
  /// In en, this message translates to:
  /// **'Read the text on a page and send it to Word.'**
  String get aboutFeatureOcrDesc;

  /// Feature 4 title
  ///
  /// In en, this message translates to:
  /// **'PDF, sign and share'**
  String get aboutFeaturePdfTitle;

  /// Feature 4 description
  ///
  /// In en, this message translates to:
  /// **'Combine pages, sign and share.'**
  String get aboutFeaturePdfDesc;

  /// Legal section header
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get aboutSectionLegal;

  /// Privacy policy link
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get aboutPrivacyPolicy;

  /// Terms of service link
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get aboutTermsOfService;

  /// Replay intro link
  ///
  /// In en, this message translates to:
  /// **'Replay intro'**
  String get aboutReplayIntro;

  /// Open-source licenses link
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get aboutOpenSourceLicenses;

  /// Developer options disabled snack
  ///
  /// In en, this message translates to:
  /// **'Developer options turned off.'**
  String get aboutDevOffSnack;

  /// Developer options enabled snack
  ///
  /// In en, this message translates to:
  /// **'Developer options turned on. Find them in Settings.'**
  String get aboutDevOnSnack;

  /// Developer options confirm dialog title
  ///
  /// In en, this message translates to:
  /// **'Turn on developer options?'**
  String get aboutDevEnableTitle;

  /// Developer options confirm dialog body
  ///
  /// In en, this message translates to:
  /// **'These options are for testing the scanner. Changing them can make scanning slower or less accurate. You can turn them off again at any time.'**
  String get aboutDevEnableBody;

  /// Developer options confirm button
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get aboutDevEnableConfirm;

  /// Failed to save consent choice
  ///
  /// In en, this message translates to:
  /// **'Could not save your choice. Please try again.'**
  String get consentSaveError;

  /// Reconsent screen heading
  ///
  /// In en, this message translates to:
  /// **'We updated our terms'**
  String get consentTitleReconsent;

  /// First-run consent heading
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get consentTitleFirst;

  /// Reconsent intro body
  ///
  /// In en, this message translates to:
  /// **'Please review the updated documents to keep using {appName}.'**
  String consentIntroReconsent(String appName);

  /// First-run consent intro body
  ///
  /// In en, this message translates to:
  /// **'{appName} scans and stores your documents on this phone. Here is what that means:'**
  String consentIntroFirst(String appName);

  /// Consent bullet 1
  ///
  /// In en, this message translates to:
  /// **'Your scans stay on this device. They are not uploaded anywhere.'**
  String get consentPointLocal;

  /// Consent bullet 2
  ///
  /// In en, this message translates to:
  /// **'No accounts, ads, analytics or tracking.'**
  String get consentPointNoTracking;

  /// Consent bullet 3
  ///
  /// In en, this message translates to:
  /// **'There is no backup. Export or share copies of anything you need to keep.'**
  String get consentPointNoBackup;

  /// Checkbox text before Terms link
  ///
  /// In en, this message translates to:
  /// **'I agree to the '**
  String get consentAgreePrefix;

  /// Checkbox text between Terms and Privacy links
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get consentAgreeMiddle;

  /// Checkbox text after Privacy link
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get consentAgreeSuffix;

  /// Age confirmation checkbox
  ///
  /// In en, this message translates to:
  /// **'I am 13 or older.'**
  String get consentAgeConfirm;

  /// Agree and continue button
  ///
  /// In en, this message translates to:
  /// **'Agree and continue'**
  String get consentContinue;

  /// Note below continue button
  ///
  /// In en, this message translates to:
  /// **'If you do not agree, please close the app.'**
  String get consentDeclineNote;

  /// Onboarding slide 1 title
  ///
  /// In en, this message translates to:
  /// **'Scan a page in seconds'**
  String get onboardingSlide1Title;

  /// Onboarding slide 1 body
  ///
  /// In en, this message translates to:
  /// **'{appName} finds the edges of a page in the camera view and straightens it for you.'**
  String onboardingSlide1Body(String appName);

  /// Onboarding slide 2 title
  ///
  /// In en, this message translates to:
  /// **'Clean it up, then share'**
  String get onboardingSlide2Title;

  /// Onboarding slide 2 body
  ///
  /// In en, this message translates to:
  /// **'Adjust the page, read its text, sign it, and export it as a PDF when you are ready.'**
  String get onboardingSlide2Body;

  /// Onboarding slide 3 title
  ///
  /// In en, this message translates to:
  /// **'Your scans stay with you'**
  String get onboardingSlide3Title;

  /// Onboarding slide 3 bullet 1
  ///
  /// In en, this message translates to:
  /// **'Your scans are stored on this device. The app has no server to upload them to.'**
  String get onboardingSlide3Point1;

  /// Onboarding slide 3 bullet 2
  ///
  /// In en, this message translates to:
  /// **'The camera is used when you scan, and your photo library only when you pick or save a photo.'**
  String get onboardingSlide3Point2;

  /// Onboarding slide 3 bullet 3
  ///
  /// In en, this message translates to:
  /// **'A file leaves the app only when you share, export or save it.'**
  String get onboardingSlide3Point3;

  /// Replay consent accepted without date
  ///
  /// In en, this message translates to:
  /// **'You accepted the Terms of Service and Privacy Policy.'**
  String get onboardingConsentAccepted;

  /// Replay consent accepted with date
  ///
  /// In en, this message translates to:
  /// **'You accepted the Terms of Service and Privacy Policy ({date}).'**
  String onboardingConsentAcceptedAt(String date);

  /// Replay consent not accepted
  ///
  /// In en, this message translates to:
  /// **'You have not accepted the current Terms of Service and Privacy Policy.'**
  String get onboardingConsentNotAccepted;

  /// Onboarding final CTA
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// Sample preview badge text
  ///
  /// In en, this message translates to:
  /// **'SAMPLE'**
  String get onboardingSampleBadge;

  /// Scan preview semantics label
  ///
  /// In en, this message translates to:
  /// **'Sample: a page outlined by the scanner'**
  String get onboardingScanPreviewLabel;

  /// Library preview semantics label
  ///
  /// In en, this message translates to:
  /// **'Sample: a document in the library with PDF and share actions'**
  String get onboardingLibraryPreviewLabel;

  /// Sample document title
  ///
  /// In en, this message translates to:
  /// **'Sample document'**
  String get onboardingSampleDocument;

  /// Last updated header label
  ///
  /// In en, this message translates to:
  /// **'Last Updated: {date}'**
  String legalLastUpdated(String date);

  /// Copy legal document tooltip
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get legalCopyTooltip;

  /// Email developer tooltip
  ///
  /// In en, this message translates to:
  /// **'Email the developer'**
  String get legalEmailTooltip;

  /// Fallback when no email client installed
  ///
  /// In en, this message translates to:
  /// **'No email app found. Address copied: {email}'**
  String legalNoEmailApp(String email);

  /// Licenses screen title
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licensesTitle;

  /// Licenses load error
  ///
  /// In en, this message translates to:
  /// **'Could not load open-source licences.'**
  String get licensesLoadError;

  /// Fallback package group name
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get licensesOtherGroup;

  /// Home screen title
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get homeDocumentsTitle;

  /// Snack when searching empty library
  ///
  /// In en, this message translates to:
  /// **'There are no documents to search yet.'**
  String get homeNoDocsToSearch;

  /// Snack when widget opens missing doc
  ///
  /// In en, this message translates to:
  /// **'That document is no longer available.'**
  String get homeDocUnavailable;

  /// Snack when merging fewer than 2 docs
  ///
  /// In en, this message translates to:
  /// **'You need at least two documents to merge.'**
  String get homeNeedTwoToMerge;

  /// Merge picker title
  ///
  /// In en, this message translates to:
  /// **'Merge documents'**
  String get homeMergeDocuments;

  /// Favorite update error snack
  ///
  /// In en, this message translates to:
  /// **'Could not update favorites'**
  String get homeUpdateFavFailed;

  /// Library load error title
  ///
  /// In en, this message translates to:
  /// **'Could not load your documents'**
  String get homeLoadError;

  /// Cancel selection tooltip
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get homeCancelSelection;

  /// Share PDFs tooltip
  ///
  /// In en, this message translates to:
  /// **'Share PDFs'**
  String get homeSharePdfs;

  /// Merge tooltip
  ///
  /// In en, this message translates to:
  /// **'Merge into one document'**
  String get homeMergeTooltip;

  /// List view tooltip
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get homeListView;

  /// Grid view tooltip
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get homeGridView;

  /// Sort tooltip
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get homeSortTooltip;

  /// Sort menu header
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get homeSortByHeader;

  /// Sort option newest
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewest;

  /// Sort option oldest
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get sortOldest;

  /// Sort option A-Z
  ///
  /// In en, this message translates to:
  /// **'Name (A–Z)'**
  String get sortNameAsc;

  /// Sort option Z-A
  ///
  /// In en, this message translates to:
  /// **'Name (Z–A)'**
  String get sortNameDesc;

  /// Sort option most pages
  ///
  /// In en, this message translates to:
  /// **'Most pages'**
  String get sortMostPages;

  /// Sort option fewest pages
  ///
  /// In en, this message translates to:
  /// **'Fewest pages'**
  String get sortFewestPages;

  /// All filter chip with count
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String homeFilterAll(int count);

  /// Favorites filter chip with count
  ///
  /// In en, this message translates to:
  /// **'Favorites ({count})'**
  String homeFilterFavorites(int count);

  /// Add to favorites tooltip
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get homeFavAdd;

  /// Remove from favorites tooltip
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get homeFavRemove;

  /// OCR badge label
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get homeBadgeText;

  /// Short enhancing badge
  ///
  /// In en, this message translates to:
  /// **'Enhancing {ready}/{total}'**
  String homeEnhancingBadge(int ready, int total);

  /// Search match in OCR subtitle
  ///
  /// In en, this message translates to:
  /// **'Found in scanned text'**
  String get homeFoundInText;

  /// Empty library title
  ///
  /// In en, this message translates to:
  /// **'Scan your first document'**
  String get homeEmptyTitle;

  /// Empty library subtitle
  ///
  /// In en, this message translates to:
  /// **'Scan a page or import photos to get started.'**
  String get homeEmptySubtitle;

  /// Empty library primary button
  ///
  /// In en, this message translates to:
  /// **'Start scanning'**
  String get homeEmptyStartScan;

  /// Empty library secondary button
  ///
  /// In en, this message translates to:
  /// **'Import from gallery'**
  String get homeEmptyImportGallery;

  /// No favorites title
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get homeNoFavoritesTitle;

  /// No favorites body
  ///
  /// In en, this message translates to:
  /// **'Tap the star on a document to pin it here.'**
  String get homeNoFavoritesBody;

  /// No search results title
  ///
  /// In en, this message translates to:
  /// **'No results for “{query}”'**
  String homeNoResultsFor(String query);

  /// Generic no matches title
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get homeNoMatchesTitle;

  /// Only favorites searched body
  ///
  /// In en, this message translates to:
  /// **'Only your favorites were searched.'**
  String get homeOnlyFavoritesSearched;

  /// Search no results suggestion
  ///
  /// In en, this message translates to:
  /// **'Check the spelling or try fewer words. Search also looks inside text you have extracted.'**
  String get homeNoResultsBody;

  /// Search all documents button
  ///
  /// In en, this message translates to:
  /// **'Search all documents'**
  String get homeSearchAllDocs;

  /// Library skeleton semantics label
  ///
  /// In en, this message translates to:
  /// **'Loading your documents'**
  String get homeLoadingDocs;

  /// Delete doc(s) dialog title
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete document?} other{Delete {count} documents?}}'**
  String homeDeleteDocTitle(int count);

  /// Delete doc(s) dialog message
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It will be removed from this device. You can still undo right after.} other{They will be removed from this device. You can still undo right after.}}'**
  String homeDeleteDocMessage(int count);

  /// Deleted single document undo snack
  ///
  /// In en, this message translates to:
  /// **'Deleted “{title}”'**
  String homeDeletedSingleSnack(String title);

  /// Deleted multiple documents undo snack
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} documents'**
  String homeDeletedMultiSnack(int count);

  /// Imported files snack
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 file.} other{Imported {count} files. Find them in the library.}}'**
  String homeImportedCount(int count);

  /// Import failed snack
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String homeImportFailed(String error);

  /// Could not save scan snack
  ///
  /// In en, this message translates to:
  /// **'Could not save the scan: {error}'**
  String homeSaveScanFailed(String error);

  /// Opening photos overlay
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Opening 1 photo…} other{Opening {count} photos…}}'**
  String homeOpeningPhotos(int count);

  /// File picker failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not open the file picker: {error}'**
  String homeOpenFilePickerFailed(String error);

  /// Unsupported file type snack
  ///
  /// In en, this message translates to:
  /// **'That file type is not supported.'**
  String get homeFileTypeUnsupported;

  /// Allowed file extensions snack
  ///
  /// In en, this message translates to:
  /// **'Please choose a .{extensions} file.'**
  String homeFileTypeAllowed(String extensions);

  /// Empty file snack
  ///
  /// In en, this message translates to:
  /// **'“{name}” is empty.'**
  String homeFileEmpty(String name);

  /// File over 100MB error
  ///
  /// In en, this message translates to:
  /// **'This file is larger than 100 MB.'**
  String get homeFileTooLarge;

  /// Read file error snack
  ///
  /// In en, this message translates to:
  /// **'Could not read that file: {error}'**
  String homeCouldNotReadFile(String error);

  /// Importing named file overlay
  ///
  /// In en, this message translates to:
  /// **'Importing {name}…'**
  String homeImportingFile(String name);

  /// Single doc still enhancing
  ///
  /// In en, this message translates to:
  /// **'“{title}” is still being enhanced.'**
  String homeBusySingleDoc(String title);

  /// Multiple docs still enhancing
  ///
  /// In en, this message translates to:
  /// **'{count} documents are still being enhanced.'**
  String homeBusyMultiDocs(int count);

  /// Preparing PDF message
  ///
  /// In en, this message translates to:
  /// **'Preparing PDF…'**
  String get homePreparingPdf;

  /// Could not prepare PDF snack
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the PDF ({error}).'**
  String homePreparePdfFailed(String error);

  /// No PDF available to share
  ///
  /// In en, this message translates to:
  /// **'The selected documents have no PDF to share.'**
  String get homeNoPdfToShare;

  /// Share failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not share ({error}).'**
  String homeShareFailed(String error);

  /// Merge dialog title
  ///
  /// In en, this message translates to:
  /// **'Merge {count} documents?'**
  String homeMergeDialogTitle(int count);

  /// Merge dialog body
  ///
  /// In en, this message translates to:
  /// **'Their pages are combined, in the order you selected them, into one new document and PDF. \"Replace originals\" deletes the original documents (you can undo right after).'**
  String get homeMergeDialogBody;

  /// Merge keep originals button
  ///
  /// In en, this message translates to:
  /// **'Keep originals'**
  String get homeMergeKeepOriginals;

  /// Merge replace originals button
  ///
  /// In en, this message translates to:
  /// **'Replace originals'**
  String get homeMergeReplaceOriginals;

  /// Merging overlay
  ///
  /// In en, this message translates to:
  /// **'Merging documents…'**
  String get homeMergingOverlay;

  /// Merge failed snack
  ///
  /// In en, this message translates to:
  /// **'Merge failed: {error}'**
  String homeMergeFailed(String error);

  /// Tools section Scan
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get toolSectionScan;

  /// Tools section Import
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get toolSectionImport;

  /// Tools section Convert
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get toolSectionConvert;

  /// Tools section Edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get toolSectionEdit;

  /// Tools section Utilities
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get toolSectionUtilities;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Scan document'**
  String get toolScanDocument;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'ID card'**
  String get toolIdCard;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Import images'**
  String get toolImportImages;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Import file'**
  String get toolImportFile;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Word to PDF'**
  String get toolWordToPdf;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'PowerPoint to PDF'**
  String get toolPowerpointToPdf;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Excel to PDF'**
  String get toolExcelToPdf;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Text to PDF'**
  String get toolTextToPdf;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'PDF to Word'**
  String get toolPdfToWord;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'PDF to Excel'**
  String get toolPdfToExcel;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'PDF to text'**
  String get toolPdfToText;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'PDF to images'**
  String get toolPdfToImages;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Search documents'**
  String get toolSearchDocuments;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Merge documents'**
  String get toolMergeDocuments;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Sign'**
  String get toolSign;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get toolEraser;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Remove ink'**
  String get toolRemoveInk;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Remove fingers'**
  String get toolRemoveFingers;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get toolCrop;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get toolFilter;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get toolAdjust;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get toolEditText;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Reorder pages'**
  String get toolReorderPages;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Manage pages'**
  String get toolManagePages;

  /// Tool label
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get toolRename;

  /// More tools tile/title
  ///
  /// In en, this message translates to:
  /// **'More tools'**
  String get toolsMoreTools;

  /// Quick tools title
  ///
  /// In en, this message translates to:
  /// **'Quick tools'**
  String get toolsQuickTools;

  /// Edit quick tools tooltip
  ///
  /// In en, this message translates to:
  /// **'Edit Quick tools'**
  String get toolsEditQuickTools;

  /// Quick tools preview header
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get toolsPreviewHeader;

  /// In quick tools section header
  ///
  /// In en, this message translates to:
  /// **'In Quick tools ({count} of {max})'**
  String toolsInQuickToolsHeader(int count, int max);

  /// Note when no pinned tools
  ///
  /// In en, this message translates to:
  /// **'Only More tools is shown.'**
  String get toolsOnlyMoreShown;

  /// Add to quick tools header
  ///
  /// In en, this message translates to:
  /// **'Add to Quick tools'**
  String get toolsAddToQuickTools;

  /// Note when quick tools full
  ///
  /// In en, this message translates to:
  /// **'Quick tools is full. Remove one to add another.'**
  String get toolsQuickToolsFullNote;

  /// Snack when quick tools full
  ///
  /// In en, this message translates to:
  /// **'Quick tools is full. Remove one first.'**
  String get toolsQuickToolsFullSnack;

  /// Added tool snack
  ///
  /// In en, this message translates to:
  /// **'{label} added to Quick tools'**
  String toolsAddedToQuick(String label);

  /// Removed tool snack
  ///
  /// In en, this message translates to:
  /// **'{label} removed from Quick tools'**
  String toolsRemovedFromQuick(String label);

  /// Add tool tooltip
  ///
  /// In en, this message translates to:
  /// **'Add {label} to Quick tools'**
  String toolsAddTooltip(String label);

  /// Remove tool tooltip
  ///
  /// In en, this message translates to:
  /// **'Remove {label} from Quick tools'**
  String toolsRemoveTooltip(String label);

  /// No docs empty state
  ///
  /// In en, this message translates to:
  /// **'No documents yet'**
  String get chooseDocEmpty;

  /// No docs with min pages
  ///
  /// In en, this message translates to:
  /// **'No documents with {minPages} or more pages'**
  String chooseDocEmptyMinPages(int minPages);

  /// No matching docs
  ///
  /// In en, this message translates to:
  /// **'No matching documents'**
  String get chooseDocNoMatch;

  /// Merge order badge semantics
  ///
  /// In en, this message translates to:
  /// **'Merge position {position}'**
  String chooseDocMergePosition(int position);

  /// Merge CTA with count
  ///
  /// In en, this message translates to:
  /// **'Merge {count} documents'**
  String chooseDocMergeAction(int count);

  /// Merge CTA disabled label
  ///
  /// In en, this message translates to:
  /// **'Pick two or more'**
  String get chooseDocPickTwoOrMore;

  /// Pick file from device CTA
  ///
  /// In en, this message translates to:
  /// **'Choose file from device'**
  String get chooseDocFromDevice;

  /// Home widgets screen title
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets'**
  String get widgetsScreenTitle;

  /// Quick scan widget title
  ///
  /// In en, this message translates to:
  /// **'Quick scan'**
  String get widgetQuickScan;

  /// Library widget title
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get widgetLibrary;

  /// Recent scans widget title
  ///
  /// In en, this message translates to:
  /// **'Recent scans'**
  String get widgetRecentScans;

  /// Pin widget failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not open the launcher prompt. Long-press your home screen, choose Widgets, then {appName}.'**
  String widgetPinFailed(String appName);

  /// Widget already added semantics
  ///
  /// In en, this message translates to:
  /// **'On your home screen'**
  String get widgetOnHomeScreen;

  /// Widget added badge
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get widgetAdded;

  /// Widget pinning in progress
  ///
  /// In en, this message translates to:
  /// **'Confirming'**
  String get widgetConfirming;

  /// Add widget semantics
  ///
  /// In en, this message translates to:
  /// **'Add to home screen'**
  String get widgetAddToHome;

  /// iOS manual add widget instructions
  ///
  /// In en, this message translates to:
  /// **'To add a widget, touch and hold your home screen, tap +, then choose {appName}.'**
  String widgetIosNote(String appName);

  /// Android manual add widget instructions
  ///
  /// In en, this message translates to:
  /// **'To add a widget, long-press your home screen, choose Widgets, then {appName}.'**
  String widgetAndroidNote(String appName);

  /// Auto-capture semantics
  ///
  /// In en, this message translates to:
  /// **'Auto-capture'**
  String get cameraAutoCapture;

  /// Auto-capture on tooltip
  ///
  /// In en, this message translates to:
  /// **'Auto-capture on'**
  String get cameraAutoOn;

  /// Auto-capture off tooltip
  ///
  /// In en, this message translates to:
  /// **'Auto-capture off'**
  String get cameraAutoOff;

  /// Flash tooltip
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get cameraFlashTooltip;

  /// Camera options tooltip
  ///
  /// In en, this message translates to:
  /// **'Camera options'**
  String get cameraOptionsTooltip;

  /// Max quality menu subtitle
  ///
  /// In en, this message translates to:
  /// **'Sharpest, slower outline'**
  String get cameraQualityMaxSubtitle;

  /// Review captured pages semantics
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Review 1 captured page} other{Review {count} captured pages}}'**
  String cameraReviewPagesSemantics(int count);

  /// Finishing pages overlay
  ///
  /// In en, this message translates to:
  /// **'Finishing your pages…'**
  String get cameraFinishingPages;

  /// Shutter semantics
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get cameraTakePhoto;

  /// No camera found message
  ///
  /// In en, this message translates to:
  /// **'No camera was found on this device.'**
  String get cameraNoCameraFound;

  /// Camera permission denied
  ///
  /// In en, this message translates to:
  /// **'Camera access is turned off for {appName}. Allow it in Settings, then come back to scan.'**
  String cameraProblemDenied(String appName);

  /// Camera restricted
  ///
  /// In en, this message translates to:
  /// **'Camera access is restricted on this device, for example by Screen Time or a work profile. Ask whoever manages the device to allow it.'**
  String get cameraProblemRestricted;

  /// Camera open failed
  ///
  /// In en, this message translates to:
  /// **'Could not open the camera: {detail}'**
  String cameraProblemOpenFailed(String detail);

  /// Open Settings button
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get cameraOpenSettings;

  /// Could not open settings snack
  ///
  /// In en, this message translates to:
  /// **'Could not open Settings. Open it yourself and allow the camera for {appName}.'**
  String cameraOpenSettingsFailed(String appName);

  /// Stepped down to 1080p snack
  ///
  /// In en, this message translates to:
  /// **'Switched to 1080p so the outline stays smooth. Change it in the camera menu.'**
  String get cameraSteppedDown1080;

  /// Stepped down to 4K snack
  ///
  /// In en, this message translates to:
  /// **'Switched to HD (4K) so the outline stays smooth. Change it in the camera menu.'**
  String get cameraSteppedDown4k;

  /// Capture photo failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not take the photo: {error}'**
  String cameraCaptureFailed(String error);

  /// Discard captured pages title
  ///
  /// In en, this message translates to:
  /// **'Discard captured pages?'**
  String get cameraDiscardTitle;

  /// Discard captured pages body
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The page you captured will be lost.} other{The {count} pages you captured will be lost.}}'**
  String cameraDiscardMessage(int count);

  /// Keep scanning button
  ///
  /// In en, this message translates to:
  /// **'Keep scanning'**
  String get cameraKeepScanning;

  /// ID hint place card
  ///
  /// In en, this message translates to:
  /// **'{side}: place the card inside the frame'**
  String cameraHintIdPlace(String side);

  /// ID hint unclear edges
  ///
  /// In en, this message translates to:
  /// **'{side}: edges unclear, tap to capture'**
  String cameraHintIdUnclear(String side);

  /// ID hint hold steady
  ///
  /// In en, this message translates to:
  /// **'{side}: hold steady…'**
  String cameraHintIdHold(String side);

  /// ID hint detected auto
  ///
  /// In en, this message translates to:
  /// **'{side}: card detected, hold steady to auto-capture'**
  String cameraHintIdDetectedAuto(String side);

  /// ID hint detected manual
  ///
  /// In en, this message translates to:
  /// **'{side}: card detected, tap to capture'**
  String cameraHintIdDetectedManual(String side);

  /// Auto-detect off hint
  ///
  /// In en, this message translates to:
  /// **'Auto-detect is off: frame the page and tap the shutter'**
  String get cameraHintDetectorOff;

  /// No edges found hint
  ///
  /// In en, this message translates to:
  /// **'No page edges found: try a plain, contrasting background'**
  String get cameraHintNoEdges;

  /// Looking for page hint
  ///
  /// In en, this message translates to:
  /// **'Looking for the page…'**
  String get cameraHintLooking;

  /// Unclear edges hint
  ///
  /// In en, this message translates to:
  /// **'Edges unclear: tap to capture'**
  String get cameraHintUnclear;

  /// Hold steady hint
  ///
  /// In en, this message translates to:
  /// **'Hold steady…'**
  String get cameraHintHoldSteady;

  /// Page found auto hint
  ///
  /// In en, this message translates to:
  /// **'Page found: hold steady to auto-capture'**
  String get cameraHintFoundAuto;

  /// Page found manual hint
  ///
  /// In en, this message translates to:
  /// **'Page found: tap to capture'**
  String get cameraHintFoundManual;

  /// Shot removed snack
  ///
  /// In en, this message translates to:
  /// **'Page removed'**
  String get shotReviewPageRemoved;

  /// No pages yet
  ///
  /// In en, this message translates to:
  /// **'No pages yet'**
  String get shotReviewEmpty;

  /// Not cropped chip
  ///
  /// In en, this message translates to:
  /// **'Not cropped'**
  String get shotReviewNotCropped;

  /// Delete shot tooltip
  ///
  /// In en, this message translates to:
  /// **'Delete page {number}'**
  String shotReviewDeletePage(int number);

  /// Crop discard dialog body
  ///
  /// In en, this message translates to:
  /// **'The crop you just adjusted will not be applied.'**
  String get cropDiscardMessage;

  /// Crop image load error
  ///
  /// In en, this message translates to:
  /// **'Could not load this image for cropping.'**
  String get cropLoadError;

  /// Auto detect button
  ///
  /// In en, this message translates to:
  /// **'Auto detect'**
  String get cropAutoDetect;

  /// Full image button
  ///
  /// In en, this message translates to:
  /// **'Full image'**
  String get cropFullImage;

  /// Check outline hint
  ///
  /// In en, this message translates to:
  /// **'Check the outline. Drag the corners onto the page edge.'**
  String get cropOutlineCheck;

  /// No page found hint
  ///
  /// In en, this message translates to:
  /// **'No page found. Drag the corners onto the page edge.'**
  String get cropOutlineNotFound;

  /// Original filter label
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get filterOriginal;

  /// No shadow filter label
  ///
  /// In en, this message translates to:
  /// **'No shadow'**
  String get filterNoShadow;

  /// B&W compact filter label
  ///
  /// In en, this message translates to:
  /// **'B&W'**
  String get filterBwShort;

  /// Black & white full label
  ///
  /// In en, this message translates to:
  /// **'Black & white'**
  String get filterBw;

  /// Grayscale filter label
  ///
  /// In en, this message translates to:
  /// **'Grayscale'**
  String get filterGrayscale;

  /// Custom mixed filter label
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get filterCustom;

  /// Brightness tool
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get adjustBrightness;

  /// Brightness desc
  ///
  /// In en, this message translates to:
  /// **'Lighter or darker overall.'**
  String get adjustBrightnessDesc;

  /// Contrast tool
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get adjustContrast;

  /// Contrast desc
  ///
  /// In en, this message translates to:
  /// **'Separates text from the paper.'**
  String get adjustContrastDesc;

  /// Sharpness tool
  ///
  /// In en, this message translates to:
  /// **'Sharpness'**
  String get adjustSharpness;

  /// Sharpness desc
  ///
  /// In en, this message translates to:
  /// **'Crisper text and line edges.'**
  String get adjustSharpnessDesc;

  /// Shadows tool
  ///
  /// In en, this message translates to:
  /// **'Shadows'**
  String get adjustShadows;

  /// Shadows desc
  ///
  /// In en, this message translates to:
  /// **'Evens out shadows and uneven lighting across the page.'**
  String get adjustShadowsDesc;

  /// Glare tool
  ///
  /// In en, this message translates to:
  /// **'Glare'**
  String get adjustGlare;

  /// Glare desc
  ///
  /// In en, this message translates to:
  /// **'Brings back text washed out by a bright reflection.'**
  String get adjustGlareDesc;

  /// Show-through tool
  ///
  /// In en, this message translates to:
  /// **'Show-through'**
  String get adjustShowThrough;

  /// Show-through desc
  ///
  /// In en, this message translates to:
  /// **'Hides the text printed on the other side of thin paper.'**
  String get adjustShowThroughDesc;

  /// Reset single adjust slider tooltip
  ///
  /// In en, this message translates to:
  /// **'Reset {tool}'**
  String adjustResetToolTooltip(String tool);

  /// Warning when applying filter to signed pages
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One chosen page is signed. Changing its filter removes the signature.} other{{count} chosen pages are signed. Changing their filter removes the signatures.}}'**
  String filterSignedWarning(int count);

  /// Page select screen title
  ///
  /// In en, this message translates to:
  /// **'Select pages'**
  String get pageSelectTitle;

  /// Page select bottom title
  ///
  /// In en, this message translates to:
  /// **'Apply to pages'**
  String get pageSelectApplyTitle;

  /// Enhance stage hint
  ///
  /// In en, this message translates to:
  /// **'Not in the chosen pages'**
  String get enhanceNotInChosen;

  /// Page scope bar label
  ///
  /// In en, this message translates to:
  /// **'Pages to apply'**
  String get enhancePagesToApply;

  /// Preview open page error
  ///
  /// In en, this message translates to:
  /// **'Could not open this page: {error}'**
  String enhanceOpenPageFailed(String error);

  /// Clear eraser dialog title
  ///
  /// In en, this message translates to:
  /// **'Clear all erasing?'**
  String get eraserClearTitle;

  /// Clear eraser dialog body
  ///
  /// In en, this message translates to:
  /// **'Everything you have erased so far will be undone.'**
  String get eraserClearBody;

  /// Clear all action
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get eraserClearAll;

  /// Looking for fingers busy
  ///
  /// In en, this message translates to:
  /// **'Looking for fingers…'**
  String get eraserLookingFingers;

  /// Removed fingers snack
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Removed 1 finger} other{Removed {count} fingers}}'**
  String eraserRemovedFingers(int count);

  /// No fingers along borders snack
  ///
  /// In en, this message translates to:
  /// **'No fingers found along the page borders'**
  String get eraserNoFingersBorders;

  /// No fingers detected snack
  ///
  /// In en, this message translates to:
  /// **'No fingers detected on page borders'**
  String get eraserNoFingersDetected;

  /// Remove fingers failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not remove fingers: {error}'**
  String eraserRemoveFingersFailed(String error);

  /// Removing pen busy
  ///
  /// In en, this message translates to:
  /// **'Removing pen…'**
  String get eraserRemovingPen;

  /// No pen under brush snack
  ///
  /// In en, this message translates to:
  /// **'No pen found under the brush. Brush right over the writing.'**
  String get eraserNoPenUnderBrush;

  /// Remove pen failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not remove pen: {error}'**
  String eraserRemovePenFailed(String error);

  /// Eraser save failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not save: {error}'**
  String eraserSaveFailed(String error);

  /// Pan/zoom on tooltip
  ///
  /// In en, this message translates to:
  /// **'Move and zoom is on. Tap to draw again'**
  String get eraserPanOnTooltip;

  /// Pan/zoom off tooltip
  ///
  /// In en, this message translates to:
  /// **'Move and zoom the page'**
  String get eraserPanOffTooltip;

  /// Brush size label
  ///
  /// In en, this message translates to:
  /// **'Brush size'**
  String get eraserBrushSize;

  /// Brush size pixels
  ///
  /// In en, this message translates to:
  /// **'{px} px'**
  String eraserBrushPx(int px);

  /// Brush size semantics
  ///
  /// In en, this message translates to:
  /// **'Brush size {px} pixels'**
  String eraserBrushSemantics(int px);

  /// Pen removal instruction
  ///
  /// In en, this message translates to:
  /// **'Paint over the writing, then tap Remove pen. Table lines and print outside the brush stay.'**
  String get eraserPenHint;

  /// Pen only tool
  ///
  /// In en, this message translates to:
  /// **'Pen only'**
  String get eraserPenOnly;

  /// Remove pen tool
  ///
  /// In en, this message translates to:
  /// **'Remove pen'**
  String get eraserRemovePen;

  /// Match paper tool
  ///
  /// In en, this message translates to:
  /// **'Match paper'**
  String get eraserMatchPaper;

  /// Pure white tool
  ///
  /// In en, this message translates to:
  /// **'Pure white'**
  String get eraserPureWhite;

  /// Pan hint
  ///
  /// In en, this message translates to:
  /// **'Drag to move · pinch to zoom'**
  String get eraserHintPan;

  /// Draw hint
  ///
  /// In en, this message translates to:
  /// **'Draw over what you want to erase'**
  String get eraserHintDraw;

  /// Doc needs min pages snack
  ///
  /// In en, this message translates to:
  /// **'This document needs at least {count} pages.'**
  String docNeedsMinPages(int count);

  /// Doc has no pages snack
  ///
  /// In en, this message translates to:
  /// **'This document has no pages.'**
  String get docNoPages;

  /// Doc still preparing snack
  ///
  /// In en, this message translates to:
  /// **'Pages are still being prepared. Try again in a moment.'**
  String get docStillPreparing;

  /// Open PDF menu item
  ///
  /// In en, this message translates to:
  /// **'Open PDF'**
  String get docOpenPdf;

  /// Open PDF failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not open PDF: {message}'**
  String docOpenPdfFailed(String message);

  /// No PDF file available
  ///
  /// In en, this message translates to:
  /// **'No PDF file available for this document.'**
  String get docNoPdfAvailable;

  /// Build PDF error prefix
  ///
  /// In en, this message translates to:
  /// **'Could not build the PDF'**
  String get docBuildPdfFailed;

  /// Reorder min pages snack
  ///
  /// In en, this message translates to:
  /// **'Reordering needs at least 2 pages.'**
  String get docReorderMinPages;

  /// Manage min pages snack
  ///
  /// In en, this message translates to:
  /// **'Managing pages needs at least 2 pages.'**
  String get docManageMinPages;

  /// Add pages menu item
  ///
  /// In en, this message translates to:
  /// **'Add pages'**
  String get docAddPages;

  /// Scan more pages sheet tile
  ///
  /// In en, this message translates to:
  /// **'Scan more pages'**
  String get docScanMorePages;

  /// Add pages failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not add pages: {error}'**
  String docAddPagesFailed(String error);

  /// Add pages error prefix
  ///
  /// In en, this message translates to:
  /// **'Could not add pages'**
  String get docAddPagesFailedPrefix;

  /// Filtering page X of Y
  ///
  /// In en, this message translates to:
  /// **'Filtering page {current} of {total}…'**
  String docFilteringPage(int current, int total);

  /// Adding pages busy
  ///
  /// In en, this message translates to:
  /// **'Adding pages…'**
  String get docAddingPages;

  /// Added pages count snack
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 page} other{Added {count} pages}}'**
  String docAddedPagesCount(int count);

  /// Deleting page busy
  ///
  /// In en, this message translates to:
  /// **'Deleting page…'**
  String get docDeletingPage;

  /// Delete page failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not delete page: {error}'**
  String docDeletePageFailed(String error);

  /// Single page deleted snack
  ///
  /// In en, this message translates to:
  /// **'Page {number} deleted'**
  String docPageDeletedSingle(int number);

  /// Multiple pages deleted snack
  ///
  /// In en, this message translates to:
  /// **'{count} pages deleted'**
  String docPagesDeletedMulti(int count);

  /// Cannot undo page delete snack
  ///
  /// In en, this message translates to:
  /// **'Document changed; could not undo page delete.'**
  String get docUndoDeleteChanged;

  /// Restore page failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not restore page: {error}'**
  String docRestorePageFailed(String error);

  /// Rename failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not rename: {error}'**
  String docRenameFailed(String error);

  /// Delete only page title
  ///
  /// In en, this message translates to:
  /// **'Delete the only page?'**
  String get docDeleteOnlyPageTitle;

  /// Delete only page body
  ///
  /// In en, this message translates to:
  /// **'This is the only page, so the whole document will be deleted. You can still undo right after.'**
  String get docDeleteOnlyPageMsg;

  /// Delete document title
  ///
  /// In en, this message translates to:
  /// **'Delete document?'**
  String get docDeleteDocumentTitle;

  /// Delete document body
  ///
  /// In en, this message translates to:
  /// **'The document and its PDF will be removed from this device. You can still undo right after.'**
  String get docDeleteDocumentMsg;

  /// Enhancing pages subtitle
  ///
  /// In en, this message translates to:
  /// **'Enhancing {ready} of {total} pages'**
  String docEnhancingSubtitle(int ready, int total);

  /// Enhancing progress semantics
  ///
  /// In en, this message translates to:
  /// **'Enhancing pages'**
  String get docEnhancingSemantics;

  /// Enhancing overlay pill
  ///
  /// In en, this message translates to:
  /// **'Enhancing…'**
  String get docEnhancingPill;

  /// Remove signature menu item
  ///
  /// In en, this message translates to:
  /// **'Remove signature'**
  String get docRemoveSignature;

  /// Delete this page menu item
  ///
  /// In en, this message translates to:
  /// **'Delete this page'**
  String get docDeleteThisPage;

  /// Delete document menu item
  ///
  /// In en, this message translates to:
  /// **'Delete document'**
  String get docDeleteDocument;

  /// Toolbar Add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get docToolbarAdd;

  /// Toolbar To Word
  ///
  /// In en, this message translates to:
  /// **'To Word'**
  String get docToolbarToWord;

  /// Edit tab Images
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get docEditTabImages;

  /// Edit tab Markup
  ///
  /// In en, this message translates to:
  /// **'Markup'**
  String get docEditTabMarkup;

  /// Edit tab Page
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get docEditTabPage;

  /// Compact Remove Sign label
  ///
  /// In en, this message translates to:
  /// **'Remove signature'**
  String get docEditRemoveSign;

  /// Compact Reorder label
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get docEditReorder;

  /// Compact Manage label
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get docEditManage;

  /// Compact Delete Page label
  ///
  /// In en, this message translates to:
  /// **'Delete page'**
  String get docEditDeletePage;

  /// Disabled reorder hint snack
  ///
  /// In en, this message translates to:
  /// **'Add a second page to reorder pages.'**
  String get docReorderHintSnack;

  /// Disabled manage hint snack
  ///
  /// In en, this message translates to:
  /// **'Add a second page to manage pages.'**
  String get docManageHintSnack;

  /// No images stage fallback
  ///
  /// In en, this message translates to:
  /// **'No images found'**
  String get docNoImagesFound;

  /// Loading page skeleton semantics
  ///
  /// In en, this message translates to:
  /// **'Loading page'**
  String get docLoadingPage;

  /// Rename dialog title
  ///
  /// In en, this message translates to:
  /// **'Rename document'**
  String get docRenameTitle;

  /// Rename field label
  ///
  /// In en, this message translates to:
  /// **'Document name'**
  String get docRenameFieldLabel;

  /// Crop confirm title
  ///
  /// In en, this message translates to:
  /// **'Crop this page?'**
  String get docCropConfirmTitle;

  /// Crop warning for signature
  ///
  /// In en, this message translates to:
  /// **'Cropping rebuilds the page from the original photo, so its signature will be removed.'**
  String get docCropConfirmSignature;

  /// Crop warning for retouched page
  ///
  /// In en, this message translates to:
  /// **'Cropping rebuilds the page from the original photo, so its erased or cleaned areas will be removed.'**
  String get docCropConfirmRetouched;

  /// Crop warning for adjusted page
  ///
  /// In en, this message translates to:
  /// **'Cropping rebuilds the page from the original photo, so its filter adjustments will be removed.'**
  String get docCropConfirmFilter;

  /// Crop anyway button
  ///
  /// In en, this message translates to:
  /// **'Crop anyway'**
  String get docCropAnyway;

  /// Cropping busy
  ///
  /// In en, this message translates to:
  /// **'Cropping…'**
  String get docCroppingBusy;

  /// Crop failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not crop'**
  String get docCropFailedPrefix;

  /// Filter needs original snack
  ///
  /// In en, this message translates to:
  /// **'Filters need the original photo, which this document does not have. Use Adjust instead.'**
  String get docFilterNeedsOriginal;

  /// Discard edits title
  ///
  /// In en, this message translates to:
  /// **'Discard page edits?'**
  String get docDiscardEditsTitle;

  /// Discard edits body
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This rebuilds a page from its original, which removes its signature or erased areas.} other{This rebuilds the pages from their originals, which removes the signatures or erased areas on {count} of them.}}'**
  String docDiscardEditsBody(int count);

  /// Apply anyway button
  ///
  /// In en, this message translates to:
  /// **'Apply anyway'**
  String get docApplyAnyway;

  /// Applying to page X of Y
  ///
  /// In en, this message translates to:
  /// **'Applying to page {current} of {total}…'**
  String docApplyingPage(int current, int total);

  /// Filter failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not apply the filter'**
  String get docFilterFailedPrefix;

  /// Adjust failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not apply the changes'**
  String get docAdjustFailedPrefix;

  /// Adding signature busy
  ///
  /// In en, this message translates to:
  /// **'Adding signature…'**
  String get docAddingSigBusy;

  /// Add signature failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not add the signature'**
  String get docAddSigFailedPrefix;

  /// Signature(s) added snack
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Signature added} other{{count} signatures added}}'**
  String docSigAddedCount(int count);

  /// Remove signatures dialog title
  ///
  /// In en, this message translates to:
  /// **'Remove signatures?'**
  String get docRemoveSigTitle;

  /// Remove sig warning retouched
  ///
  /// In en, this message translates to:
  /// **'Every signature on page {number} will be removed. Areas you erased or cleaned on this page will also come back.'**
  String docRemoveSigRetouched(int number);

  /// Remove sig warning plain
  ///
  /// In en, this message translates to:
  /// **'Every signature on page {number} will be removed. The rest of the page stays as it is.'**
  String docRemoveSigPlain(int number);

  /// Removing signature busy
  ///
  /// In en, this message translates to:
  /// **'Removing signature…'**
  String get docRemovingSigBusy;

  /// Remove sig failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not remove the signature'**
  String get docRemoveSigFailedPrefix;

  /// Cannot undo edit snack
  ///
  /// In en, this message translates to:
  /// **'The page has changed since, so this cannot be undone.'**
  String get docUndoPageChanged;

  /// Edit undone snack
  ///
  /// In en, this message translates to:
  /// **'Edit undone'**
  String get docEditUndone;

  /// Undo failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not undo: {error}'**
  String docUndoFailed(String error);

  /// Applying eraser busy
  ///
  /// In en, this message translates to:
  /// **'Applying eraser…'**
  String get docApplyingEraserBusy;

  /// Apply eraser failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not apply eraser'**
  String get docApplyEraserFailedPrefix;

  /// Page erased snack
  ///
  /// In en, this message translates to:
  /// **'Page erased'**
  String get docPageErased;

  /// Scanning fingers busy
  ///
  /// In en, this message translates to:
  /// **'Scanning for fingers on borders…'**
  String get docScanningFingersBusy;

  /// Finger removed review title
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Finger removed} other{{count} fingers removed}}'**
  String docFingerRemovedTitle(int count);

  /// Kept page unchanged snack
  ///
  /// In en, this message translates to:
  /// **'Kept the page as it was'**
  String get docKeptPageAsWas;

  /// Removing fingers busy
  ///
  /// In en, this message translates to:
  /// **'Removing fingers…'**
  String get docRemovingFingersBusy;

  /// Remove fingers failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not remove fingers'**
  String get docRemoveFingersFailedPrefix;

  /// Removing ink busy
  ///
  /// In en, this message translates to:
  /// **'Removing ink…'**
  String get docRemovingInkBusy;

  /// No coloured ink snack
  ///
  /// In en, this message translates to:
  /// **'No coloured ink found on this page'**
  String get docNoColoredInk;

  /// No dark ink snack
  ///
  /// In en, this message translates to:
  /// **'No dark ink found on this page'**
  String get docNoDarkInk;

  /// Ink removed label
  ///
  /// In en, this message translates to:
  /// **'Ink removed'**
  String get docInkRemoved;

  /// Remove ink failed prefix
  ///
  /// In en, this message translates to:
  /// **'Could not remove ink'**
  String get docRemoveInkFailedPrefix;

  /// Remove ink failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not remove ink: {error}'**
  String docRemoveInkFailed(String error);

  /// Ink sheet brush option title
  ///
  /// In en, this message translates to:
  /// **'Brush over the writing'**
  String get inkSheetBrushTitle;

  /// Ink sheet brush option desc
  ///
  /// In en, this message translates to:
  /// **'Pen or pencil under the brush only; print stays.'**
  String get inkSheetBrushDesc;

  /// Ink sheet colour option title
  ///
  /// In en, this message translates to:
  /// **'Coloured pen, automatic'**
  String get inkSheetColorTitle;

  /// Ink sheet colour option desc
  ///
  /// In en, this message translates to:
  /// **'Blue, red, green or purple ink on the whole page.'**
  String get inkSheetColorDesc;

  /// Ink sheet dark option title
  ///
  /// In en, this message translates to:
  /// **'All dark ink, automatic'**
  String get inkSheetDarkTitle;

  /// Ink sheet dark option desc
  ///
  /// In en, this message translates to:
  /// **'Every dark mark on the page, print included. Notebook pages only.'**
  String get inkSheetDarkDesc;

  /// Save to gallery option
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get shareSaveToGallery;

  /// Saved file snack
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String shareSavedFile(String name);

  /// Save failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not save the file ({error}). Try Share instead.'**
  String shareSaveFailed(String error);

  /// Share file failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not share the file ({error}).'**
  String shareFileFailed(String error);

  /// PDF share label
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get sharePdfLabel;

  /// Prepare PDF retry snack
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the PDF. Please try again.'**
  String get sharePdfPrepareRetry;

  /// Images share label
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get shareImagesLabel;

  /// Photo access needed snack
  ///
  /// In en, this message translates to:
  /// **'Allow photo access to save pages to the gallery.'**
  String get sharePhotoPermission;

  /// Saved to gallery snack
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Saved to gallery} other{Saved {count} pages to gallery}}'**
  String shareSavedToGallery(int count);

  /// Save to gallery failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not save to the gallery: {error}'**
  String shareGalleryFailed(String error);

  /// Share pictures failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not share the pictures ({error}).'**
  String sharePicturesFailed(String error);

  /// Prepare images failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the images: {error}'**
  String sharePrepareImagesFailed(String error);

  /// Word document header
  ///
  /// In en, this message translates to:
  /// **'Word document'**
  String get shareWordDoc;

  /// Word pictures header
  ///
  /// In en, this message translates to:
  /// **'Word document (pictures)'**
  String get shareWordPictures;

  /// Excel table header
  ///
  /// In en, this message translates to:
  /// **'Excel table'**
  String get shareExcelTable;

  /// Text file header
  ///
  /// In en, this message translates to:
  /// **'Text file'**
  String get shareTextFile;

  /// Reading page X of Y busy
  ///
  /// In en, this message translates to:
  /// **'Reading page {page} of {total}…'**
  String shareReadingPage(int page, int total);

  /// Export failed snack
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String shareExportFailed(String error);

  /// Convert to section header
  ///
  /// In en, this message translates to:
  /// **'Convert to'**
  String get shareConvertToHeader;

  /// Word editable tile
  ///
  /// In en, this message translates to:
  /// **'Word, editable text (.docx)'**
  String get shareWordEditableRow;

  /// Word pictures tile
  ///
  /// In en, this message translates to:
  /// **'Word, page pictures (.docx)'**
  String get shareWordPicturesRow;

  /// Excel tile
  ///
  /// In en, this message translates to:
  /// **'Excel table (.xlsx), beta'**
  String get shareExcelRow;

  /// Text file tile
  ///
  /// In en, this message translates to:
  /// **'Text file (.txt)'**
  String get shareTextRow;

  /// OCR Latin language label
  ///
  /// In en, this message translates to:
  /// **'English / Latin'**
  String get ocrLangLatin;

  /// OCR page separator
  ///
  /// In en, this message translates to:
  /// **'— Page {number} —'**
  String ocrJoinPageHeader(int number);

  /// OCR screen title
  ///
  /// In en, this message translates to:
  /// **'Extracted text'**
  String get ocrTitle;

  /// Rescan tooltip
  ///
  /// In en, this message translates to:
  /// **'Scan text again'**
  String get ocrRescanTooltip;

  /// Discard OCR edits title
  ///
  /// In en, this message translates to:
  /// **'Discard your edits?'**
  String get ocrDiscardTitle;

  /// Discard OCR edits body
  ///
  /// In en, this message translates to:
  /// **'Scanning again replaces the text you edited on this screen.'**
  String get ocrDiscardBody;

  /// Scan again button
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get ocrScanAgain;

  /// OCR failed message
  ///
  /// In en, this message translates to:
  /// **'Text recognition failed. {error}'**
  String ocrFailed(String error);

  /// OCR save failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not save the text. Please try again.'**
  String get ocrSaveFailed;

  /// OCR copied snack
  ///
  /// In en, this message translates to:
  /// **'Text copied'**
  String get ocrTextCopied;

  /// No OCR text to share
  ///
  /// In en, this message translates to:
  /// **'There is no text to share'**
  String get ocrNoTextToShare;

  /// OCR share failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not share the text'**
  String get ocrShareFailed;

  /// Share text button
  ///
  /// In en, this message translates to:
  /// **'Share text'**
  String get ocrShareTextButton;

  /// Reading text status
  ///
  /// In en, this message translates to:
  /// **'Reading text…'**
  String get ocrReadingText;

  /// Offline OCR note
  ///
  /// In en, this message translates to:
  /// **'Done on your device, nothing is uploaded.'**
  String get ocrReadingDeviceNote;

  /// OCR skeleton semantics
  ///
  /// In en, this message translates to:
  /// **'Reading text'**
  String get ocrReadingSemantics;

  /// OCR error title
  ///
  /// In en, this message translates to:
  /// **'Could not read text'**
  String get ocrCouldNotRead;

  /// OCR empty title
  ///
  /// In en, this message translates to:
  /// **'No text found'**
  String get ocrNoTextFound;

  /// OCR empty hint
  ///
  /// In en, this message translates to:
  /// **'Try the Black & white filter or a sharper, better-lit scan. If the page is in Chinese, switch the language above. Handwriting is not supported.'**
  String get ocrNoTextHint;

  /// OCR word and character count
  ///
  /// In en, this message translates to:
  /// **'{words, plural, =1{1 word} other{{words} words}} · {chars, plural, =1{1 character} other{{chars} characters}} · tap to edit'**
  String ocrStats(int words, int chars);

  /// Page manager title
  ///
  /// In en, this message translates to:
  /// **'Manage pages'**
  String get pageManagerTitle;

  /// Page manager hint
  ///
  /// In en, this message translates to:
  /// **'Tap pages to select them, then split or delete.'**
  String get pageManagerHint;

  /// Split to new button
  ///
  /// In en, this message translates to:
  /// **'Split to new'**
  String get pageManagerSplitToNew;

  /// Split failed prefix
  ///
  /// In en, this message translates to:
  /// **'Split failed'**
  String get pageManagerSplitFailed;

  /// Delete failed prefix
  ///
  /// In en, this message translates to:
  /// **'Delete failed'**
  String get pageManagerDeleteFailed;

  /// Delete selected pages dialog title
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 page?} other{Delete {count} pages?}}'**
  String pageManagerDeleteTitle(int count);

  /// Delete pages irreversible message
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get pageManagerCannotUndo;

  /// Reorder pages title
  ///
  /// In en, this message translates to:
  /// **'Reorder pages'**
  String get pageReorderTitle;

  /// Reorder pages hint
  ///
  /// In en, this message translates to:
  /// **'Press and drag a page to move it.'**
  String get pageReorderHint;

  /// Reorder save failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not save order: {error}'**
  String pageReorderSaveFailed(String error);

  /// Reorder discard dialog body
  ///
  /// In en, this message translates to:
  /// **'The new page order will not be saved.'**
  String get pageReorderDiscardMsg;

  /// ID card screen title
  ///
  /// In en, this message translates to:
  /// **'ID card & passport'**
  String get idCardScreenTitle;

  /// ID card screen intro
  ///
  /// In en, this message translates to:
  /// **'Scan each side and get both on one A4 page, at the real card size, ready to print or send as a PDF.'**
  String get idCardScreenIntro;

  /// Template ID card
  ///
  /// In en, this message translates to:
  /// **'ID card'**
  String get idTemplateIdCard;

  /// Template driver's licence
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get idTemplateDrivers;

  /// Template passport
  ///
  /// In en, this message translates to:
  /// **'Passport'**
  String get idTemplatePassport;

  /// Template bank card
  ///
  /// In en, this message translates to:
  /// **'Bank card'**
  String get idTemplateBankCard;

  /// Template business card
  ///
  /// In en, this message translates to:
  /// **'Business card'**
  String get idTemplateBusinessCard;

  /// Card front side
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get idSideFront;

  /// Card back side
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get idSideBack;

  /// Passport photo page
  ///
  /// In en, this message translates to:
  /// **'Photo page'**
  String get idSidePhotoPage;

  /// ID template hint one side
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} mm · one side'**
  String idHintOneSide(int width, int height);

  /// ID template hint two sides
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} mm · front & back'**
  String idHintTwoSides(int width, int height);

  /// ID auto crop failed snack
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t crop a side automatically. Tap the picture to set the corners.'**
  String get idCropAutoFailed;

  /// Only partial side captured snack
  ///
  /// In en, this message translates to:
  /// **'Only {count} side captured. Scan the other below.'**
  String idOnlyOneSideCaptured(int count);

  /// ID gallery failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not open the gallery: {error}'**
  String idOpenGalleryFailed(String error);

  /// ID edges not found snack
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find the card edges. Tap the picture to adjust the crop.'**
  String get idEdgesNotFound;

  /// ID crop side failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not crop side: {error}'**
  String idCropSideFailed(String error);

  /// ID rotate failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not rotate: {error}'**
  String idRotateFailed(String error);

  /// ID create page failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not create the page: {error}'**
  String idCreatePageFailed(String error);

  /// Cropping side busy label
  ///
  /// In en, this message translates to:
  /// **'Cropping {side}…'**
  String idCroppingSide(String side);

  /// Building page busy label
  ///
  /// In en, this message translates to:
  /// **'Building your page…'**
  String get idBuildingPage;

  /// ID discard dialog body
  ///
  /// In en, this message translates to:
  /// **'The sides you captured will be discarded.'**
  String get idDiscardMessage;

  /// Scan both sides button
  ///
  /// In en, this message translates to:
  /// **'Scan both sides in one go'**
  String get idScanBothSides;

  /// Enhance colours switch
  ///
  /// In en, this message translates to:
  /// **'Enhance colours'**
  String get idEnhanceColors;

  /// Enhance colours subtitle
  ///
  /// In en, this message translates to:
  /// **'Removes shadows and glare'**
  String get idEnhanceColorsDesc;

  /// A4 preview label
  ///
  /// In en, this message translates to:
  /// **'Preview of the PDF page'**
  String get idPreviewLabel;

  /// Create PDF button
  ///
  /// In en, this message translates to:
  /// **'Create PDF'**
  String get idCreatePdf;

  /// Disabled Create PDF label
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Capture 1 more side} other{Capture {count} more sides}}'**
  String idCaptureMoreSides(int count);

  /// Card slot placeholder
  ///
  /// In en, this message translates to:
  /// **'Place the card on a flat, dark surface'**
  String get idPlaceCardPlaceholder;

  /// Tap to crop badge
  ///
  /// In en, this message translates to:
  /// **'Tap to crop'**
  String get idTapToCrop;

  /// Rotate 180 tooltip
  ///
  /// In en, this message translates to:
  /// **'Turn upside down'**
  String get idTurnUpsideDown;

  /// Watermark card title
  ///
  /// In en, this message translates to:
  /// **'Anti-theft watermark'**
  String get watermarkTitle;

  /// Watermark card subtitle on
  ///
  /// In en, this message translates to:
  /// **'Stamped across every card'**
  String get watermarkSubtitleOn;

  /// Watermark card subtitle off
  ///
  /// In en, this message translates to:
  /// **'Stops your ID copy being reused'**
  String get watermarkSubtitleOff;

  /// Watermark edit semantics
  ///
  /// In en, this message translates to:
  /// **'Edit watermark text: {text}'**
  String watermarkEditSemantics(String text);

  /// Watermark sheet title
  ///
  /// In en, this message translates to:
  /// **'Watermark text'**
  String get watermarkSheetTitle;

  /// Watermark sheet desc
  ///
  /// In en, this message translates to:
  /// **'Say who the copy is for and why. A copy marked this way is much harder to reuse for anything else.'**
  String get watermarkSheetDesc;

  /// Watermark field label
  ///
  /// In en, this message translates to:
  /// **'Stamp text'**
  String get watermarkFieldLabel;

  /// Add today's date chip
  ///
  /// In en, this message translates to:
  /// **'Add today’s date'**
  String get watermarkAddDate;

  /// Apply watermark button
  ///
  /// In en, this message translates to:
  /// **'Apply watermark'**
  String get watermarkApply;

  /// Signature pad title
  ///
  /// In en, this message translates to:
  /// **'Draw signature'**
  String get sigDrawTitle;

  /// Signature pad instructions
  ///
  /// In en, this message translates to:
  /// **'Sign inside the box with your finger or a stylus. You only do this once: it is saved on this phone for every page.'**
  String get sigDrawHint;

  /// Signature canvas semantics
  ///
  /// In en, this message translates to:
  /// **'Signature drawing area'**
  String get sigDrawingAreaSemantics;

  /// Canvas guide text
  ///
  /// In en, this message translates to:
  /// **'×  Sign here'**
  String get sigSignHere;

  /// Ink color label
  ///
  /// In en, this message translates to:
  /// **'Ink'**
  String get sigInkLabel;

  /// Ink color semantics
  ///
  /// In en, this message translates to:
  /// **'{color} ink'**
  String sigInkColorSemantics(String color);

  /// Black ink name
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get sigInkBlack;

  /// Blue ink name
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get sigInkBlue;

  /// Red ink name
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get sigInkRed;

  /// Undo stroke tooltip
  ///
  /// In en, this message translates to:
  /// **'Undo last stroke'**
  String get sigUndoStrokeTooltip;

  /// Save signature button
  ///
  /// In en, this message translates to:
  /// **'Save signature'**
  String get sigSaveButton;

  /// Empty signature snack
  ///
  /// In en, this message translates to:
  /// **'Draw your whole signature first.'**
  String get sigDrawFirstSnack;

  /// Save signature failed snack
  ///
  /// In en, this message translates to:
  /// **'Could not save the signature: {error}'**
  String sigSaveFailed(String error);

  /// Discard signature draw body
  ///
  /// In en, this message translates to:
  /// **'The signature you drew will not be saved.'**
  String get sigDiscardDrawMsg;

  /// Max 6 signatures snack
  ///
  /// In en, this message translates to:
  /// **'You can keep up to 6 signatures. Delete one first.'**
  String get sigMaxLimitSnack;

  /// Delete signature dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete this signature?'**
  String get sigDeleteTitle;

  /// Delete signature dialog body
  ///
  /// In en, this message translates to:
  /// **'It is removed from this phone, and from this page if you placed it. Pages you already signed keep it.'**
  String get sigDeleteBody;

  /// Signature page title
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get sigPageTitle;

  /// Signature page title with count
  ///
  /// In en, this message translates to:
  /// **'Signatures ({count})'**
  String sigPageTitleCount(int count);

  /// Discard placed signatures body
  ///
  /// In en, this message translates to:
  /// **'The signatures you placed will not be added.'**
  String get sigDiscardPlacedMsg;

  /// Straighten pill label
  ///
  /// In en, this message translates to:
  /// **'Straighten'**
  String get sigStraighten;

  /// Signature hint tap
  ///
  /// In en, this message translates to:
  /// **'Tap a signature to edit it'**
  String get sigHintTapToEdit;

  /// Signature hint drag resize
  ///
  /// In en, this message translates to:
  /// **'Drag to move · pinch or use the corner dot to resize'**
  String get sigHintDragResize;

  /// Signature size slider label
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get sigSizeLabel;

  /// Signature size semantics
  ///
  /// In en, this message translates to:
  /// **'Signature size {percent} percent of page width'**
  String sigSizeSemantics(int percent);

  /// Delete placed signature semantics
  ///
  /// In en, this message translates to:
  /// **'Delete this signature from the page'**
  String get sigDeleteFromPageSemantics;

  /// Resize rotate handle semantics
  ///
  /// In en, this message translates to:
  /// **'Resize and rotate signature'**
  String get sigResizeRotateSemantics;

  /// Draw new signature tile semantics
  ///
  /// In en, this message translates to:
  /// **'Draw a new signature'**
  String get sigDrawNewSemantics;

  /// Saved signature semantics
  ///
  /// In en, this message translates to:
  /// **'Saved signature'**
  String get sigSavedSemantics;

  /// Delete saved signature tooltip
  ///
  /// In en, this message translates to:
  /// **'Delete signature'**
  String get sigDeleteTooltip;

  /// Default scan document title
  ///
  /// In en, this message translates to:
  /// **'Scan {timestamp}'**
  String serviceDefaultScanTitle(String timestamp);

  /// Default merged document title
  ///
  /// In en, this message translates to:
  /// **'Merged {timestamp}'**
  String serviceDefaultMergedTitle(String timestamp);

  /// Default split document title
  ///
  /// In en, this message translates to:
  /// **'{title} (split)'**
  String serviceDefaultSplitTitle(String title);

  /// Storage still processing error
  ///
  /// In en, this message translates to:
  /// **'Pages are still being enhanced. Try again in a moment.'**
  String get serviceStillProcessing;

  /// Document missing error
  ///
  /// In en, this message translates to:
  /// **'This document no longer exists.'**
  String get serviceDocNotFound;

  /// Photos unreadable error
  ///
  /// In en, this message translates to:
  /// **'The photos could not be read.'**
  String get servicePhotosUnreadable;

  /// Nothing to add error
  ///
  /// In en, this message translates to:
  /// **'Nothing to add to the document.'**
  String get serviceNothingToAdd;

  /// No originals to refilter
  ///
  /// In en, this message translates to:
  /// **'This document has no original pages to re-filter.'**
  String get serviceNoOriginalsToFilter;

  /// No original to restore
  ///
  /// In en, this message translates to:
  /// **'This page has no original to restore.'**
  String get serviceNoOriginalToRestore;

  /// No pages captured
  ///
  /// In en, this message translates to:
  /// **'No pages were captured.'**
  String get serviceNoPagesCaptured;

  /// Need one page error
  ///
  /// In en, this message translates to:
  /// **'A document needs at least one page.'**
  String get serviceNeedAtLeastOnePage;

  /// Nothing to merge error
  ///
  /// In en, this message translates to:
  /// **'Nothing to merge.'**
  String get serviceNothingToMerge;

  /// Split selection error
  ///
  /// In en, this message translates to:
  /// **'Select some, but not all, pages to split.'**
  String get serviceSplitSelectionInvalid;

  /// Delete last page error
  ///
  /// In en, this message translates to:
  /// **'Delete the whole document instead.'**
  String get serviceDeleteWholeDocInstead;

  /// Backup missing error
  ///
  /// In en, this message translates to:
  /// **'Backup is no longer available.'**
  String get serviceBackupUnavailable;

  /// Export Word no text error
  ///
  /// In en, this message translates to:
  /// **'No text was found. Try the Black & white filter, or use “Word (page pictures)”.'**
  String get exportNoTextWord;

  /// Export Excel no text error
  ///
  /// In en, this message translates to:
  /// **'No table or text was found on these pages.'**
  String get exportNoTextExcel;

  /// Export plain text no text error
  ///
  /// In en, this message translates to:
  /// **'No text was found.'**
  String get exportNoTextPlain;

  /// Excel worksheet name
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String exportExcelSheetName(int number);

  /// Import no data
  ///
  /// In en, this message translates to:
  /// **'This file has no data.'**
  String get importFileNoData;

  /// Import enhancing status
  ///
  /// In en, this message translates to:
  /// **'Enhancing image…'**
  String get importEnhancingImage;

  /// Old office format error
  ///
  /// In en, this message translates to:
  /// **'Old .{ext} files cannot be opened here. Open it in its app and save it as .{newExt} first.'**
  String importOldOfficeUnsupported(String ext, String newExt);

  /// Unsupported extension error
  ///
  /// In en, this message translates to:
  /// **'.{ext} files are not supported yet.'**
  String importUnsupportedExt(String ext);

  /// Import empty file
  ///
  /// In en, this message translates to:
  /// **'This file is empty.'**
  String get importFileEmpty;

  /// Converting to PDF status
  ///
  /// In en, this message translates to:
  /// **'Converting to PDF…'**
  String get importConvertingPdf;

  /// PDF has no pages
  ///
  /// In en, this message translates to:
  /// **'This PDF has no pages.'**
  String get importPdfNoPages;

  /// PDF too many pages
  ///
  /// In en, this message translates to:
  /// **'This PDF has {count} pages; the limit is {max}. Split it into smaller files first.'**
  String importPdfTooManyPages(int count, int max);

  /// Reading PDF page status
  ///
  /// In en, this message translates to:
  /// **'Reading page {current} of {total}…'**
  String importReadingPdfPage(int current, int total);

  /// Could not read PDF page
  ///
  /// In en, this message translates to:
  /// **'Could not read page {number} of the PDF.'**
  String importPdfPageFailed(int number);

  /// Incoming old office file
  ///
  /// In en, this message translates to:
  /// **'“{name}” is an old .{ext} file. Save it as .{newExt} first, then open it again.'**
  String incomingOldOffice(String name, String ext, String newExt);

  /// Incoming unsupported type
  ///
  /// In en, this message translates to:
  /// **'“{name}” is not a file type {appName} can open.'**
  String incomingUnsupportedType(String name, String appName);

  /// Empty PPTX slide note
  ///
  /// In en, this message translates to:
  /// **'(no text on this slide)'**
  String get officeEmptySlide;

  /// Table block part heading
  ///
  /// In en, this message translates to:
  /// **'{name} (part {part} of {total})'**
  String officePartOfTotal(String name, int part, int total);

  /// Table row limit notice
  ///
  /// In en, this message translates to:
  /// **'… rows after {max} are not shown'**
  String officeRowsTruncated(int max);

  /// Default sheet name
  ///
  /// In en, this message translates to:
  /// **'Sheet {number}'**
  String officeDefaultSheetName(int number);

  /// Office file too large
  ///
  /// In en, this message translates to:
  /// **'This file is too large to convert on the device.'**
  String get officeFileTooLarge;

  /// Office part damaged
  ///
  /// In en, this message translates to:
  /// **'Part of this file is damaged or too large to read.'**
  String get officePartDamaged;

  /// Office empty/damaged
  ///
  /// In en, this message translates to:
  /// **'This {kind} file is empty or damaged.'**
  String officePackageEmpty(String kind);

  /// Office password protected
  ///
  /// In en, this message translates to:
  /// **'This {kind} file is password-protected or in an old format. Remove the password, or save it in the newer format, then try again.'**
  String officePasswordProtected(String kind);

  /// Office invalid file
  ///
  /// In en, this message translates to:
  /// **'This is not a valid {kind} file.'**
  String officeInvalidFile(String kind);

  /// Office damaged file
  ///
  /// In en, this message translates to:
  /// **'This {kind} file is damaged and cannot be read.'**
  String officeDamagedFile(String kind);

  /// PPTX no slides
  ///
  /// In en, this message translates to:
  /// **'No slides were found in this presentation.'**
  String get officeNoSlides;

  /// PPTX too many slides
  ///
  /// In en, this message translates to:
  /// **'This presentation has {count} slides; the limit is {max}.'**
  String officeTooManySlides(int count, int max);

  /// PPTX no text
  ///
  /// In en, this message translates to:
  /// **'No text was found on these slides. They may contain only pictures.'**
  String get officeNoSlideText;

  /// Invalid Excel file
  ///
  /// In en, this message translates to:
  /// **'This is not a valid Excel file.'**
  String get officeInvalidExcel;

  /// Excel empty workbook
  ///
  /// In en, this message translates to:
  /// **'No data was found in this workbook.'**
  String get officeNoWorkbookData;

  /// Privacy Policy title
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy for {appName}'**
  String privacyTitle(String appName);

  /// Privacy Policy intro
  ///
  /// In en, this message translates to:
  /// **'{appName} (the \"app\") is a document scanner that works on your device. It is published by Neoh Kai Zhi, an individual developer based in Malaysia (\"we\", \"us\", or \"our\"). This Privacy Policy explains what the app does with your information. In short: there are no accounts, no ads, no analytics and no tracking, and the app has no servers that receive your documents.'**
  String privacyIntro(String appName);

  /// Privacy S1 title
  ///
  /// In en, this message translates to:
  /// **'What Stays on Your Device'**
  String get privacyS1Title;

  /// Privacy S1 L1
  ///
  /// In en, this message translates to:
  /// **'{appName} keeps the following in its private app storage on your phone:'**
  String privacyS1L1(String appName);

  /// Privacy S1 L2
  ///
  /// In en, this message translates to:
  /// **'• The photos and pages you scan or import, including ID cards, contracts and anything else you choose to scan.'**
  String get privacyS1L2;

  /// Privacy S1 L3
  ///
  /// In en, this message translates to:
  /// **'• Text recognised from your pages (OCR) and the search index built from it.'**
  String get privacyS1L3;

  /// Privacy S1 L4
  ///
  /// In en, this message translates to:
  /// **'• Signatures you draw.'**
  String get privacyS1L4;

  /// Privacy S1 L5
  ///
  /// In en, this message translates to:
  /// **'• Document titles, favourites and your settings, such as theme, camera options and sort order.'**
  String get privacyS1L5;

  /// Privacy S1 L6
  ///
  /// In en, this message translates to:
  /// **'• A record of which version of these documents you accepted, and when; that you confirmed you are 13 or older (only that yes, never your age or birthdate); and whether you finished the intro.'**
  String get privacyS1L6;

  /// Privacy S1 L7
  ///
  /// In en, this message translates to:
  /// **'We cannot see, receive or recover any of this.'**
  String get privacyS1L7;

  /// Privacy S2 title
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get privacyS2Title;

  /// Privacy S2 L1
  ///
  /// In en, this message translates to:
  /// **'• **Camera:** used only to scan documents. No audio is recorded.'**
  String get privacyS2L1;

  /// Privacy S2 L2
  ///
  /// In en, this message translates to:
  /// **'• **Photos and files:** used only when you import a photo or file, and to save a scan to your gallery when you ask the app to. On Android 9 and older, the app asks for storage write access only for that \"save to gallery\" action.'**
  String get privacyS2L2;

  /// Privacy S2 L3
  ///
  /// In en, this message translates to:
  /// **'The app does not use your location, contacts or microphone.'**
  String get privacyS2L3;

  /// Privacy S3 title
  ///
  /// In en, this message translates to:
  /// **'No Accounts, Ads, Analytics or Tracking'**
  String get privacyS3Title;

  /// Privacy S3 L1
  ///
  /// In en, this message translates to:
  /// **'{appName} has no accounts or sign-in, shows no ads, and contains no advertising, analytics, crash-reporting or attribution components. It does not build a profile of you and does not track you across apps or websites.'**
  String privacyS3L1(String appName);

  /// Privacy S4 title
  ///
  /// In en, this message translates to:
  /// **'Third-Party Components'**
  String get privacyS4Title;

  /// Privacy S4 L1
  ///
  /// In en, this message translates to:
  /// **'• **Google ML Kit text recognition** reads the text on your pages on your device, using models bundled in the app. {appName} does not send your images or recognised text to Google or anyone else.'**
  String privacyS4L1(String appName);

  /// Privacy S4 L2
  ///
  /// In en, this message translates to:
  /// **'• **Diagnostics:** Google documents that the ML Kit SDK may send diagnostic information to Google over HTTPS: device information such as manufacturer, model and operating system version, app information such as package name and version, performance metrics, and per-installation identifiers that are not intended to identify you or your device. This is not your document content.'**
  String get privacyS4L2;

  /// Privacy S4 L3
  ///
  /// In en, this message translates to:
  /// **'• **Android:** release builds of {appName} do not request network permission, so this diagnostic traffic cannot be sent.'**
  String privacyS4L3(String appName);

  /// Privacy S4 L4
  ///
  /// In en, this message translates to:
  /// **'• **iPhone and iPad:** the operating system does not let an app switch its network access off, so ML Kit may send the diagnostics described above. Google describes its practices at developers.google.com/ml-kit/ios-data-disclosure and developers.google.com/ml-kit/android-data-disclosure.'**
  String get privacyS4L4;

  /// Privacy S4 L5
  ///
  /// In en, this message translates to:
  /// **'We do not receive any of this information.'**
  String get privacyS4L5;

  /// Privacy S5 title
  ///
  /// In en, this message translates to:
  /// **'Home Screen Widgets'**
  String get privacyS5Title;

  /// Privacy S5 L1
  ///
  /// In en, this message translates to:
  /// **'The widgets show how many documents you have, your favourites and the date of your last scan. The \"Recent scans\" widget also shows the titles and page counts of your latest documents on your home screen, where other people may see them. If a title is sensitive, rename the document or do not add that widget.'**
  String get privacyS5L1;

  /// Privacy S5 L2
  ///
  /// In en, this message translates to:
  /// **'Widget data stays on your device and is shared only between {appName} and its own widgets.'**
  String privacyS5L2(String appName);

  /// Privacy S6 title
  ///
  /// In en, this message translates to:
  /// **'Sharing and Exporting'**
  String get privacyS6Title;

  /// Privacy S6 L1
  ///
  /// In en, this message translates to:
  /// **'Nothing leaves your device unless you export or share it. When you share a PDF or image, it goes to the app you pick in the system share sheet, and that app\'s own privacy policy applies. {appName} does not see where you send it.'**
  String privacyS6L1(String appName);

  /// Privacy S6 L2
  ///
  /// In en, this message translates to:
  /// **'Tapping the email button in the app opens your email app with a new message to the address in the Contact section. Nothing is sent until you send it yourself.'**
  String get privacyS6L2;

  /// Privacy S7 title
  ///
  /// In en, this message translates to:
  /// **'Backups, Retention and Deletion'**
  String get privacyS7Title;

  /// Privacy S7 L1
  ///
  /// In en, this message translates to:
  /// **'• Documents are kept until you delete them or uninstall the app. Deleting a document removes its files from the app. A recoverable copy may stay in temporary storage for a few hours so that Undo works, and is then cleaned up automatically.'**
  String get privacyS7L1;

  /// Privacy S7 L2
  ///
  /// In en, this message translates to:
  /// **'• Uninstalling the app deletes everything it stored.'**
  String get privacyS7L2;

  /// Privacy S7 L3
  ///
  /// In en, this message translates to:
  /// **'• The app\'s data is excluded from cloud and device backups on both Android and iOS. If you lose, reset or replace your phone, or uninstall the app, your scans cannot be restored. Export or share copies of anything you need to keep.'**
  String get privacyS7L3;

  /// Privacy S7 L4
  ///
  /// In en, this message translates to:
  /// **'• Settings, then \"Delete all my data\" removes all documents, signatures and settings from the app at once. That includes the record of your acceptance, so the app asks you to accept these documents again. It cannot be undone.'**
  String get privacyS7L4;

  /// Privacy S7 L5
  ///
  /// In en, this message translates to:
  /// **'• Because we hold no data about you on any server, there is nothing for us to access, correct or delete on your behalf. You can do all of that yourself in the app.'**
  String get privacyS7L5;

  /// Privacy S8 title
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get privacyS8Title;

  /// Privacy S8 L1
  ///
  /// In en, this message translates to:
  /// **'Your documents sit in the app\'s private storage, protected by your phone\'s operating system and, if you have set one, your screen lock and device encryption. {appName} does not add its own encryption on top.'**
  String privacyS8L1(String appName);

  /// Privacy S8 L2
  ///
  /// In en, this message translates to:
  /// **'Documents such as IDs are sensitive: use a screen lock and be careful where you share exported copies. No method of storage is completely secure, and we cannot guarantee absolute security.'**
  String get privacyS8L2;

  /// Privacy S9 title
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get privacyS9Title;

  /// Privacy S9 L1
  ///
  /// In en, this message translates to:
  /// **'{appName} is not directed at children under 13, and we do not knowingly collect personal information from anyone. The app asks you to confirm that you are 13 or older. That answer is self-declared: the app cannot check it, and it keeps only your yes, not your age or birthdate.'**
  String privacyS9L1(String appName);

  /// Privacy S10 title
  ///
  /// In en, this message translates to:
  /// **'Changes to This Policy'**
  String get privacyS10Title;

  /// Privacy S10 L1
  ///
  /// In en, this message translates to:
  /// **'If the app\'s behaviour changes in a way that affects this policy, for example by adding a feature that sends data off your device, we will update this policy before that version is released and change the \"Last Updated\" date. If the change matters, the app will ask you to accept the new version before you continue.'**
  String get privacyS10L1;

  /// Privacy S11 title
  ///
  /// In en, this message translates to:
  /// **'Contact Information'**
  String get privacyS11Title;

  /// Privacy S11 L1
  ///
  /// In en, this message translates to:
  /// **'If you have questions about this Privacy Policy, please contact us at:'**
  String get privacyS11L1;

  /// Privacy S11 L2
  ///
  /// In en, this message translates to:
  /// **'• **Publisher:** Neoh Kai Zhi (individual developer)'**
  String get privacyS11L2;

  /// Privacy S11 L3
  ///
  /// In en, this message translates to:
  /// **'• **Email:** {email}'**
  String privacyS11L3(String email);

  /// Privacy S11 L4
  ///
  /// In en, this message translates to:
  /// **'Please do not email scanned documents or other personal information.'**
  String get privacyS11L4;

  /// Terms title
  ///
  /// In en, this message translates to:
  /// **'Terms of Service for {appName}'**
  String termsTitle(String appName);

  /// Terms intro
  ///
  /// In en, this message translates to:
  /// **'Welcome to {appName}. {appName} is published by Neoh Kai Zhi, an individual developer based in Malaysia (\"we\", \"us\", or \"our\"). Please read these Terms of Service (\"Terms\") carefully before using the application. By downloading, accessing, or using {appName}, you acknowledge that you have read and understood these Terms. If you do not agree with these Terms, please do not use the application.'**
  String termsIntro(String appName);

  /// Terms S1 title
  ///
  /// In en, this message translates to:
  /// **'About the App'**
  String get termsS1Title;

  /// Terms S1 L1
  ///
  /// In en, this message translates to:
  /// **'{appName} is a document scanner. It finds page edges, straightens and enhances photos, recognises text, adds signatures and exports PDFs and other files, all on your device. It has no accounts and no cloud service. It is published by Neoh Kai Zhi, an individual developer.'**
  String termsS1L1(String appName);

  /// Terms S2 title
  ///
  /// In en, this message translates to:
  /// **'Eligibility'**
  String get termsS2Title;

  /// Terms S2 L1
  ///
  /// In en, this message translates to:
  /// **'You must be at least 13 years old to use {appName}. The app asks you to confirm this when you first accept these Terms. The answer is self-declared and is not verified, and the app keeps only your yes, not your age or birthdate.'**
  String termsS2L1(String appName);

  /// Terms S3 title
  ///
  /// In en, this message translates to:
  /// **'Your Content'**
  String get termsS3Title;

  /// Terms S3 L1
  ///
  /// In en, this message translates to:
  /// **'You own your documents. {appName} does not upload them, we receive no copy, and we claim no rights over them. You are responsible for the content you scan, store and share.'**
  String termsS3L1(String appName);

  /// Terms S4 title
  ///
  /// In en, this message translates to:
  /// **'Acceptable Use'**
  String get termsS4Title;

  /// Terms S4 L1
  ///
  /// In en, this message translates to:
  /// **'You agree not to use {appName} to:'**
  String termsS4L1(String appName);

  /// Terms S4 L2
  ///
  /// In en, this message translates to:
  /// **'• Scan, copy or alter documents you have no right to copy, or to forge, falsify or tamper with identity documents, certificates or official records.'**
  String get termsS4L2;

  /// Terms S4 L3
  ///
  /// In en, this message translates to:
  /// **'• Infringe the copyright, privacy or other rights of others.'**
  String get termsS4L3;

  /// Terms S4 L4
  ///
  /// In en, this message translates to:
  /// **'• Break any law that applies to you.'**
  String get termsS4L4;

  /// Terms S4 L5
  ///
  /// In en, this message translates to:
  /// **'The ID card mode is meant for making copies you are entitled to make. When you share a copy of an ID, consider adding the watermark option and share it only with the party that needs it.'**
  String get termsS4L5;

  /// Terms S5 title
  ///
  /// In en, this message translates to:
  /// **'Your Responsibility for Your Data'**
  String get termsS5Title;

  /// Terms S5 L1
  ///
  /// In en, this message translates to:
  /// **'{appName} stores documents only on your device and excludes them from backups (see the Privacy Policy). If you lose, reset or replace your phone, or uninstall the app, your documents are gone and cannot be recovered. Export or share copies of anything important.'**
  String termsS5L1(String appName);

  /// Terms S5 L2
  ///
  /// In en, this message translates to:
  /// **'You are also responsible for securing your device, for example with a screen lock.'**
  String get termsS5L2;

  /// Terms S6 title
  ///
  /// In en, this message translates to:
  /// **'Accuracy of Scans and Text Recognition'**
  String get termsS6Title;

  /// Terms S6 L1
  ///
  /// In en, this message translates to:
  /// **'Edge detection, image enhancement and text recognition are automatic and can make mistakes. Check scanned pages and recognised text before relying on them for anything important, such as legal, financial or medical purposes.'**
  String get termsS6L1;

  /// Terms S6 L2
  ///
  /// In en, this message translates to:
  /// **'Whether a scan is accepted as a valid copy is decided by the organisation you give it to, not by {appName}.'**
  String termsS6L2(String appName);

  /// Terms S7 title
  ///
  /// In en, this message translates to:
  /// **'Licence and Ownership'**
  String get termsS7Title;

  /// Terms S7 L1
  ///
  /// In en, this message translates to:
  /// **'You may install and use {appName} for your own personal or business use. Do not copy, resell or redistribute the app or remove notices from it, except as applicable law allows.'**
  String termsS7L1(String appName);

  /// Terms S7 L2
  ///
  /// In en, this message translates to:
  /// **'{appName} includes third-party open-source components under their own licences, listed in the app under Settings, Open-source licences.'**
  String termsS7L2(String appName);

  /// Terms S8 title
  ///
  /// In en, this message translates to:
  /// **'Disclaimer of Warranties'**
  String get termsS8Title;

  /// Terms S8 L1
  ///
  /// In en, this message translates to:
  /// **'{appName} is provided on an **\"AS IS\"** and **\"AS AVAILABLE\"** basis, to the maximum extent permitted by applicable law.'**
  String termsS8L1(String appName);

  /// Terms S8 L2
  ///
  /// In en, this message translates to:
  /// **'We do not guarantee that:'**
  String get termsS8L2;

  /// Terms S8 L3
  ///
  /// In en, this message translates to:
  /// **'• The application will meet your specific requirements.'**
  String get termsS8L3;

  /// Terms S8 L4
  ///
  /// In en, this message translates to:
  /// **'• The application will always be available, uninterrupted, secure, or error-free.'**
  String get termsS8L4;

  /// Terms S8 L5
  ///
  /// In en, this message translates to:
  /// **'• Scans, enhancements, exports or recognised text will always be complete, accurate or suitable for a particular purpose.'**
  String get termsS8L5;

  /// Terms S9 title
  ///
  /// In en, this message translates to:
  /// **'Limitation of Liability'**
  String get termsS9Title;

  /// Terms S9 L1
  ///
  /// In en, this message translates to:
  /// **'To the maximum extent permitted by applicable law, we will not be responsible for losses or damages arising from or related to your use of, or inability to use, the application.'**
  String termsS9L1(String appName);

  /// Terms S9 L2
  ///
  /// In en, this message translates to:
  /// **'This includes, to the extent permitted by law, losses or consequences arising from:'**
  String get termsS9L2;

  /// Terms S9 L3
  ///
  /// In en, this message translates to:
  /// **'• Lost, deleted or unrecoverable documents, including after a device is lost, reset or replaced.'**
  String get termsS9L3;

  /// Terms S9 L4
  ///
  /// In en, this message translates to:
  /// **'• Reliance on scans or recognised text that turn out to be inaccurate or incomplete.'**
  String get termsS9L4;

  /// Terms S9 L5
  ///
  /// In en, this message translates to:
  /// **'• Sharing a document with another app or person.'**
  String get termsS9L5;

  /// Terms S9 L6
  ///
  /// In en, this message translates to:
  /// **'• Device, operating system or storage problems outside our control.'**
  String get termsS9L6;

  /// Terms S9 L7
  ///
  /// In en, this message translates to:
  /// **'Nothing in these Terms is intended to exclude or limit any liability or legal right that cannot lawfully be excluded or limited under applicable law.'**
  String get termsS9L7;

  /// Terms S10 title
  ///
  /// In en, this message translates to:
  /// **'App Modifications & Discontinuation'**
  String get termsS10Title;

  /// Terms S10 L1
  ///
  /// In en, this message translates to:
  /// **'We may modify, update, suspend, restrict, or discontinue any feature or functionality of {appName} at any time, and we are not obligated to maintain any particular feature indefinitely.'**
  String termsS10L1(String appName);

  /// Terms S11 title
  ///
  /// In en, this message translates to:
  /// **'Changes to These Terms'**
  String get termsS11Title;

  /// Terms S11 L1
  ///
  /// In en, this message translates to:
  /// **'We may update these Terms from time to time. When changes are made, the updated Terms will be made available within the app and the \"Last Updated\" date will be revised.'**
  String get termsS11L1;

  /// Terms S11 L2
  ///
  /// In en, this message translates to:
  /// **'If the Terms change in a way that matters, the app will ask you to accept the new version before you continue, and it keeps a record of the version you accepted.'**
  String get termsS11L2;

  /// Terms S11 L3
  ///
  /// In en, this message translates to:
  /// **'If you continue to use {appName} after updated Terms have been made available, your use of the application will be subject to the updated Terms, to the extent permitted by applicable law.'**
  String termsS11L3(String appName);

  /// Terms S12 title
  ///
  /// In en, this message translates to:
  /// **'Governing Law'**
  String get termsS12Title;

  /// Terms: which language version applies
  ///
  /// In en, this message translates to:
  /// **'Translations of these Terms and of the Privacy Policy are provided for convenience. If a translation differs from the English version, the English version applies, unless the law where you live says otherwise.'**
  String get termsS12L2;

  /// Terms S12 L1
  ///
  /// In en, this message translates to:
  /// **'These Terms are governed by the laws of Malaysia, except where the mandatory consumer protection laws of your own country override this and give you additional rights.'**
  String get termsS12L1;

  /// Terms S13 title
  ///
  /// In en, this message translates to:
  /// **'Contact Information'**
  String get termsS13Title;

  /// Terms S13 L1
  ///
  /// In en, this message translates to:
  /// **'If you have questions, concerns, or feedback regarding these Terms of Service or the operation of {appName}, please contact us at:'**
  String termsS13L1(String appName);

  /// Terms S13 L2
  ///
  /// In en, this message translates to:
  /// **'• **Publisher:** Neoh Kai Zhi (individual developer)'**
  String get termsS13L2;

  /// Terms S13 L3
  ///
  /// In en, this message translates to:
  /// **'• **Email:** {email}'**
  String termsS13L3(String email);

  /// Standard OK confirmation button label
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Fallback ErrorWidget message in debug mode with technical detail
  ///
  /// In en, this message translates to:
  /// **'This part of the screen could not be shown.\n\n{detail}'**
  String errorWidgetDebug(String detail);

  /// Fallback ErrorWidget message in release mode
  ///
  /// In en, this message translates to:
  /// **'This part of the screen could not be shown. Go back and try again.'**
  String get errorWidgetRelease;

  /// Formats an error summary prefix with its localized reason
  ///
  /// In en, this message translates to:
  /// **'{prefix}: {reason}'**
  String errorWithReason(String prefix, String reason);

  /// Subtitle under document title showing page count, filter, and date
  ///
  /// In en, this message translates to:
  /// **'{pages}, {filter}, {date}'**
  String docMetaSubtitle(String pages, String filter, String date);

  /// Default document title generated when saving a composed ID card scan
  ///
  /// In en, this message translates to:
  /// **'{template} {date}, {time}'**
  String idDefaultDocTitle(String template, String date, String time);

  /// Snackbar countdown shown while tapping the version label to unlock developer options
  ///
  /// In en, this message translates to:
  /// **'{remaining, plural, =1{One more tap to toggle developer options.} other{{remaining} more taps to toggle developer options.}}'**
  String aboutDevTapCountdown(int remaining);

  /// Snackbar shown after resetting developer options to defaults
  ///
  /// In en, this message translates to:
  /// **'Options reset'**
  String get devOptionsResetSnack;

  /// Subtitle under the master Developer options switch
  ///
  /// In en, this message translates to:
  /// **'Turning off resets every option.'**
  String get devTurnOffSubtitle;

  /// Section header on Developer options screen for page detection settings
  ///
  /// In en, this message translates to:
  /// **'Detection'**
  String get devSectionDetection;

  /// Toggle title for using the ML page segmentation model
  ///
  /// In en, this message translates to:
  /// **'Learned page model'**
  String get devLearnedModelTitle;

  /// Toggle subtitle explaining the learned page model fallback behavior
  ///
  /// In en, this message translates to:
  /// **'Finds the page first; the classical detector is the fallback.'**
  String get devLearnedModelSubtitle;

  /// Setting title for choosing inference thread count
  ///
  /// In en, this message translates to:
  /// **'Model threads'**
  String get devModelThreads;

  /// Toggle title for running the learned model in camera live preview
  ///
  /// In en, this message translates to:
  /// **'Model in live preview'**
  String get devLiveModelTitle;

  /// Toggle subtitle for live camera preview model
  ///
  /// In en, this message translates to:
  /// **'The camera outline uses the same model.'**
  String get devLiveModelSubtitle;

  /// Setting title for background import worker count
  ///
  /// In en, this message translates to:
  /// **'Workers'**
  String get devWorkersTitle;

  /// Hint showing the automatically selected number of import workers
  ///
  /// In en, this message translates to:
  /// **'Auto = {count}'**
  String devWorkersAutoHint(int count);

  /// Toggle title for hardware/native photo decoding and encoding
  ///
  /// In en, this message translates to:
  /// **'Native photo codec'**
  String get devNativeCodecTitle;

  /// Toggle subtitle for native photo codec
  ///
  /// In en, this message translates to:
  /// **'The phone decodes and encodes photos (Android).'**
  String get devNativeCodecSubtitle;

  /// Toggle title for native perspective crop/warp
  ///
  /// In en, this message translates to:
  /// **'Native page cut'**
  String get devNativeWarpTitle;

  /// Toggle subtitle for native perspective page warp
  ///
  /// In en, this message translates to:
  /// **'The phone cuts the page from the full photo.'**
  String get devNativeWarpSubtitle;

  /// Toggle title for showing per-stage import timing summary
  ///
  /// In en, this message translates to:
  /// **'Timing summary'**
  String get devTimingTitle;

  /// Toggle subtitle for import timing summary
  ///
  /// In en, this message translates to:
  /// **'Time per stage after an import.'**
  String get devTimingSubtitle;

  /// Navigation row title opening the internal detector benchmark tool
  ///
  /// In en, this message translates to:
  /// **'Detector benchmark'**
  String get devDetectorBenchmarkTitle;

  /// Navigation row subtitle for the detector benchmark tool
  ///
  /// In en, this message translates to:
  /// **'Label photos, measure detectors'**
  String get devDetectorBenchmarkSubtitle;

  /// Title for the model inference speed test row and dialog
  ///
  /// In en, this message translates to:
  /// **'Model speed'**
  String get devModelSpeedTitle;

  /// Placeholder subtitle shown while checking the model file on disk
  ///
  /// In en, this message translates to:
  /// **'Checking model file…'**
  String get devCheckingModel;

  /// Subtitle shown when no ML model file is loaded
  ///
  /// In en, this message translates to:
  /// **'No model file'**
  String get devNoModelFile;

  /// Subtitle showing the loaded model file size in megabytes
  ///
  /// In en, this message translates to:
  /// **'Model file · {mb} MB'**
  String devModelFileSize(String mb);

  /// Subtitle shown when the model file cannot be stat/read
  ///
  /// In en, this message translates to:
  /// **'Model file unreadable'**
  String get devModelFileUnreadable;

  /// Action row title to reload the bundled or override TFLite model
  ///
  /// In en, this message translates to:
  /// **'Reload model'**
  String get devReloadModelTitle;

  /// Action row subtitle for reloading the page model
  ///
  /// In en, this message translates to:
  /// **'Use the newest bundled or override model now'**
  String get devReloadModelSubtitle;

  /// Snackbar message shown while reloading the page model
  ///
  /// In en, this message translates to:
  /// **'Loading the model…'**
  String get devLoadingModel;

  /// Snackbar message shown while measuring model inference speed
  ///
  /// In en, this message translates to:
  /// **'Measuring…'**
  String get devMeasuring;

  /// Error message shown when the model speed test cannot open the TFLite model
  ///
  /// In en, this message translates to:
  /// **'The model could not be opened (missing, damaged or not supported on this phone).'**
  String get devModelOpenFailed;

  /// Error message shown when the model speed test throws an exception
  ///
  /// In en, this message translates to:
  /// **'The measurement failed: {error}'**
  String devMeasureFailed(String error);

  /// Notice when more files than the limit are shared at once
  ///
  /// In en, this message translates to:
  /// **'Only the first {count} files were opened.'**
  String incomingTooManyFiles(int count);

  /// Notice when a shared item is not a content URI file
  ///
  /// In en, this message translates to:
  /// **'“{name}” was not shared as a file, so it cannot be opened.'**
  String incomingNotSharedAsFile(String name);

  /// Notice when a shared file exceeds the 100 MB limit
  ///
  /// In en, this message translates to:
  /// **'“{name}” is larger than 100 MB.'**
  String incomingFileTooLarge(String name);

  /// Notice when a share batch exceeds the 300 MB limit
  ///
  /// In en, this message translates to:
  /// **'“{name}” would go over the 300 MB limit for one share.'**
  String incomingShareTooLarge(String name);

  /// Notice when a shared file cannot be read
  ///
  /// In en, this message translates to:
  /// **'“{name}” could not be read.'**
  String incomingCouldNotRead(String name);

  /// Notice when shared plain text cannot be saved to a temp file
  ///
  /// In en, this message translates to:
  /// **'The shared text could not be opened.'**
  String get incomingSharedTextFailed;

  /// Default document title for text shared from another app
  ///
  /// In en, this message translates to:
  /// **'Shared text'**
  String get incomingSharedTextName;

  /// Short error phrase when device storage is full
  ///
  /// In en, this message translates to:
  /// **'not enough storage space'**
  String get errorNotEnoughSpace;

  /// Short error phrase when no viewer app is installed
  ///
  /// In en, this message translates to:
  /// **'no app found to open this file'**
  String get errorNoAppToOpen;

  /// Short error phrase when a file is missing
  ///
  /// In en, this message translates to:
  /// **'the file could not be found'**
  String get errorFileNotFound;

  /// Short error phrase when permission is denied
  ///
  /// In en, this message translates to:
  /// **'permission was denied'**
  String get errorPermissionDenied;

  /// Short error phrase when the OS file picker cannot open
  ///
  /// In en, this message translates to:
  /// **'could not open the system file picker'**
  String get errorNoFilePicker;

  /// Fallback base filename when a document title has no safe characters
  ///
  /// In en, this message translates to:
  /// **'document'**
  String get defaultDocumentFileName;

  /// Consent privacy bullet shown on iOS disclosing ML Kit diagnostics
  ///
  /// In en, this message translates to:
  /// **'No accounts, ads, or tracking. On iOS, Google ML Kit text recognition may send basic diagnostics to Google (never your documents).'**
  String get consentPointNoTrackingIos;

  /// Confirmation body when deleting selected pages in Manage pages with Undo support
  ///
  /// In en, this message translates to:
  /// **'The selected pages will be removed from this document. You can undo this right after.'**
  String get pageManagerDeleteUndoNote;

  /// Button label to enter multi-select mode
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get commonSelect;

  /// Status message shown while cancelling an in-progress import
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get commonCancelling;

  /// Snackbar message when the user cancels a document import
  ///
  /// In en, this message translates to:
  /// **'Import cancelled'**
  String get homeImportCancelled;

  /// Tooltip and semantics label for camera flash when off
  ///
  /// In en, this message translates to:
  /// **'Flash: off'**
  String get cameraFlashOff;

  /// Tooltip and semantics label for camera flash when set to auto
  ///
  /// In en, this message translates to:
  /// **'Flash: auto'**
  String get cameraFlashAuto;

  /// Tooltip and semantics label for camera flash when on/torch
  ///
  /// In en, this message translates to:
  /// **'Flash: on'**
  String get cameraFlashOn;

  /// Accessible name for the top-left crop handle
  ///
  /// In en, this message translates to:
  /// **'Top-left corner'**
  String get cropCornerTopLeft;

  /// Accessible name for the top-right crop handle
  ///
  /// In en, this message translates to:
  /// **'Top-right corner'**
  String get cropCornerTopRight;

  /// Accessible name for the bottom-right crop handle
  ///
  /// In en, this message translates to:
  /// **'Bottom-right corner'**
  String get cropCornerBottomRight;

  /// Accessible name for the bottom-left crop handle
  ///
  /// In en, this message translates to:
  /// **'Bottom-left corner'**
  String get cropCornerBottomLeft;

  /// Semantic description of a crop corner handle position
  ///
  /// In en, this message translates to:
  /// **'{corner}, {x}% from left, {y}% from top'**
  String cropCornerSemantics(String corner, int x, int y);

  /// Custom semantics action to nudge a crop corner left
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get cropMoveLeft;

  /// Custom semantics action to nudge a crop corner right
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get cropMoveRight;

  /// Custom semantics action to nudge a crop corner up
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get cropMoveUp;

  /// Custom semantics action to nudge a crop corner down
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get cropMoveDown;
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
      <String>['en', 'ms', 'ta', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ms':
      return AppLocalizationsMs();
    case 'ta':
      return AppLocalizationsTa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

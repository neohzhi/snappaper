// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appTitle => 'Snappaper';

  @override
  String get commonCancel => 'ரத்து';

  @override
  String get commonDone => 'முடிந்தது';

  @override
  String get commonSave => 'சேமி';

  @override
  String get commonDelete => 'நீக்கு';

  @override
  String get commonUndo => 'செயல்தவிர்';

  @override
  String get commonRedo => 'மீண்டும் செய்';

  @override
  String get commonReset => 'மீட்டமை';

  @override
  String get commonApply => 'பயன்படுத்து';

  @override
  String get commonClose => 'மூடு';

  @override
  String get commonClear => 'அழி';

  @override
  String get commonBack => 'பின்செல்';

  @override
  String get commonNext => 'அடுத்து';

  @override
  String get commonSkip => 'தவிர்';

  @override
  String get commonTryAgain => 'மீண்டும் முயற்சி';

  @override
  String get commonMoreOptions => 'மேலும் விருப்பங்கள்';

  @override
  String get commonLoading => 'ஏற்றுகிறது';

  @override
  String get commonWorking => 'செயல்படுகிறது…';

  @override
  String get commonSaving => 'சேமிக்கிறது…';

  @override
  String get commonPreparing => 'தயாராகிறது…';

  @override
  String get commonApplying => 'பயன்படுத்துகிறது…';

  @override
  String get commonEdit => 'திருத்து';

  @override
  String get commonShare => 'பகிர்';

  @override
  String get commonCopy => 'நகலெடு';

  @override
  String get commonRemove => 'அகற்று';

  @override
  String get commonNew => 'புதியது';

  @override
  String get commonKeepEditing => 'தொடர்ந்து திருத்து';

  @override
  String get commonDiscard => 'கைவிடு';

  @override
  String get commonDiscardChangesTitle => 'மாற்றங்களைக் கைவிடவா?';

  @override
  String get commonDiscardChangesMessage =>
      'உங்கள் மாற்றங்கள் பயன்படுத்தப்படவில்லை.';

  @override
  String get commonDiscardUnsavedMessage =>
      'உங்கள் மாற்றங்கள் சேமிக்கப்படவில்லை.';

  @override
  String get commonCopiedToClipboard => 'கிளிப்போர்டில் நகலெடுக்கப்பட்டது';

  @override
  String get commonSelectAll => 'அனைத்தையும் தேர்';

  @override
  String get commonDeselectAll => 'தேர்வை நீக்கு';

  @override
  String commonSelectedCount(int count) {
    return '$count தேர்ந்தெடுக்கப்பட்டது';
  }

  @override
  String commonPageIndexOfTotal(int current, int total) {
    return 'பக்கம் $current / $total';
  }

  @override
  String commonPageNumber(int number) {
    return 'பக்கம் $number';
  }

  @override
  String commonWasPageNumber(int number) {
    return 'முன்பு பக்கம் $number';
  }

  @override
  String commonActiveLabel(String label) {
    return '$label, செயலில்';
  }

  @override
  String get commonPreviousPage => 'முந்தைய பக்கம்';

  @override
  String get commonNextPage => 'அடுத்த பக்கம்';

  @override
  String get commonCompare => 'ஒப்பிடு';

  @override
  String get commonCompareOriginal => 'அசலுடன் ஒப்பிடு';

  @override
  String get commonReview => 'மதிப்பாய்வு';

  @override
  String get commonAll => 'அனைத்தும்';

  @override
  String get commonPages => 'பக்கங்கள்';

  @override
  String commonOfTotal(int selected, int total) {
    return '$selected / $total';
  }

  @override
  String get commonScan => 'ஸ்கேன்';

  @override
  String get commonGallery => 'கேலரி';

  @override
  String get commonAuto => 'தானியங்கி';

  @override
  String get commonCrop => 'வெட்டு';

  @override
  String get commonFilter => 'வடிகட்டி';

  @override
  String get commonAdjust => 'சரிசெய்';

  @override
  String get commonRetake => 'மீண்டும்';

  @override
  String get commonRotateLeft => 'இடது சுழற்று';

  @override
  String get commonRotateRight => 'வலது சுழற்று';

  @override
  String get commonRename => 'பெயர் மாற்று';

  @override
  String get commonSearchHint => 'தலைப்புகள் மற்றும் ஸ்கேன் உரையைத் தேடு';

  @override
  String get commonClearSearch => 'தேடலை அழி';

  @override
  String get commonSaveToDevice => 'சாதனத்தில் சேமி';

  @override
  String get commonSaveInProgress => 'சேமிப்பு ஏற்கனவே நடைபெறுகிறது.';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பக்கங்கள்',
      one: '1 பக்கம்',
    );
    return '$_temp0';
  }

  @override
  String resultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count முடிவுகள்',
      one: '1 முடிவு',
    );
    return '$_temp0';
  }

  @override
  String dateToday(String time) {
    return 'இன்று, $time';
  }

  @override
  String dateYesterday(String time) {
    return 'நேற்று, $time';
  }

  @override
  String dateMonthDayTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String get errorSystem => 'கணினிப் பிழை ஏற்பட்டது';

  @override
  String get errorFileIo => 'கோப்பைப் படிக்கவோ எழுதவோ முடியவில்லை';

  @override
  String get errorUnsupportedFormat => 'இந்தக் கோப்பு வடிவம் ஆதரிக்கப்படவில்லை';

  @override
  String get errorOutOfMemory => 'சாதன நினைவகம் முடிந்தது';

  @override
  String get errorTimeout => 'அதிக நேரம் எடுத்துக்கொண்டது';

  @override
  String get errorUnexpected =>
      'இதை முடிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get settingsTitle => 'அமைப்புகள்';

  @override
  String get settingsSectionAppearance => 'தோற்றம்';

  @override
  String get settingsTheme => 'தீம்';

  @override
  String get settingsThemeSystem => 'சாதனம்';

  @override
  String get settingsThemeLight => 'வெளிர்';

  @override
  String get settingsThemeDark => 'இருள்';

  @override
  String get settingsLanguage => 'மொழி';

  @override
  String settingsLanguageSystemSummary(String language) {
    return 'சாதன இயல்பு ($language)';
  }

  @override
  String get languagePickerTitle => 'மொழி';

  @override
  String get languageSystemDefault => 'சாதன இயல்பு';

  @override
  String languageSystemSubtitle(String language) {
    return 'சாதன மொழி ($language)';
  }

  @override
  String get languageNameEn => 'ஆங்கிலம்';

  @override
  String get languageNameMs => 'மலாய்';

  @override
  String get languageNameTa => 'தமிழ்';

  @override
  String get languageNameZhHans => 'எளிய சீனம்';

  @override
  String get languageNameZhHant => 'பாரம்பரிய சீனம்';

  @override
  String get settingsSectionCamera => 'கேமரா';

  @override
  String get settingsAutoCapture => 'தானாகப் படம்பிடி';

  @override
  String get settingsCameraQuality => 'கேமரா தரம்';

  @override
  String get settingsQualityFast => 'வேகம்';

  @override
  String get settingsQualityHd => 'HD';

  @override
  String get settingsQualityMax => 'அதிகம்';

  @override
  String get settingsQualityFastName => 'வேகம் (1080p)';

  @override
  String get settingsQualityHdName => 'HD (4K)';

  @override
  String get settingsQualityMaxName => 'அதிகபட்சம்';

  @override
  String get settingsQualityFastDesc =>
      '1080p. மென்மையான நேரடி எல்லை; சிறிய எழுத்துகள் சற்று மங்கலாக இருக்கும்.';

  @override
  String get settingsQualityHdDesc =>
      '4K. முழுப் பக்கத்திலும் தெளிவான எழுத்துகள் மற்றும் மென்மையான எல்லை. பரிந்துரைக்கப்படுகிறது.';

  @override
  String get settingsQualityMaxDesc =>
      'கேமராவின் அதிகபட்சத் தரம். சிறிய அல்லது தொலைவுப் பக்கங்களுக்கு மிகத் தெளிவு; சில கைபேசிகளில் எல்லை மெதுவாகலாம்.';

  @override
  String settingsQualityReducedNote(String chosen, String active) {
    return 'இந்தக் கைபேசியில் $chosen மெதுவாக இயங்கியதால் கேமரா $active பயன்படுத்துகிறது. மீண்டும் முயற்சிக்க $chosen தேர்ந்தெடுக்கவும்.';
  }

  @override
  String get settingsAutoAdjustQuality => 'தரத்தைத் தானாக சரிசெய்';

  @override
  String get settingsAutoAdjustQualitySubtitle =>
      'கைபேசி வேகம் குறையும்போது தரத்தைக் குறைக்கும்';

  @override
  String get settingsSectionMore => 'மேலும்';

  @override
  String get settingsHomeWidgets => 'முகப்புத் திரை விட்ஜெட்கள்';

  @override
  String get settingsAbout => 'பற்றி';

  @override
  String get settingsDeveloperOptions => 'டெவலப்பர் விருப்பங்கள்';

  @override
  String get settingsSectionYourData => 'உங்கள் தரவு';

  @override
  String get settingsDeleteAllData => 'எனது அனைத்து தரவையும் நீக்கு';

  @override
  String get settingsDeleteAllDataTitle => 'எனது அனைத்து தரவையும் நீக்கவா?';

  @override
  String get settingsDeleteAllDataMessage =>
      'இது உங்கள் சாதனத்திலிருந்து அனைத்து ஆவணங்கள், கையொப்பங்கள், அமைப்புகள் மற்றும் விதிமுறை ஒப்புதலை நீக்கும். இதை மீட்க முடியாது, காப்புப்பிரதியும் இல்லை.';

  @override
  String get settingsDeleteAllDataConfirm => 'அனைத்தையும் நீக்கு';

  @override
  String get settingsDeletingAllData => 'அனைத்து தரவும் நீக்கப்படுகிறது…';

  @override
  String get settingsDeleteAllDataError =>
      'சில தரவுகளை நீக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get aboutTitle => 'பற்றி';

  @override
  String aboutVersion(String version, String build) {
    return 'பதிப்பு $version+$build';
  }

  @override
  String get aboutVersionUnavailable => 'பதிப்பு கிடைக்கவில்லை';

  @override
  String get aboutTaglineTitle => 'உங்கள் கையடக்க ஸ்கேனர்';

  @override
  String get aboutTaglineBody =>
      'காகிதப் புகைப்படங்கள் சுத்தமான, நேரான PDF பக்கங்களாகும்.';

  @override
  String get aboutSectionFeatures => 'அம்சங்கள்';

  @override
  String get aboutFeatureCropTitle => 'தானியங்கி வெட்டு ஸ்கேன்';

  @override
  String get aboutFeatureCropDesc =>
      'அடுக்கியிருந்தாலும் நிழலிலிருந்தாலும் விளிம்புகள் கண்டறிந்து நேராக்கப்படும்.';

  @override
  String get aboutFeatureFiltersTitle => 'தூய்மை வடிகட்டிகள்';

  @override
  String get aboutFeatureFiltersDesc =>
      'நிழல் இல்லை, கருப்பு வெள்ளை, சாம்பல் நிறம்.';

  @override
  String get aboutFeatureOcrTitle => 'உரை அங்கீகாரம்';

  @override
  String get aboutFeatureOcrDesc =>
      'பக்கத்திலுள்ள உரையைப் படித்து Word-க்கு அனுப்பவும்.';

  @override
  String get aboutFeaturePdfTitle => 'PDF, கையொப்பம் மற்றும் பகிர்வு';

  @override
  String get aboutFeaturePdfDesc =>
      'பக்கங்களை இணைத்து, கையொப்பமிட்டுப் பகிரவும்.';

  @override
  String get aboutSectionLegal => 'சட்ட விவரங்கள்';

  @override
  String get aboutPrivacyPolicy => 'தனியுரிமைக் கொள்கை';

  @override
  String get aboutTermsOfService => 'சேவை விதிமுறைகள்';

  @override
  String get aboutReplayIntro => 'அறிமுகத்தை மீண்டும் காண்';

  @override
  String get aboutOpenSourceLicenses => 'திறந்த மூல உரிமங்கள்';

  @override
  String get aboutDevOffSnack => 'டெவலப்பர் விருப்பங்கள் நிறுத்தப்பட்டன.';

  @override
  String get aboutDevOnSnack =>
      'டெவலப்பர் விருப்பங்கள் இயக்கப்பட்டன. அமைப்புகளில் காணவும்.';

  @override
  String get aboutDevEnableTitle => 'டெவலப்பர் விருப்பங்களை இயக்கவா?';

  @override
  String get aboutDevEnableBody =>
      'இவை ஸ்கேனரைச் சோதிப்பதற்கான விருப்பங்கள். இவற்றை மாற்றினால் ஸ்கேன் வேகம் அல்லது துல்லியம் குறையலாம். எப்போது வேண்டுமானாலும் நிறுத்தலாம்.';

  @override
  String get aboutDevEnableConfirm => 'இயக்கு';

  @override
  String get consentSaveError =>
      'உங்கள் தேர்வைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get consentTitleReconsent => 'எங்கள் விதிமுறைகளைப் புதுப்பித்துள்ளோம்';

  @override
  String get consentTitleFirst => 'தொடங்கும் முன்';

  @override
  String consentIntroReconsent(String appName) {
    return '$appName-ஐத் தொடர்ந்து பயன்படுத்த புதுப்பிக்கப்பட்ட ஆவணங்களைப் பார்க்கவும்.';
  }

  @override
  String consentIntroFirst(String appName) {
    return '$appName உங்கள் ஆவணங்களை இந்தக் கைபேசியிலேயே ஸ்கேன் செய்து சேமிக்கிறது. இதன் பொருள்:';
  }

  @override
  String get consentPointLocal =>
      'உங்கள் ஸ்கேன்கள் இந்தச் சாதனத்திலேயே இருக்கும். எங்கும் பதிவேற்றப்படாது.';

  @override
  String get consentPointNoTracking =>
      'கணக்கு, விளம்பரம், பகுப்பாய்வு அல்லது கண்காணிப்பு இல்லை.';

  @override
  String get consentPointNoBackup =>
      'காப்புப்பிரதி இல்லை. வைத்திருக்க வேண்டியவற்றை ஏற்றுமதி அல்லது பகிர்ந்து கொள்ளவும்.';

  @override
  String get consentAgreePrefix => 'நான் ';

  @override
  String get consentAgreeMiddle => ' மற்றும் ';

  @override
  String get consentAgreeSuffix => ' ஆகியவற்றை ஏற்கிறேன்.';

  @override
  String get consentAgeConfirm => 'எனக்கு 13 வயது அல்லது அதற்கு மேல்.';

  @override
  String get consentContinue => 'ஏற்றுக்கொண்டு தொடர்';

  @override
  String get consentDeclineNote => 'நீங்கள் ஏற்காவிட்டால், செயலியை மூடவும்.';

  @override
  String get onboardingSlide1Title => 'நொடிகளில் பக்கத்தை ஸ்கேன் செய்';

  @override
  String onboardingSlide1Body(String appName) {
    return 'கேமராவில் பக்கத்தின் விளிம்புகளை $appName கண்டறிந்து உங்களுக்காக நேராக்கும்.';
  }

  @override
  String get onboardingSlide2Title => 'தூய்மைப்படுத்திப் பகிர்';

  @override
  String get onboardingSlide2Body =>
      'பக்கத்தை சரிசெய்து, உரையைப் படித்து, கையொப்பமிட்டு PDF ஆக ஏற்றுமதி செய்யுங்கள்.';

  @override
  String get onboardingSlide3Title => 'உங்கள் ஸ்கேன்கள் உங்களுடனேயே இருக்கும்';

  @override
  String get onboardingSlide3Point1 =>
      'உங்கள் ஸ்கேன்கள் இந்தச் சாதனத்திலேயே சேமிக்கப்படுகின்றன. பதிவேற்ற சேவையகம் இல்லை.';

  @override
  String get onboardingSlide3Point2 =>
      'ஸ்கேன் செய்யும்போது மட்டுமே கேமரா; புகைப்படம் தேர்வு அல்லது சேமிப்பின்போது மட்டுமே கேலரி.';

  @override
  String get onboardingSlide3Point3 =>
      'நீங்கள் பகிரும்போது, ஏற்றுமதி செய்யும்போது அல்லது சேமிக்கும்போது மட்டுமே கோப்பு வெளியேறும்.';

  @override
  String get onboardingConsentAccepted =>
      'நீங்கள் சேவை விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கையை ஏற்றுக்கொண்டுள்ளீர்கள்.';

  @override
  String onboardingConsentAcceptedAt(String date) {
    return 'நீங்கள் சேவை விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கையை ஏற்றுக்கொண்டுள்ளீர்கள் ($date).';
  }

  @override
  String get onboardingConsentNotAccepted =>
      'தற்போதைய சேவை விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கையை நீங்கள் இன்னும் ஏற்கவில்லை.';

  @override
  String get onboardingGetStarted => 'தொடங்கு';

  @override
  String get onboardingSampleBadge => 'மாதிரி';

  @override
  String get onboardingScanPreviewLabel => 'மாதிரி: ஸ்கேனர் கோடிட்ட பக்கம்';

  @override
  String get onboardingLibraryPreviewLabel =>
      'மாதிரி: PDF மற்றும் பகிர்வு செயல்களுடன் நூலக ஆவணம்';

  @override
  String get onboardingSampleDocument => 'மாதிரி ஆவணம்';

  @override
  String legalLastUpdated(String date) {
    return 'கடைசியாகப் புதுப்பிக்கப்பட்டது: $date';
  }

  @override
  String get legalCopyTooltip => 'உரையை நகலெடு';

  @override
  String get legalEmailTooltip => 'டெவலப்பருக்கு மின்னஞ்சல் செய்';

  @override
  String legalNoEmailApp(String email) {
    return 'மின்னஞ்சல் செயலி இல்லை. முகவரி நகலெடுக்கப்பட்டது: $email';
  }

  @override
  String get licensesTitle => 'திறந்த மூல உரிமங்கள்';

  @override
  String get licensesLoadError => 'திறந்த மூல உரிமங்களை ஏற்ற முடியவில்லை.';

  @override
  String get licensesOtherGroup => 'மற்றவை';

  @override
  String get homeDocumentsTitle => 'ஆவணங்கள்';

  @override
  String get homeNoDocsToSearch => 'தேடுவதற்கு இன்னும் ஆவணங்கள் இல்லை.';

  @override
  String get homeDocUnavailable => 'அந்த ஆவணம் இப்போது இல்லை.';

  @override
  String get homeNeedTwoToMerge => 'இணைக்க குறைந்தது இரண்டு ஆவணங்கள் தேவை.';

  @override
  String get homeMergeDocuments => 'ஆவணங்களை இணை';

  @override
  String get homeUpdateFavFailed => 'பிடித்தவைகளைப் புதுப்பிக்க முடியவில்லை';

  @override
  String get homeLoadError => 'உங்கள் ஆவணங்களை ஏற்ற முடியவில்லை';

  @override
  String get homeCancelSelection => 'தேர்வை ரத்து செய்';

  @override
  String get homeSharePdfs => 'PDF-களைப் பகிர்';

  @override
  String get homeMergeTooltip => 'ஒரே ஆவணமாக இணை';

  @override
  String get homeListView => 'பட்டியல் காட்சி';

  @override
  String get homeGridView => 'கட்டக் காட்சி';

  @override
  String get homeSortTooltip => 'வரிசைப்படுத்து';

  @override
  String get homeSortByHeader => 'வரிசை';

  @override
  String get sortNewest => 'புதியவை முதலில்';

  @override
  String get sortOldest => 'பழையவை முதலில்';

  @override
  String get sortNameAsc => 'பெயர் (A–Z)';

  @override
  String get sortNameDesc => 'பெயர் (Z–A)';

  @override
  String get sortMostPages => 'அதிக பக்கங்கள்';

  @override
  String get sortFewestPages => 'குறைந்த பக்கங்கள்';

  @override
  String homeFilterAll(int count) {
    return 'அனைத்தும் ($count)';
  }

  @override
  String homeFilterFavorites(int count) {
    return 'பிடித்தவை ($count)';
  }

  @override
  String get homeFavAdd => 'பிடித்தவையில் சேர்';

  @override
  String get homeFavRemove => 'பிடித்தவையிலிருந்து நீக்கு';

  @override
  String get homeBadgeText => 'உரை';

  @override
  String homeEnhancingBadge(int ready, int total) {
    return 'மேம்படுத்தல் $ready/$total';
  }

  @override
  String get homeFoundInText => 'ஸ்கேன் உரையில் காணப்பட்டது';

  @override
  String get homeEmptyTitle => 'முதல் ஆவணத்தை ஸ்கேன் செய்';

  @override
  String get homeEmptySubtitle =>
      'தொடங்க ஒரு பக்கத்தை ஸ்கேன் செய்யவும் அல்லது படங்களை இறக்குமதி செய்யவும்.';

  @override
  String get homeEmptyStartScan => 'ஸ்கேன் தொடங்கு';

  @override
  String get homeEmptyImportGallery => 'கேலரியிலிருந்து இறக்குமதி';

  @override
  String get homeNoFavoritesTitle => 'பிடித்தவை இன்னும் இல்லை';

  @override
  String get homeNoFavoritesBody =>
      'ஆவணத்தின் நட்சத்திரத்தைத் தட்டி இங்கே சேமிக்கவும்.';

  @override
  String homeNoResultsFor(String query) {
    return '“$query” க்கு முடிவுகள் இல்லை';
  }

  @override
  String get homeNoMatchesTitle => 'பொருத்தம் இல்லை';

  @override
  String get homeOnlyFavoritesSearched =>
      'உங்கள் பிடித்தவை மட்டுமே தேடப்பட்டன.';

  @override
  String get homeNoResultsBody =>
      'எழுத்துப்பிழையைச் சரிபார்க்கவும் அல்லது குறைந்த சொற்களைப் பயன்படுத்தவும். பிரித்தெடுத்த உரையிலும் தேடல் இயங்கும்.';

  @override
  String get homeSearchAllDocs => 'அனைத்து ஆவணங்களையும் தேடு';

  @override
  String get homeLoadingDocs => 'உங்கள் ஆவணங்கள் ஏற்றப்படுகின்றன';

  @override
  String homeDeleteDocTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ஆவணங்களை நீக்கவா?',
      one: 'ஆவணத்தை நீக்கவா?',
    );
    return '$_temp0';
  }

  @override
  String homeDeleteDocMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இவை சாதனத்திலிருந்து நீக்கப்படும். உடனே செயல்தவிர்க்கலாம்.',
      one: 'இது சாதனத்திலிருந்து நீக்கப்படும். உடனே செயல்தவிர்க்கலாம்.',
    );
    return '$_temp0';
  }

  @override
  String homeDeletedSingleSnack(String title) {
    return '“$title” நீக்கப்பட்டது';
  }

  @override
  String homeDeletedMultiSnack(int count) {
    return '$count ஆவணங்கள் நீக்கப்பட்டன';
  }

  @override
  String homeImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count கோப்புகள் இறக்குமதி செய்யப்பட்டன. நூலகத்தில் காணவும்.',
      one: '1 கோப்பு இறக்குமதி செய்யப்பட்டது.',
    );
    return '$_temp0';
  }

  @override
  String homeImportFailed(String error) {
    return 'இறக்குமதி தோல்வி: $error';
  }

  @override
  String homeSaveScanFailed(String error) {
    return 'ஸ்கேனைச் சேமிக்க முடியவில்லை: $error';
  }

  @override
  String homeOpeningPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count புகைப்படங்கள் திறக்கின்றன…',
      one: '1 புகைப்படம் திறக்கிறது…',
    );
    return '$_temp0';
  }

  @override
  String homeOpenFilePickerFailed(String error) {
    return 'கோப்புத் தேர்வியைத் திறக்க முடியவில்லை: $error';
  }

  @override
  String get homeFileTypeUnsupported => 'அந்தக் கோப்பு வகை ஆதரிக்கப்படவில்லை.';

  @override
  String homeFileTypeAllowed(String extensions) {
    return '.$extensions கோப்பைத் தேர்ந்தெடுக்கவும்.';
  }

  @override
  String homeFileEmpty(String name) {
    return '“$name” காலியாக உள்ளது.';
  }

  @override
  String get homeFileTooLarge => 'இந்தக் கோப்பு 100 MB-ஐ விடப் பெரியது.';

  @override
  String homeCouldNotReadFile(String error) {
    return 'அந்தக் கோப்பைப் படிக்க முடியவில்லை: $error';
  }

  @override
  String homeImportingFile(String name) {
    return '$name இறக்குமதி செய்யப்படுகிறது…';
  }

  @override
  String homeBusySingleDoc(String title) {
    return '“$title” இன்னும் மேம்படுத்தப்படுகிறது.';
  }

  @override
  String homeBusyMultiDocs(int count) {
    return '$count ஆவணங்கள் இன்னும் மேம்படுத்தப்படுகின்றன.';
  }

  @override
  String get homePreparingPdf => 'PDF தயாராகிறது…';

  @override
  String homePreparePdfFailed(String error) {
    return 'PDF-ஐத் தயாரிக்க முடியவில்லை ($error).';
  }

  @override
  String get homeNoPdfToShare => 'தேர்ந்தெடுத்த ஆவணங்களில் பகிர PDF இல்லை.';

  @override
  String homeShareFailed(String error) {
    return 'பகிர முடியவில்லை ($error).';
  }

  @override
  String homeMergeDialogTitle(int count) {
    return '$count ஆவணங்களை இணைக்கவா?';
  }

  @override
  String get homeMergeDialogBody =>
      'நீங்கள் தேர்ந்தெடுத்த வரிசையில் பக்கங்கள் ஒரு புதிய ஆவணமாகவும் PDF ஆகவும் இணைக்கப்படும். \"மூலங்களை மாற்று\" மூல ஆவணங்களை நீக்கும் (உடனே செயல்தவிர்க்கலாம்).';

  @override
  String get homeMergeKeepOriginals => 'அசலை வை';

  @override
  String get homeMergeReplaceOriginals => 'அசலை மாற்று';

  @override
  String get homeMergingOverlay => 'ஆவணங்கள் இணைக்கப்படுகின்றன…';

  @override
  String homeMergeFailed(String error) {
    return 'இணைப்பு தோல்வி: $error';
  }

  @override
  String get toolSectionScan => 'ஸ்கேன்';

  @override
  String get toolSectionImport => 'இறக்குமதி';

  @override
  String get toolSectionConvert => 'மாற்று';

  @override
  String get toolSectionEdit => 'திருத்து';

  @override
  String get toolSectionUtilities => 'கருவிகள்';

  @override
  String get toolScanDocument => 'ஆவணம் ஸ்கேன்';

  @override
  String get toolIdCard => 'அடையாள அட்டை';

  @override
  String get toolImportImages => 'படம் இறக்குமதி';

  @override
  String get toolImportFile => 'கோப்பு இறக்குமதி';

  @override
  String get toolWordToPdf => 'Word → PDF';

  @override
  String get toolPowerpointToPdf => 'PPT → PDF';

  @override
  String get toolExcelToPdf => 'Excel → PDF';

  @override
  String get toolTextToPdf => 'உரை → PDF';

  @override
  String get toolPdfToWord => 'PDF → Word';

  @override
  String get toolPdfToExcel => 'PDF → Excel';

  @override
  String get toolPdfToText => 'PDF → உரை';

  @override
  String get toolPdfToImages => 'PDF → படங்கள்';

  @override
  String get toolSearchDocuments => 'ஆவணம் தேடு';

  @override
  String get toolMergeDocuments => 'ஆவணம் இணை';

  @override
  String get toolSign => 'கையொப்பம்';

  @override
  String get toolEraser => 'அழிப்பான்';

  @override
  String get toolRemoveInk => 'மை அகற்று';

  @override
  String get toolRemoveFingers => 'விரல் அகற்று';

  @override
  String get toolCrop => 'வெட்டு';

  @override
  String get toolFilter => 'வடிகட்டி';

  @override
  String get toolAdjust => 'சரிசெய்';

  @override
  String get toolEditText => 'உரை திருத்து';

  @override
  String get toolReorderPages => 'வரிசை மாற்று';

  @override
  String get toolManagePages => 'பக்க நிர்வாகம்';

  @override
  String get toolRename => 'பெயர் மாற்று';

  @override
  String get toolsMoreTools => 'மேலும் கருவிகள்';

  @override
  String get toolsQuickTools => 'விரைவு கருவிகள்';

  @override
  String get toolsEditQuickTools => 'விரைவு கருவிகளைத் திருத்து';

  @override
  String get toolsPreviewHeader => 'முன்னோட்டம்';

  @override
  String toolsInQuickToolsHeader(int count, int max) {
    return 'விரைவு கருவிகளில் ($count / $max)';
  }

  @override
  String get toolsOnlyMoreShown => 'மேலும் கருவிகள் மட்டுமே காட்டப்படும்.';

  @override
  String get toolsAddToQuickTools => 'விரைவு கருவிகளில் சேர்';

  @override
  String get toolsQuickToolsFullNote =>
      'விரைவு கருவிகள் நிரம்பிவிட்டன. மேலும் சேர்க்க ஒன்றை அகற்று.';

  @override
  String get toolsQuickToolsFullSnack =>
      'விரைவு கருவிகள் நிரம்பிவிட்டன. முதலில் ஒன்றை அகற்று.';

  @override
  String toolsAddedToQuick(String label) {
    return '$label விரைவு கருவிகளில் சேர்க்கப்பட்டது';
  }

  @override
  String toolsRemovedFromQuick(String label) {
    return '$label விரைவு கருவிகளிலிருந்து நீக்கப்பட்டது';
  }

  @override
  String toolsAddTooltip(String label) {
    return '$label-ஐ விரைவு கருவிகளில் சேர்';
  }

  @override
  String toolsRemoveTooltip(String label) {
    return '$label-ஐ விரைவு கருவிகளிலிருந்து நீக்கு';
  }

  @override
  String get chooseDocEmpty => 'இன்னும் ஆவணங்கள் இல்லை';

  @override
  String chooseDocEmptyMinPages(int minPages) {
    return '$minPages அல்லது அதற்கு மேற்பட்ட பக்கங்களுடைய ஆவணங்கள் இல்லை';
  }

  @override
  String get chooseDocNoMatch => 'பொருந்தும் ஆவணங்கள் இல்லை';

  @override
  String chooseDocMergePosition(int position) {
    return 'இணைப்பு வரிசை $position';
  }

  @override
  String chooseDocMergeAction(int count) {
    return '$count ஆவணங்களை இணை';
  }

  @override
  String get chooseDocPickTwoOrMore => 'இரண்டு அல்லது அதற்கு மேல் தேர்';

  @override
  String get chooseDocFromDevice => 'சாதனத்திலிருந்து கோப்பைத் தேர்';

  @override
  String get widgetsScreenTitle => 'முகப்புத் திரை விட்ஜெட்கள்';

  @override
  String get widgetQuickScan => 'விரைவு ஸ்கேன்';

  @override
  String get widgetLibrary => 'நூலகம்';

  @override
  String get widgetRecentScans => 'சமீபத்திய ஸ்கேன்கள்';

  @override
  String widgetPinFailed(String appName) {
    return 'துவக்கியைத் திறக்க முடியவில்லை. முகப்புத் திரையை நீண்ட நேரம் அழுத்தி, விட்ஜெட்களில் $appName தேர்ந்தெடுக்கவும்.';
  }

  @override
  String get widgetOnHomeScreen => 'முகப்புத் திரையில் உள்ளது';

  @override
  String get widgetAdded => 'சேர்க்கப்பட்டது';

  @override
  String get widgetConfirming => 'உறுதிசெய்கிறது';

  @override
  String get widgetAddToHome => 'முகப்புத் திரையில் சேர்';

  @override
  String widgetIosNote(String appName) {
    return 'விட்ஜெட் சேர்க்க, முகப்புத் திரையை அழுத்திப் பிடித்து + தட்டி $appName தேர்ந்தெடுக்கவும்.';
  }

  @override
  String widgetAndroidNote(String appName) {
    return 'விட்ஜெட் சேர்க்க, முகப்புத் திரையை நீண்ட நேரம் அழுத்தி, விட்ஜெட்களில் $appName தேர்ந்தெடுக்கவும்.';
  }

  @override
  String get cameraAutoCapture => 'தானாகப் படம்பிடி';

  @override
  String get cameraAutoOn => 'தானாகப் படம்பிடிப்பு இயக்கப்பட்டது';

  @override
  String get cameraAutoOff => 'தானாகப் படம்பிடிப்பு நிறுத்தப்பட்டது';

  @override
  String get cameraFlashTooltip => 'ஃபிளாஷ்';

  @override
  String get cameraOptionsTooltip => 'கேமரா விருப்பங்கள்';

  @override
  String get cameraQualityMaxSubtitle => 'மிகத் தெளிவு, மெதுவான எல்லை';

  @override
  String cameraReviewPagesSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'எடுத்த $count பக்கங்களை மதிப்பாய்வு செய்',
      one: 'எடுத்த 1 பக்கத்தை மதிப்பாய்வு செய்',
    );
    return '$_temp0';
  }

  @override
  String get cameraFinishingPages => 'பக்கங்கள் தயாராகின்றன…';

  @override
  String get cameraTakePhoto => 'புகைப்படம் எடு';

  @override
  String get cameraNoCameraFound => 'இந்தச் சாதனத்தில் கேமரா இல்லை.';

  @override
  String cameraProblemDenied(String appName) {
    return '$appName-க்கு கேமரா அனுமதி நிறுத்தப்பட்டுள்ளது. அமைப்புகளில் அனுமதித்து மீண்டும் வரவும்.';
  }

  @override
  String get cameraProblemRestricted =>
      'இந்தச் சாதனத்தில் கேமரா அணுகல் கட்டுப்படுத்தப்பட்டுள்ளது (எ.கா. Screen Time / பணி சுயவிவரம்). சாதன நிர்வாகியிடம் அனுமதி கேட்கவும்.';

  @override
  String cameraProblemOpenFailed(String detail) {
    return 'கேமராவைத் திறக்க முடியவில்லை: $detail';
  }

  @override
  String get cameraOpenSettings => 'அமைப்புகளைத் திற';

  @override
  String cameraOpenSettingsFailed(String appName) {
    return 'அமைப்புகளைத் திறக்க முடியவில்லை. நீங்களே திறந்து $appName-க்கு கேமராவை அனுமதிக்கவும்.';
  }

  @override
  String get cameraSteppedDown1080 =>
      'எல்லை மென்மையாக இருக்க 1080p-க்கு மாற்றப்பட்டது. கேமரா மெனுவில் மாற்றலாம்.';

  @override
  String get cameraSteppedDown4k =>
      'எல்லை மென்மையாக இருக்க HD (4K)-க்கு மாற்றப்பட்டது. கேமரா மெனுவில் மாற்றலாம்.';

  @override
  String cameraCaptureFailed(String error) {
    return 'புகைப்படம் எடுக்க முடியவில்லை: $error';
  }

  @override
  String get cameraDiscardTitle => 'எடுத்த பக்கங்களைக் கைவிடவா?';

  @override
  String cameraDiscardMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'நீங்கள் எடுத்த $count பக்கங்கள் இழக்கப்படும்.',
      one: 'நீங்கள் எடுத்த பக்கம் இழக்கப்படும்.',
    );
    return '$_temp0';
  }

  @override
  String get cameraKeepScanning => 'தொடர்ந்து ஸ்கேன்';

  @override
  String cameraHintIdPlace(String side) {
    return '$side: அட்டையைச் சட்டத்தில் வைக்கவும்';
  }

  @override
  String cameraHintIdUnclear(String side) {
    return '$side: விளிம்பு தெளிவில்லை, படம்பிடிக்கத் தட்டவும்';
  }

  @override
  String cameraHintIdHold(String side) {
    return '$side: அசைக்காமல் பிடிக்கவும்…';
  }

  @override
  String cameraHintIdDetectedAuto(String side) {
    return '$side: அட்டை கண்டறியப்பட்டது, தானாகப் படம்பிடிக்கப் பிடிக்கவும்';
  }

  @override
  String cameraHintIdDetectedManual(String side) {
    return '$side: அட்டை கண்டறியப்பட்டது, படம்பிடிக்கத் தட்டவும்';
  }

  @override
  String get cameraHintDetectorOff =>
      'தானியங்கி கண்டறிதல் நிறுத்தப்பட்டுள்ளது: பக்கத்தைச் சட்டமிட்டு அழுத்தவும்';

  @override
  String get cameraHintNoEdges =>
      'பக்க விளிம்பு இல்லை: தெளிவான பின்னணியை முயற்சிக்கவும்';

  @override
  String get cameraHintLooking => 'பக்கத்தைத் தேடுகிறது…';

  @override
  String get cameraHintUnclear => 'விளிம்பு தெளிவில்லை: படம்பிடிக்கத் தட்டவும்';

  @override
  String get cameraHintHoldSteady => 'அசைக்காமல் பிடிக்கவும்…';

  @override
  String get cameraHintFoundAuto =>
      'பக்கம் கண்டறியப்பட்டது: தானாகப் படம்பிடிக்கப் பிடிக்கவும்';

  @override
  String get cameraHintFoundManual =>
      'பக்கம் கண்டறியப்பட்டது: படம்பிடிக்கத் தட்டவும்';

  @override
  String get shotReviewPageRemoved => 'பக்கம் அகற்றப்பட்டது';

  @override
  String get shotReviewEmpty => 'இன்னும் பக்கங்கள் இல்லை';

  @override
  String get shotReviewNotCropped => 'வெட்டப்படவில்லை';

  @override
  String shotReviewDeletePage(int number) {
    return 'பக்கம் $number-ஐ நீக்கு';
  }

  @override
  String get cropDiscardMessage => 'நீங்கள் மாற்றிய வெட்டு பயன்படுத்தப்படாது.';

  @override
  String get cropLoadError => 'வெட்டுவதற்கு இந்தப் படத்தை ஏற்ற முடியவில்லை.';

  @override
  String get cropAutoDetect => 'தானியங்கி';

  @override
  String get cropFullImage => 'முழு படம்';

  @override
  String get cropOutlineCheck =>
      'எல்லையைச் சரிபார்க்கவும். மூலைகளைப் பக்க விளிம்பிற்கு இழுக்கவும்.';

  @override
  String get cropOutlineNotFound =>
      'பக்கம் கிடைக்கவில்லை. மூலைகளைப் பக்க விளிம்பிற்கு இழுக்கவும்.';

  @override
  String get filterOriginal => 'அசல்';

  @override
  String get filterNoShadow => 'நிழல் இல்லை';

  @override
  String get filterBwShort => 'கருப்பு வெள்ளை';

  @override
  String get filterBw => 'கருப்பு & வெள்ளை';

  @override
  String get filterGrayscale => 'சாம்பல் நிறம்';

  @override
  String get filterCustom => 'தனிப்பயன்';

  @override
  String get adjustBrightness => 'ஒளிர்வு';

  @override
  String get adjustBrightnessDesc => 'ஒட்டுமொத்தமாக வெளிச்சம் அல்லது இருள்.';

  @override
  String get adjustContrast => 'மாறுபாடு';

  @override
  String get adjustContrastDesc => 'காகிதத்திலிருந்து எழுத்தைத் தெளிவாக்கும்.';

  @override
  String get adjustSharpness => 'கூர்மை';

  @override
  String get adjustSharpnessDesc => 'எழுத்துகளும் கோடுகளும் கூர்மையாகும்.';

  @override
  String get adjustShadows => 'நிழல்கள்';

  @override
  String get adjustShadowsDesc =>
      'பக்கத்தின் நிழல்களையும் சீரற்ற வெளிச்சத்தையும் சமப்படுத்தும்.';

  @override
  String get adjustGlare => 'பளபளப்பு';

  @override
  String get adjustGlareDesc =>
      'அதிக ஒளிப் பிரதிபலிப்பால் மங்கிய உரையை மீட்கும்.';

  @override
  String get adjustShowThrough => 'மறுபக்க எழுத்து';

  @override
  String get adjustShowThroughDesc =>
      'மெல்லிய காகிதத்தின் மறுபக்கம் தெரியும் எழுத்தை மறைக்கும்.';

  @override
  String adjustResetToolTooltip(String tool) {
    return '$tool-ஐ மீட்டமை';
  }

  @override
  String filterSignedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'தேர்ந்தெடுத்த $count பக்கங்களில் கையொப்பம் உள்ளது. வடிகட்டியை மாற்றினால் அவை நீக்கப்படும்.',
      one: 'தேர்ந்தெடுத்த ஒரு பக்கத்தில் கையொப்பம் உள்ளது. வடிகட்டியை மாற்றினால் அது நீக்கப்படும்.',
    );
    return '$_temp0';
  }

  @override
  String get pageSelectTitle => 'பக்கங்களைத் தேர்';

  @override
  String get pageSelectApplyTitle => 'பக்கங்களில் பயன்படுத்து';

  @override
  String get enhanceNotInChosen => 'தேர்ந்தெடுத்த பக்கங்களில் இல்லை';

  @override
  String get enhancePagesToApply => 'பயன்படுத்தும் பக்கங்கள்';

  @override
  String enhanceOpenPageFailed(String error) {
    return 'இந்தப் பக்கத்தைத் திறக்க முடியவில்லை: $error';
  }

  @override
  String get eraserClearTitle => 'அனைத்து அழிப்புகளையும் நீக்கவா?';

  @override
  String get eraserClearBody => 'இதுவரை அழித்த அனைத்தும் செயல்தவிர்க்கப்படும்.';

  @override
  String get eraserClearAll => 'அனைத்தையும் அழி';

  @override
  String get eraserLookingFingers => 'விரல்களைத் தேடுகிறது…';

  @override
  String eraserRemovedFingers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count விரல்கள் அகற்றப்பட்டன',
      one: '1 விரல் அகற்றப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String get eraserNoFingersBorders => 'பக்க விளிம்புகளில் விரல்கள் இல்லை';

  @override
  String get eraserNoFingersDetected =>
      'பக்க விளிம்புகளில் விரல்கள் கண்டறியப்படவில்லை';

  @override
  String eraserRemoveFingersFailed(String error) {
    return 'விரல்களை அகற்ற முடியவில்லை: $error';
  }

  @override
  String get eraserRemovingPen => 'பேனா மை அகற்றப்படுகிறது…';

  @override
  String get eraserNoPenUnderBrush =>
      'தூரிகையின் கீழ் பேனா மை இல்லை. எழுத்தின் மீது சரியாகத் தேய்க்கவும்.';

  @override
  String eraserRemovePenFailed(String error) {
    return 'பேனா மையை அகற்ற முடியவில்லை: $error';
  }

  @override
  String eraserSaveFailed(String error) {
    return 'சேமிக்க முடியவில்லை: $error';
  }

  @override
  String get eraserPanOnTooltip =>
      'நகர்த்து & பெரிதாக்கு இயக்கப்பட்டது. மீண்டும் வரையத் தட்டவும்';

  @override
  String get eraserPanOffTooltip => 'பக்கத்தை நகர்த்து & பெரிதாக்கு';

  @override
  String get eraserBrushSize => 'தூரிகை அளவு';

  @override
  String eraserBrushPx(int px) {
    return '$px px';
  }

  @override
  String eraserBrushSemantics(int px) {
    return 'தூரிகை அளவு $px பிக்சல்கள்';
  }

  @override
  String get eraserPenHint =>
      'எழுத்தின் மீது தேய்த்து பேனா நீக்கு தட்டவும். வெளியே உள்ள கோடுகளும் அச்சும் இருக்கும்.';

  @override
  String get eraserPenOnly => 'பேனா மட்டும்';

  @override
  String get eraserRemovePen => 'பேனா நீக்கு';

  @override
  String get eraserMatchPaper => 'காகித நிறம்';

  @override
  String get eraserPureWhite => 'தூய வெள்ளை';

  @override
  String get eraserHintPan => 'நகர்த்த இழுக்கவும் · பெரிதாக்க கிள்ளவும்';

  @override
  String get eraserHintDraw => 'அழிக்க வேண்டிய இடத்தில் வரையவும்';

  @override
  String docNeedsMinPages(int count) {
    return 'இந்த ஆவணத்திற்கு குறைந்தது $count பக்கங்கள் தேவை.';
  }

  @override
  String get docNoPages => 'இந்த ஆவணத்தில் பக்கங்கள் இல்லை.';

  @override
  String get docStillPreparing =>
      'பக்கங்கள் இன்னும் தயாராகின்றன. சிறிது நேரத்தில் முயற்சிக்கவும்.';

  @override
  String get docOpenPdf => 'PDF திற';

  @override
  String docOpenPdfFailed(String message) {
    return 'PDF திறக்க முடியவில்லை: $message';
  }

  @override
  String get docNoPdfAvailable => 'இந்த ஆவணத்திற்கு PDF கோப்பு இல்லை.';

  @override
  String get docBuildPdfFailed => 'PDF உருவாக்க முடியவில்லை';

  @override
  String get docReorderMinPages => 'வரிசை மாற்ற குறைந்தது 2 பக்கங்கள் தேவை.';

  @override
  String get docManageMinPages =>
      'பக்கங்களை நிர்வகிக்க குறைந்தது 2 பக்கங்கள் தேவை.';

  @override
  String get docAddPages => 'பக்கம் சேர்';

  @override
  String get docScanMorePages => 'மேலும் பக்கங்கள் ஸ்கேன்';

  @override
  String docAddPagesFailed(String error) {
    return 'பக்கங்களைச் சேர்க்க முடியவில்லை: $error';
  }

  @override
  String get docAddPagesFailedPrefix => 'பக்கங்களைச் சேர்க்க முடியவில்லை';

  @override
  String docFilteringPage(int current, int total) {
    return 'பக்கம் $current/$total வடிகட்டப்படுகிறது…';
  }

  @override
  String get docAddingPages => 'பக்கங்கள் சேர்க்கப்படுகின்றன…';

  @override
  String docAddedPagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பக்கங்கள் சேர்க்கப்பட்டன',
      one: '1 பக்கம் சேர்க்கப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String get docDeletingPage => 'பக்கம் நீக்கப்படுகிறது…';

  @override
  String docDeletePageFailed(String error) {
    return 'பக்கத்தை நீக்க முடியவில்லை: $error';
  }

  @override
  String docPageDeletedSingle(int number) {
    return 'பக்கம் $number நீக்கப்பட்டது';
  }

  @override
  String docPagesDeletedMulti(int count) {
    return '$count பக்கங்கள் நீக்கப்பட்டன';
  }

  @override
  String get docUndoDeleteChanged =>
      'ஆவணம் மாறிவிட்டது; பக்க நீக்கத்தைச் செயல்தவிர்க்க முடியவில்லை.';

  @override
  String docRestorePageFailed(String error) {
    return 'பக்கத்தை மீட்க முடியவில்லை: $error';
  }

  @override
  String docRenameFailed(String error) {
    return 'பெயர் மாற்ற முடியவில்லை: $error';
  }

  @override
  String get docDeleteOnlyPageTitle => 'ஒரே பக்கத்தை நீக்கவா?';

  @override
  String get docDeleteOnlyPageMsg =>
      'இதுவே ஒரே பக்கம் என்பதால் முழு ஆவணமும் நீக்கப்படும். உடனே செயல்தவிர்க்கலாம்.';

  @override
  String get docDeleteDocumentTitle => 'ஆவணத்தை நீக்கவா?';

  @override
  String get docDeleteDocumentMsg =>
      'ஆவணமும் அதன் PDF-உம் சாதனத்திலிருந்து நீக்கப்படும். உடனே செயல்தவிர்க்கலாம்.';

  @override
  String docEnhancingSubtitle(int ready, int total) {
    return '$total-இல் $ready பக்கங்கள் மேம்படுத்தப்படுகின்றன';
  }

  @override
  String get docEnhancingSemantics => 'பக்கங்கள் மேம்படுத்தப்படுகின்றன';

  @override
  String get docEnhancingPill => 'மேம்படுத்துகிறது…';

  @override
  String get docRemoveSignature => 'கையொப்பம் நீக்கு';

  @override
  String get docDeleteThisPage => 'இந்தப் பக்கத்தை நீக்கு';

  @override
  String get docDeleteDocument => 'ஆவணத்தை நீக்கு';

  @override
  String get docToolbarAdd => 'சேர்';

  @override
  String get docToolbarToWord => 'Word-க்கு';

  @override
  String get docEditTabImages => 'படங்கள்';

  @override
  String get docEditTabMarkup => 'குறியீடு';

  @override
  String get docEditTabPage => 'பக்கம்';

  @override
  String get docEditRemoveSign => 'கையொப்பம் நீக்கு';

  @override
  String get docEditReorder => 'வரிசை';

  @override
  String get docEditManage => 'நிர்வகி';

  @override
  String get docEditDeletePage => 'நீக்கு';

  @override
  String get docReorderHintSnack => 'வரிசை மாற்ற இரண்டாவது பக்கத்தைச் சேர்.';

  @override
  String get docManageHintSnack => 'நிர்வகிக்க இரண்டாவது பக்கத்தைச் சேர்.';

  @override
  String get docNoImagesFound => 'படங்கள் இல்லை';

  @override
  String get docLoadingPage => 'பக்கம் ஏற்றப்படுகிறது';

  @override
  String get docRenameTitle => 'ஆவணப் பெயரை மாற்று';

  @override
  String get docRenameFieldLabel => 'ஆவணப் பெயர்';

  @override
  String get docCropConfirmTitle => 'இந்தப் பக்கத்தை வெட்டவா?';

  @override
  String get docCropConfirmSignature =>
      'வெட்டுவது அசல் புகைப்படத்திலிருந்து பக்கத்தை மீண்டும் உருவாக்கும்; கையொப்பம் நீக்கப்படும்.';

  @override
  String get docCropConfirmRetouched =>
      'வெட்டுவது அசல் புகைப்படத்திலிருந்து பக்கத்தை மீண்டும் உருவாக்கும்; அழித்த பகுதிகள் நீக்கப்படும்.';

  @override
  String get docCropConfirmFilter =>
      'வெட்டுவது அசல் புகைப்படத்திலிருந்து பக்கத்தை மீண்டும் உருவாக்கும்; வடிகட்டி மாற்றங்கள் நீக்கப்படும்.';

  @override
  String get docCropAnyway => 'எப்படியும் வெட்டு';

  @override
  String get docCroppingBusy => 'வெட்டுகிறது…';

  @override
  String get docCropFailedPrefix => 'வெட்ட முடியவில்லை';

  @override
  String get docFilterNeedsOriginal =>
      'வடிகட்டிகளுக்கு அசல் புகைப்படம் தேவை. அதற்குப் பதிலாக சரிசெய் பயன்படுத்தவும்.';

  @override
  String get docDiscardEditsTitle => 'பக்கத் திருத்தங்களைக் கைவிடவா?';

  @override
  String docDiscardEditsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'இது $count பக்கங்களின் கையொப்பம் அல்லது அழித்த பகுதிகளை நீக்கும்.',
      one: 'இது அசலிலிருந்து பக்கத்தை மீண்டும் உருவாக்கி, கையொப்பம் அல்லது அழித்த பகுதிகளை நீக்கும்.',
    );
    return '$_temp0';
  }

  @override
  String get docApplyAnyway => 'எப்படியும் பயன்படுத்து';

  @override
  String docApplyingPage(int current, int total) {
    return 'பக்கம் $current/$total-இல் பயன்படுத்தப்படுகிறது…';
  }

  @override
  String get docFilterFailedPrefix => 'வடிகட்டியைப் பயன்படுத்த முடியவில்லை';

  @override
  String get docAdjustFailedPrefix => 'மாற்றங்களைப் பயன்படுத்த முடியவில்லை';

  @override
  String get docAddingSigBusy => 'கையொப்பம் சேர்க்கப்படுகிறது…';

  @override
  String get docAddSigFailedPrefix => 'கையொப்பத்தைச் சேர்க்க முடியவில்லை';

  @override
  String docSigAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count கையொப்பங்கள் சேர்க்கப்பட்டன',
      one: 'கையொப்பம் சேர்க்கப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String get docRemoveSigTitle => 'கையொப்பங்களை நீக்கவா?';

  @override
  String docRemoveSigRetouched(int number) {
    return 'பக்கம் $number-இல் உள்ள அனைத்துக் கையொப்பங்களும் நீக்கப்படும். அழித்த பகுதிகளும் திரும்பிவிடும்.';
  }

  @override
  String docRemoveSigPlain(int number) {
    return 'பக்கம் $number-இல் உள்ள அனைத்துக் கையொப்பங்களும் நீக்கப்படும். மற்றவை அப்படியே இருக்கும்.';
  }

  @override
  String get docRemovingSigBusy => 'கையொப்பம் நீக்கப்படுகிறது…';

  @override
  String get docRemoveSigFailedPrefix => 'கையொப்பத்தை நீக்க முடியவில்லை';

  @override
  String get docUndoPageChanged =>
      'பக்கம் மாறிவிட்டதால் இதைச் செயல்தவிர்க்க முடியாது.';

  @override
  String get docEditUndone => 'திருத்தம் செயல்தவிர்க்கப்பட்டது';

  @override
  String docUndoFailed(String error) {
    return 'செயல்தவிர்க்க முடியவில்லை: $error';
  }

  @override
  String get docApplyingEraserBusy => 'அழிப்பான் பயன்படுத்தப்படுகிறது…';

  @override
  String get docApplyEraserFailedPrefix => 'அழிப்பானைப் பயன்படுத்த முடியவில்லை';

  @override
  String get docPageErased => 'பக்கம் அழிக்கப்பட்டது';

  @override
  String get docScanningFingersBusy => 'விளிம்புகளில் விரல்கள் தேடப்படுகின்றன…';

  @override
  String docFingerRemovedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count விரல்கள் அகற்றப்பட்டன',
      one: 'விரல் அகற்றப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String get docKeptPageAsWas => 'பக்கம் மாற்றப்படவில்லை';

  @override
  String get docRemovingFingersBusy => 'விரல்கள் அகற்றப்படுகின்றன…';

  @override
  String get docRemoveFingersFailedPrefix => 'விரல்களை அகற்ற முடியவில்லை';

  @override
  String get docRemovingInkBusy => 'மை அகற்றப்படுகிறது…';

  @override
  String get docNoColoredInk => 'இந்தப் பக்கத்தில் வண்ண மை இல்லை';

  @override
  String get docNoDarkInk => 'இந்தப் பக்கத்தில் கருமையான மை இல்லை';

  @override
  String get docInkRemoved => 'மை அகற்றப்பட்டது';

  @override
  String get docRemoveInkFailedPrefix => 'மையை அகற்ற முடியவில்லை';

  @override
  String docRemoveInkFailed(String error) {
    return 'மையை அகற்ற முடியவில்லை: $error';
  }

  @override
  String get inkSheetBrushTitle => 'எழுத்தின் மீது தேய்';

  @override
  String get inkSheetBrushDesc =>
      'தூரிகையின் கீழுள்ள பேனா/பென்சில் மட்டும்; அச்சு இருக்கும்.';

  @override
  String get inkSheetColorTitle => 'வண்ண பேனா, தானியங்கி';

  @override
  String get inkSheetColorDesc =>
      'முழுப் பக்கத்திலும் நீலம், சிவப்பு, பச்சை அல்லது ஊதா மை.';

  @override
  String get inkSheetDarkTitle => 'அனைத்து அடர் மை, தானியங்கி';

  @override
  String get inkSheetDarkDesc =>
      'அச்சு உட்பட அனைத்து அடர் அடையாளங்களும். குறிப்பேடுகளுக்கு மட்டும்.';

  @override
  String get shareSaveToGallery => 'கேலரியில் சேமி';

  @override
  String shareSavedFile(String name) {
    return '$name சேமிக்கப்பட்டது';
  }

  @override
  String shareSaveFailed(String error) {
    return 'கோப்பைச் சேமிக்க முடியவில்லை ($error). பகிர முயற்சிக்கவும்.';
  }

  @override
  String shareFileFailed(String error) {
    return 'கோப்பைப் பகிர முடியவில்லை ($error).';
  }

  @override
  String get sharePdfLabel => 'PDF';

  @override
  String get sharePdfPrepareRetry =>
      'PDF தயாரிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get shareImagesLabel => 'படங்கள்';

  @override
  String get sharePhotoPermission =>
      'கேலரியில் சேமிக்க புகைப்பட அனுமதி வழங்கவும்.';

  @override
  String shareSavedToGallery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பக்கங்கள் கேலரியில் சேமிக்கப்பட்டன',
      one: 'கேலரியில் சேமிக்கப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String shareGalleryFailed(String error) {
    return 'கேலரியில் சேமிக்க முடியவில்லை: $error';
  }

  @override
  String sharePicturesFailed(String error) {
    return 'படங்களைப் பகிர முடியவில்லை ($error).';
  }

  @override
  String sharePrepareImagesFailed(String error) {
    return 'படங்களைத் தயாரிக்க முடியவில்லை: $error';
  }

  @override
  String get shareWordDoc => 'Word ஆவணம்';

  @override
  String get shareWordPictures => 'Word ஆவணம் (படங்கள்)';

  @override
  String get shareExcelTable => 'Excel அட்டவணை';

  @override
  String get shareTextFile => 'உரைக் கோப்பு';

  @override
  String shareReadingPage(int page, int total) {
    return 'பக்கம் $page/$total படிக்கப்படுகிறது…';
  }

  @override
  String shareExportFailed(String error) {
    return 'ஏற்றுமதி தோல்வி: $error';
  }

  @override
  String get shareConvertToHeader => 'மாற்று';

  @override
  String get shareWordEditableRow => 'Word, திருத்தக்கூடிய உரை (.docx)';

  @override
  String get shareWordPicturesRow => 'Word, பக்கப் படங்கள் (.docx)';

  @override
  String get shareExcelRow => 'Excel அட்டவணை (.xlsx), பீட்டா';

  @override
  String get shareTextRow => 'உரைக் கோப்பு (.txt)';

  @override
  String get ocrLangLatin => 'ஆங்கிலம் / லத்தீன்';

  @override
  String ocrJoinPageHeader(int number) {
    return '— பக்கம் $number —';
  }

  @override
  String get ocrTitle => 'பிரித்தெடுத்த உரை';

  @override
  String get ocrRescanTooltip => 'உரையை மீண்டும் ஸ்கேன்';

  @override
  String get ocrDiscardTitle => 'உங்கள் திருத்தங்களைக் கைவிடவா?';

  @override
  String get ocrDiscardBody =>
      'மீண்டும் ஸ்கேன் செய்தால் நீங்கள் திருத்திய உரை மாற்றப்படும்.';

  @override
  String get ocrScanAgain => 'மீண்டும் ஸ்கேன்';

  @override
  String ocrFailed(String error) {
    return 'உரை அங்கீகாரம் தோல்வி. $error';
  }

  @override
  String get ocrSaveFailed =>
      'உரையைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get ocrTextCopied => 'உரை நகலெடுக்கப்பட்டது';

  @override
  String get ocrNoTextToShare => 'பகிர உரை இல்லை';

  @override
  String get ocrShareFailed => 'உரையைப் பகிர முடியவில்லை';

  @override
  String get ocrShareTextButton => 'உரையைப் பகிர்';

  @override
  String get ocrReadingText => 'உரையைப் படிக்கிறது…';

  @override
  String get ocrReadingDeviceNote =>
      'சாதனத்திலேயே செயலாக்கப்படும், எதுவும் பதிவேற்றப்படாது.';

  @override
  String get ocrReadingSemantics => 'உரையைப் படிக்கிறது';

  @override
  String get ocrCouldNotRead => 'உரையைப் படிக்க முடியவில்லை';

  @override
  String get ocrNoTextFound => 'உரை காணப்படவில்லை';

  @override
  String get ocrNoTextHint =>
      'கருப்பு & வெள்ளை வடிகட்டி அல்லது தெளிவான ஸ்கேன் முயற்சிக்கவும். சீனப் பக்கத்திற்கு மேலே மொழியை மாற்றவும். கையெழுத்து ஆதரிக்கப்படவில்லை.';

  @override
  String ocrStats(int words, int chars) {
    String _temp0 = intl.Intl.pluralLogic(
      words,
      locale: localeName,
      other: '$words சொற்கள்',
      one: '1 சொல்',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chars,
      locale: localeName,
      other: '$chars எழுத்துகள்',
      one: '1 எழுத்து',
    );
    return '$_temp0 · $_temp1 · திருத்தத் தட்டவும்';
  }

  @override
  String get pageManagerTitle => 'பக்க நிர்வாகம்';

  @override
  String get pageManagerHint =>
      'பிரிக்க அல்லது நீக்க பக்கங்களைத் தட்டித் தேர்.';

  @override
  String get pageManagerSplitToNew => 'புதிதாகப் பிரி';

  @override
  String get pageManagerSplitFailed => 'பிரிப்பு தோல்வி';

  @override
  String get pageManagerDeleteFailed => 'நீக்கம் தோல்வி';

  @override
  String pageManagerDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பக்கங்களை நீக்கவா?',
      one: '1 பக்கத்தை நீக்கவா?',
    );
    return '$_temp0';
  }

  @override
  String get pageManagerCannotUndo => 'இதை மீட்க முடியாது.';

  @override
  String get pageReorderTitle => 'வரிசை மாற்று';

  @override
  String get pageReorderHint => 'நகர்த்த பக்கத்தை அழுத்தி இழுக்கவும்.';

  @override
  String pageReorderSaveFailed(String error) {
    return 'வரிசையைச் சேமிக்க முடியவில்லை: $error';
  }

  @override
  String get pageReorderDiscardMsg => 'புதிய பக்க வரிசை சேமிக்கப்படாது.';

  @override
  String get idCardScreenTitle => 'அடையாள அட்டை & கடவுச்சீட்டு';

  @override
  String get idCardScreenIntro =>
      'இரு பக்கங்களையும் ஸ்கேன் செய்து ஒரே A4 பக்கத்தில் உண்மையான அளவில் PDF ஆகப் பெறுங்கள்.';

  @override
  String get idTemplateIdCard => 'அடையாள அட்டை';

  @override
  String get idTemplateDrivers => 'ஓட்டுநர் உரிமம்';

  @override
  String get idTemplatePassport => 'கடவுச்சீட்டு';

  @override
  String get idTemplateBankCard => 'வங்கி அட்டை';

  @override
  String get idTemplateBusinessCard => 'வணிக அட்டை';

  @override
  String get idSideFront => 'முன்';

  @override
  String get idSideBack => 'பின்';

  @override
  String get idSidePhotoPage => 'புகைப்படப் பக்கம்';

  @override
  String idHintOneSide(int width, int height) {
    return '$width × $height மிமீ · ஒரு பக்கம்';
  }

  @override
  String idHintTwoSides(int width, int height) {
    return '$width × $height மிமீ · முன் & பின்';
  }

  @override
  String get idCropAutoFailed =>
      'தானாக வெட்ட முடியவில்லை. மூலைகளை அமைக்கப் படத்தைத் தட்டவும்.';

  @override
  String idOnlyOneSideCaptured(int count) {
    return '$count பக்கம் மட்டுமே எடுக்கப்பட்டது. மற்ற பக்கத்தைக் கீழே ஸ்கேன் செய்யவும்.';
  }

  @override
  String idOpenGalleryFailed(String error) {
    return 'கேலரியைத் திறக்க முடியவில்லை: $error';
  }

  @override
  String get idEdgesNotFound =>
      'அட்டை விளிம்புகள் கிடைக்கவில்லை. வெட்டை மாற்றப் படத்தைத் தட்டவும்.';

  @override
  String idCropSideFailed(String error) {
    return 'பக்கத்தை வெட்ட முடியவில்லை: $error';
  }

  @override
  String idRotateFailed(String error) {
    return 'சுழற்ற முடியவில்லை: $error';
  }

  @override
  String idCreatePageFailed(String error) {
    return 'பக்கத்தை உருவாக்க முடியவில்லை: $error';
  }

  @override
  String idCroppingSide(String side) {
    return '$side வெட்டுகிறது…';
  }

  @override
  String get idBuildingPage => 'பக்கம் உருவாக்கப்படுகிறது…';

  @override
  String get idDiscardMessage => 'நீங்கள் எடுத்த பக்கங்கள் கைவிடப்படும்.';

  @override
  String get idScanBothSides => 'இரு பக்கங்களையும் ஒரே நேரத்தில் ஸ்கேன்';

  @override
  String get idEnhanceColors => 'நிறங்களை மேம்படுத்து';

  @override
  String get idEnhanceColorsDesc => 'நிழல் மற்றும் பளபளப்பை நீக்கும்';

  @override
  String get idPreviewLabel => 'PDF பக்க முன்னோட்டம்';

  @override
  String get idCreatePdf => 'PDF உருவாக்கு';

  @override
  String idCaptureMoreSides(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இன்னும் $count பக்கங்கள் எடு',
      one: 'இன்னும் 1 பக்கம் எடு',
    );
    return '$_temp0';
  }

  @override
  String get idPlaceCardPlaceholder =>
      'தட்டையான, இருண்ட மேற்பரப்பில் அட்டையை வைக்கவும்';

  @override
  String get idTapToCrop => 'வெட்டத் தட்டவும்';

  @override
  String get idTurnUpsideDown => 'தலைகீழாகத் திருப்பு';

  @override
  String get watermarkTitle => 'பாதுகாப்பு நீர்க்குறி';

  @override
  String get watermarkSubtitleOn => 'ஒவ்வொரு அட்டையிலும் அச்சிடப்படும்';

  @override
  String get watermarkSubtitleOff =>
      'உங்கள் நகல் தவறாகப் பயன்படுவதைத் தடுக்கும்';

  @override
  String watermarkEditSemantics(String text) {
    return 'நீர்க்குறி உரையைத் திருத்து: $text';
  }

  @override
  String get watermarkSheetTitle => 'நீர்க்குறி உரை';

  @override
  String get watermarkSheetDesc =>
      'இந்த நகலின் நோக்கத்தைக் குறிப்பிடவும். இவ்வாறு குறியிட்டால் தவறாகப் பயன்படுத்துவது கடினம்.';

  @override
  String get watermarkFieldLabel => 'முத்திரை உரை';

  @override
  String get watermarkAddDate => 'இன்றைய தேதியைச் சேர்';

  @override
  String get watermarkApply => 'நீர்க்குறியைச் சேர்';

  @override
  String get sigDrawTitle => 'கையொப்பம் வரை';

  @override
  String get sigDrawHint =>
      'விரல் அல்லது ஸ்டைலஸால் பெட்டியில் கையொப்பமிடவும். ஒருமுறை செய்தால் போதும்: இந்தக் கைபேசியில் சேமிக்கப்படும்.';

  @override
  String get sigDrawingAreaSemantics => 'கையொப்பம் வரையும் பகுதி';

  @override
  String get sigSignHere => '×  இங்கே கையொப்பமிடு';

  @override
  String get sigInkLabel => 'மை';

  @override
  String sigInkColorSemantics(String color) {
    return '$color மை';
  }

  @override
  String get sigInkBlack => 'கருப்பு';

  @override
  String get sigInkBlue => 'நீலம்';

  @override
  String get sigInkRed => 'சிவப்பு';

  @override
  String get sigUndoStrokeTooltip => 'கடைசி கோட்டைச் செயல்தவிர்';

  @override
  String get sigSaveButton => 'கையொப்பத்தைச் சேமி';

  @override
  String get sigDrawFirstSnack => 'முதலில் முழுக் கையொப்பத்தை வரையவும்.';

  @override
  String sigSaveFailed(String error) {
    return 'கையொப்பத்தைச் சேமிக்க முடியவில்லை: $error';
  }

  @override
  String get sigDiscardDrawMsg => 'நீங்கள் வரைந்த கையொப்பம் சேமிக்கப்படாது.';

  @override
  String get sigMaxLimitSnack =>
      '6 கையொப்பங்கள் வரை சேமிக்கலாம். முதலில் ஒன்றை நீக்கவும்.';

  @override
  String get sigDeleteTitle => 'இந்தக் கையொப்பத்தை நீக்கவா?';

  @override
  String get sigDeleteBody =>
      'இது கைபேசியிலிருந்தும் இந்தப் பக்கத்திலிருந்தும் நீக்கப்படும். முன்பு கையொப்பமிட்ட பக்கங்களில் இருக்கும்.';

  @override
  String get sigPageTitle => 'கையொப்பம்';

  @override
  String sigPageTitleCount(int count) {
    return 'கையொப்பங்கள் ($count)';
  }

  @override
  String get sigDiscardPlacedMsg =>
      'நீங்கள் வைத்த கையொப்பங்கள் சேர்க்கப்படாது.';

  @override
  String get sigStraighten => 'நேராக்கு';

  @override
  String get sigHintTapToEdit => 'திருத்த கையொப்பத்தைத் தட்டவும்';

  @override
  String get sigHintDragResize => 'நகர்த்த இழுக்கவும் · அளவை மாற்ற கிள்ளவும்';

  @override
  String get sigSizeLabel => 'அளவு';

  @override
  String sigSizeSemantics(int percent) {
    return 'கையொப்ப அளவு பக்க அகலத்தில் $percent சதவீதம்';
  }

  @override
  String get sigDeleteFromPageSemantics =>
      'பக்கத்திலிருந்து கையொப்பத்தை நீக்கு';

  @override
  String get sigResizeRotateSemantics =>
      'கையொப்பத்தின் அளவையும் கோணத்தையும் மாற்று';

  @override
  String get sigDrawNewSemantics => 'புதிய கையொப்பம் வரை';

  @override
  String get sigSavedSemantics => 'சேமித்த கையொப்பம்';

  @override
  String get sigDeleteTooltip => 'கையொப்பத்தை நீக்கு';

  @override
  String serviceDefaultScanTitle(String timestamp) {
    return 'ஸ்கேன் $timestamp';
  }

  @override
  String serviceDefaultMergedTitle(String timestamp) {
    return 'இணைப்பு $timestamp';
  }

  @override
  String serviceDefaultSplitTitle(String title) {
    return '$title (பிரிப்பு)';
  }

  @override
  String get serviceStillProcessing =>
      'பக்கங்கள் இன்னும் மேம்படுத்தப்படுகின்றன. சிறிது நேரத்தில் முயற்சிக்கவும்.';

  @override
  String get serviceDocNotFound => 'இந்த ஆவணம் இப்போது இல்லை.';

  @override
  String get servicePhotosUnreadable => 'புகைப்படங்களைப் படிக்க முடியவில்லை.';

  @override
  String get serviceNothingToAdd => 'ஆவணத்தில் சேர்க்க எதுவும் இல்லை.';

  @override
  String get serviceNoOriginalsToFilter =>
      'மீண்டும் வடிகட்ட அசல் பக்கங்கள் இல்லை.';

  @override
  String get serviceNoOriginalToRestore => 'மீட்க அசல் பக்கம் இல்லை.';

  @override
  String get serviceNoPagesCaptured => 'பக்கங்கள் எடுக்கப்படவில்லை.';

  @override
  String get serviceNeedAtLeastOnePage =>
      'ஆவணத்திற்கு குறைந்தது ஒரு பக்கம் தேவை.';

  @override
  String get serviceNothingToMerge => 'இணைக்க எதுவும் இல்லை.';

  @override
  String get serviceSplitSelectionInvalid =>
      'பிரிக்க சில பக்கங்களை மட்டும் தேர்ந்தெடுக்கவும்.';

  @override
  String get serviceDeleteWholeDocInstead => 'முழு ஆவணத்தையும் நீக்கவும்.';

  @override
  String get serviceBackupUnavailable => 'காப்புப்பிரதி இல்லை.';

  @override
  String get exportNoTextWord =>
      'உரை காணப்படவில்லை. கருப்பு & வெள்ளை வடிகட்டி அல்லது “Word (பக்கப் படங்கள்)” முயற்சிக்கவும்.';

  @override
  String get exportNoTextExcel =>
      'இந்தப் பக்கங்களில் அட்டவணை அல்லது உரை இல்லை.';

  @override
  String get exportNoTextPlain => 'உரை காணப்படவில்லை.';

  @override
  String exportExcelSheetName(int number) {
    return 'பக்கம் $number';
  }

  @override
  String get importFileNoData => 'இந்தக் கோப்பில் தரவு இல்லை.';

  @override
  String get importEnhancingImage => 'படம் மேம்படுத்தப்படுகிறது…';

  @override
  String importOldOfficeUnsupported(String ext, String newExt) {
    return 'பழைய .$ext கோப்பைத் திறக்க முடியாது. அதன் செயலியில் .$newExt ஆகச் சேமிக்கவும்.';
  }

  @override
  String importUnsupportedExt(String ext) {
    return '.$ext கோப்புகள் இன்னும் ஆதரிக்கப்படவில்லை.';
  }

  @override
  String get importFileEmpty => 'இந்தக் கோப்பு காலியாக உள்ளது.';

  @override
  String get importConvertingPdf => 'PDF ஆக மாற்றப்படுகிறது…';

  @override
  String get importPdfNoPages => 'இந்த PDF-இல் பக்கங்கள் இல்லை.';

  @override
  String importPdfTooManyPages(int count, int max) {
    return 'இந்த PDF-இல் $count பக்கங்கள் உள்ளன; வரம்பு $max. முதலில் சிறிய கோப்புகளாகப் பிரிக்கவும்.';
  }

  @override
  String importReadingPdfPage(int current, int total) {
    return 'பக்கம் $current/$total படிக்கப்படுகிறது…';
  }

  @override
  String importPdfPageFailed(int number) {
    return 'PDF-இன் பக்கம் $number-ஐப் படிக்க முடியவில்லை.';
  }

  @override
  String incomingOldOffice(String name, String ext, String newExt) {
    return '“$name” பழைய .$ext கோப்பு. .$newExt ஆகச் சேமித்து மீண்டும் திறக்கவும்.';
  }

  @override
  String incomingUnsupportedType(String name, String appName) {
    return '“$name” கோப்பை $appName திறக்க முடியாது.';
  }

  @override
  String get officeEmptySlide => '(இந்த ஸ்லைடில் உரை இல்லை)';

  @override
  String officePartOfTotal(String name, int part, int total) {
    return '$name (பகுதி $part / $total)';
  }

  @override
  String officeRowsTruncated(int max) {
    return '… $max-க்குப் பிந்தைய வரிசைகள் காட்டப்படவில்லை';
  }

  @override
  String officeDefaultSheetName(int number) {
    return 'தாள் $number';
  }

  @override
  String get officeFileTooLarge =>
      'இந்தக் கோப்பு சாதனத்தில் மாற்ற மிகவும் பெரியது.';

  @override
  String get officePartDamaged =>
      'கோப்பின் ஒரு பகுதி சேதமடைந்துள்ளது அல்லது மிகப் பெரியது.';

  @override
  String officePackageEmpty(String kind) {
    return 'இந்த $kind கோப்பு காலியாக உள்ளது அல்லது சேதமடைந்துள்ளது.';
  }

  @override
  String officePasswordProtected(String kind) {
    return 'இந்த $kind கோப்பு கடவுச்சொல் பூட்டு அல்லது பழைய வடிவில் உள்ளது. அதை நீக்கிவிட்டு மீண்டும் முயற்சிக்கவும்.';
  }

  @override
  String officeInvalidFile(String kind) {
    return 'இது செல்லுபடியாகும் $kind கோப்பு அல்ல.';
  }

  @override
  String officeDamagedFile(String kind) {
    return 'இந்த $kind கோப்பு சேதமடைந்துள்ளது; படிக்க முடியவில்லை.';
  }

  @override
  String get officeNoSlides => 'இந்த விளக்கக்காட்சியில் ஸ்லைடுகள் இல்லை.';

  @override
  String officeTooManySlides(int count, int max) {
    return 'இதில் $count ஸ்லைடுகள் உள்ளன; வரம்பு $max.';
  }

  @override
  String get officeNoSlideText =>
      'இந்த ஸ்லைடுகளில் உரை இல்லை. படங்கள் மட்டுமே இருக்கலாம்.';

  @override
  String get officeInvalidExcel => 'இது செல்லுபடியாகும் Excel கோப்பு அல்ல.';

  @override
  String get officeNoWorkbookData => 'இந்தப் பணிப்புத்தகத்தில் தரவு இல்லை.';

  @override
  String privacyTitle(String appName) {
    return '$appName தனியுரிமைக் கொள்கை';
  }

  @override
  String privacyIntro(String appName) {
    return '$appName (\"செயலி\") உங்கள் சாதனத்திலேயே இயங்கும் ஆவண ஸ்கேனர். இதை மலேசியாவைச் சேர்ந்த தனிப்பட்ட டெவலப்பர் Neoh Kai Zhi (\"நாங்கள்\", \"எங்கள்\") வெளியிடுகிறார். உங்கள் தகவலைச் செயலி என்ன செய்கிறது என்பதை இந்தத் தனியுரிமைக் கொள்கை விளக்குகிறது. சுருக்கமாக: கணக்குகள் இல்லை, விளம்பரங்கள் இல்லை, பகுப்பாய்வு இல்லை, கண்காணிப்பு இல்லை; உங்கள் ஆவணங்களைப் பெறும் சேவையகங்கள் செயலிக்கு இல்லை.';
  }

  @override
  String get privacyS1Title => 'உங்கள் சாதனத்தில் இருப்பவை';

  @override
  String privacyS1L1(String appName) {
    return '$appName கீழ்க்கண்டவற்றைத் தனது தனிப்பட்ட சேமிப்பகத்தில் வைக்கிறது:';
  }

  @override
  String get privacyS1L2 =>
      '• ஸ்கேன் செய்ய நீங்கள் தேர்ந்தெடுக்கும் அடையாள அட்டைகள், ஒப்பந்தங்கள் உள்ளிட்ட எதுவாயினும், நீங்கள் ஸ்கேன் அல்லது இறக்குமதி செய்யும் புகைப்படங்களும் பக்கங்களும்.';

  @override
  String get privacyS1L3 =>
      '• பக்கங்களிலிருந்து அங்கீகரிக்கப்பட்ட உரை (OCR) மற்றும் அதனால் உருவாகும் தேடல் அட்டவணை.';

  @override
  String get privacyS1L4 => '• நீங்கள் வரையும் கையொப்பங்கள்.';

  @override
  String get privacyS1L5 =>
      '• ஆவணத் தலைப்புகள், பிடித்தவை மற்றும் தீம், கேமரா, வரிசை அமைப்புகள்.';

  @override
  String get privacyS1L6 =>
      '• இந்த ஆவணங்களின் எந்தப் பதிப்பை எப்போது ஏற்றீர்கள் என்ற பதிவு; நீங்கள் 13 அல்லது அதற்கு மேற்பட்ட வயதினர் என உறுதிப்படுத்தியது (அந்த \'ஆம்\' மட்டுமே; உங்கள் வயதோ பிறந்த தேதியோ அல்ல); அறிமுகத்தை முடித்தீர்களா என்பது.';

  @override
  String get privacyS1L7 =>
      'இவற்றை நாங்கள் பார்க்கவோ, பெறவோ, மீட்கவோ முடியாது.';

  @override
  String get privacyS2Title => 'அனுமதிகள்';

  @override
  String get privacyS2L1 =>
      '• **கேமரா:** ஆவணங்களை ஸ்கேன் செய்ய மட்டுமே. ஒலி பதிவு செய்யப்படாது.';

  @override
  String get privacyS2L2 =>
      '• **புகைப்படங்கள் மற்றும் கோப்புகள்:** நீங்கள் ஒரு புகைப்படம் அல்லது கோப்பை இறக்குமதி செய்யும்போதும், நீங்கள் கேட்கும்போது ஒரு ஸ்கேனை கேலரியில் சேமிக்கவும் மட்டுமே பயன்படுத்தப்படும். Android 9 மற்றும் பழைய பதிப்புகளில், அந்த \"கேலரியில் சேமி\" செயலுக்கு மட்டுமே சேமிப்பகத்தில் எழுதும் அனுமதி கேட்கப்படும்.';

  @override
  String get privacyS2L3 =>
      'செயலி உங்கள் இடம், தொடர்புகள் அல்லது மைக்ரோஃபோனைப் பயன்படுத்தாது.';

  @override
  String get privacyS3Title =>
      'கணக்கு, விளம்பரம், பகுப்பாய்வு, கண்காணிப்பு இல்லை';

  @override
  String privacyS3L1(String appName) {
    return '$appName-இல் கணக்குகளோ உள்நுழைவோ இல்லை, விளம்பரங்கள் காட்டப்படாது; விளம்பரம், பகுப்பாய்வு, செயலிழப்பு அறிக்கை அல்லது பண்புக்கூறு (attribution) கூறுகள் எதுவும் இல்லை. இது உங்களைப் பற்றிய சுயவிவரத்தை உருவாக்காது; செயலிகள் அல்லது இணையதளங்கள் முழுவதும் உங்களைக் கண்காணிக்காது.';
  }

  @override
  String get privacyS4Title => 'மூன்றாம் தரப்புக் கூறுகள்';

  @override
  String privacyS4L1(String appName) {
    return '• **Google ML Kit உரை அங்கீகாரம்** செயலியில் உள்ள மாதிரிகள் மூலம் சாதனத்திலேயே இயங்கும். $appName உங்கள் படங்களையோ உரையையோ யாருக்கும் அனுப்பாது.';
  }

  @override
  String get privacyS4L2 =>
      '• **கண்டறிதல் தகவல்:** ML Kit SDK பின்வரும் கண்டறிதல் தகவலை HTTPS வழியாக Google-க்கு அனுப்பக்கூடும் என Google ஆவணப்படுத்துகிறது: தயாரிப்பாளர், மாடல், இயங்குதளப் பதிப்பு போன்ற சாதனத் தகவல்; தொகுப்புப் பெயர், பதிப்பு போன்ற செயலித் தகவல்; செயல்திறன் அளவீடுகள்; உங்களையோ உங்கள் சாதனத்தையோ அடையாளம் காணும் நோக்கம் கொண்டிராத, ஒவ்வொரு நிறுவலுக்குமான அடையாளங்காட்டிகள். இது உங்கள் ஆவண உள்ளடக்கம் அல்ல.';

  @override
  String privacyS4L3(String appName) {
    return '• **Android:** $appName வெளியீட்டுப் பதிப்பு இணைய அனுமதியைக் கேட்காது; எனவே இத்தகவல் அனுப்பப்படாது.';
  }

  @override
  String get privacyS4L4 =>
      '• **iPhone மற்றும் iPad:** இணைய அணுகலை முழுமையாக நிறுத்த முடியாது; எனவே ML Kit மேற்கண்ட தகவலை அனுப்பலாம். விவரங்கள்: developers.google.com/ml-kit/ios-data-disclosure மற்றும் developers.google.com/ml-kit/android-data-disclosure.';

  @override
  String get privacyS4L5 => 'இந்தத் தகவல் எதுவும் எங்களுக்குக் கிடைக்காது.';

  @override
  String get privacyS5Title => 'முகப்புத் திரை விட்ஜெட்கள்';

  @override
  String get privacyS5L1 =>
      'விட்ஜெட்கள் உங்களிடம் எத்தனை ஆவணங்கள் உள்ளன, உங்கள் பிடித்தவை, கடைசி ஸ்கேன் தேதி ஆகியவற்றைக் காட்டும். \"சமீபத்திய ஸ்கேன்கள்\" விட்ஜெட் உங்கள் சமீபத்திய ஆவணங்களின் தலைப்புகளையும் பக்க எண்ணிக்கையையும் முகப்புத் திரையில் காட்டும்; அங்கு மற்றவர்கள் அவற்றைப் பார்க்கக்கூடும். ஒரு தலைப்பு முக்கியமானதாக இருந்தால், ஆவணத்தின் பெயரை மாற்றவும் அல்லது அந்த விட்ஜெட்டைச் சேர்க்க வேண்டாம்.';

  @override
  String privacyS5L2(String appName) {
    return 'விட்ஜெட் தரவு சாதனத்திலேயே இருக்கும்; $appName மற்றும் அதன் விட்ஜெட்களுக்கிடையே மட்டுமே பகிரப்படும்.';
  }

  @override
  String get privacyS6Title => 'பகிர்வு மற்றும் ஏற்றுமதி';

  @override
  String privacyS6L1(String appName) {
    return 'நீங்கள் ஏற்றுமதி அல்லது பகிராவிட்டால் எதுவும் சாதனத்தை விட்டு வெளியேறாது. பகிரும் செயலிக்கு அதன் தனியுரிமைக் கொள்கை பொருந்தும். $appName அதைப் பார்க்காது.';
  }

  @override
  String get privacyS6L2 =>
      'செயலியில் உள்ள மின்னஞ்சல் பொத்தானைத் தட்டினால், தொடர்புப் பிரிவில் உள்ள முகவரிக்கு ஒரு புதிய செய்தியுடன் உங்கள் மின்னஞ்சல் செயலி திறக்கும். நீங்களே அனுப்பும் வரை எதுவும் அனுப்பப்படாது.';

  @override
  String get privacyS7Title => 'காப்புப்பிரதி, சேமிப்பு மற்றும் நீக்கம்';

  @override
  String get privacyS7L1 =>
      '• நீங்கள் நீக்கும் வரை அல்லது செயலியை நிறுவல் நீக்கும் வரை ஆவணங்கள் வைத்திருக்கப்படும். ஓர் ஆவணத்தை நீக்கினால் அதன் கோப்புகள் செயலியிலிருந்து அகற்றப்படும். செயல்தவிர் வசதிக்காக மீட்கக்கூடிய ஒரு நகல் சில மணிநேரம் தற்காலிகச் சேமிப்பகத்தில் இருக்கலாம்; பின்னர் அது தானாகவே அழிக்கப்படும்.';

  @override
  String get privacyS7L2 =>
      '• செயலியை நீக்கினால் சேமித்த அனைத்தும் அழிக்கப்படும்.';

  @override
  String get privacyS7L3 =>
      '• Android, iOS இரண்டிலும் செயலியின் தரவு மேகம் மற்றும் சாதனக் காப்புப்பிரதிகளில் சேர்க்கப்படாது. கைபேசியைத் தொலைத்தால், மீட்டமைத்தால் அல்லது மாற்றினால், அல்லது செயலியை நிறுவல் நீக்கினால், உங்கள் ஸ்கேன்களை மீட்டெடுக்க முடியாது. வைத்திருக்க வேண்டியவற்றின் நகல்களை ஏற்றுமதி செய்யவும் அல்லது பகிரவும்.';

  @override
  String get privacyS7L4 =>
      '• அமைப்புகள், பின்னர் \"எனது அனைத்து தரவையும் நீக்கு\" என்பது அனைத்து ஆவணங்கள், கையொப்பங்கள், அமைப்புகளை ஒரே நேரத்தில் செயலியிலிருந்து அகற்றும். உங்கள் ஒப்புதல் பதிவும் இதில் அடங்கும்; எனவே இந்த ஆவணங்களை மீண்டும் ஏற்கச் செயலி கேட்கும். இதைச் செயல்தவிர்க்க முடியாது.';

  @override
  String get privacyS7L5 =>
      '• உங்களைப் பற்றிய எந்தத் தரவையும் நாங்கள் எந்தச் சேவையகத்திலும் வைத்திருக்காததால், உங்கள் சார்பாக அணுக, திருத்த அல்லது நீக்க எங்களிடம் எதுவும் இல்லை. அவை அனைத்தையும் நீங்களே செயலியில் செய்யலாம்.';

  @override
  String get privacyS8Title => 'பாதுகாப்பு';

  @override
  String privacyS8L1(String appName) {
    return 'உங்கள் ஆவணங்கள் செயலியின் தனிப்பட்ட சேமிப்பகத்தில் இருக்கும்; உங்கள் கைபேசியின் இயங்குதளமும், நீங்கள் அமைத்திருந்தால் திரைப் பூட்டும் சாதனக் குறியாக்கமும் அவற்றைப் பாதுகாக்கும். $appName இதற்கு மேல் தனது சொந்தக் குறியாக்கத்தைச் சேர்ப்பதில்லை.';
  }

  @override
  String get privacyS8L2 =>
      'அடையாள அட்டை போன்ற ஆவணங்கள் முக்கியமானவை: திரைப் பூட்டைப் பயன்படுத்தி கவனமாகப் பகிரவும். எந்தச் சேமிப்பும் 100% பாதுகாப்பானது என உறுதியளிக்க முடியாது.';

  @override
  String get privacyS9Title => 'குழந்தைகள்';

  @override
  String privacyS9L1(String appName) {
    return '$appName 13 வயதுக்குட்பட்ட குழந்தைகளை நோக்கியது அல்ல; நாங்கள் யாரிடமிருந்தும் தனிப்பட்ட தகவலைத் தெரிந்தே சேகரிப்பதில்லை. நீங்கள் 13 அல்லது அதற்கு மேற்பட்ட வயதினர் என உறுதிப்படுத்தச் செயலி கேட்கிறது. அந்தப் பதில் சுய அறிவிப்பாகும்: செயலியால் அதைச் சரிபார்க்க முடியாது; உங்கள் \'ஆம்\' என்பதை மட்டுமே வைத்திருக்கும், உங்கள் வயதையோ பிறந்த தேதியையோ அல்ல.';
  }

  @override
  String get privacyS10Title => 'கொள்கை மாற்றங்கள்';

  @override
  String get privacyS10L1 =>
      'இந்தக் கொள்கையைப் பாதிக்கும் வகையில் செயலியின் செயல்பாடு மாறினால், எடுத்துக்காட்டாக உங்கள் சாதனத்திலிருந்து தரவை வெளியே அனுப்பும் ஓர் அம்சத்தைச் சேர்த்தால், அந்தப் பதிப்பு வெளியாகும் முன் இந்தக் கொள்கையைப் புதுப்பித்து \"கடைசியாகப் புதுப்பிக்கப்பட்டது\" தேதியை மாற்றுவோம். அந்த மாற்றம் முக்கியமானதாக இருந்தால், தொடரும் முன் புதிய பதிப்பை ஏற்கச் செயலி கேட்கும்.';

  @override
  String get privacyS11Title => 'தொடர்பு விவரம்';

  @override
  String get privacyS11L1 =>
      'இந்தத் தனியுரிமைக் கொள்கை குறித்த கேள்விகளுக்கு எங்களைத் தொடர்பு கொள்ளவும்:';

  @override
  String get privacyS11L2 =>
      '• **வெளியீட்டாளர்:** Neoh Kai Zhi (தனிப்பட்ட டெவலப்பர்)';

  @override
  String privacyS11L3(String email) {
    return '• **மின்னஞ்சல்:** $email';
  }

  @override
  String get privacyS11L4 =>
      'ஸ்கேன் செய்யப்பட்ட ஆவணங்கள் அல்லது தனிப்பட்ட தகவல்களை மின்னஞ்சல் செய்ய வேண்டாம்.';

  @override
  String termsTitle(String appName) {
    return '$appName சேவை விதிமுறைகள்';
  }

  @override
  String termsIntro(String appName) {
    return '$appName-க்கு வரவேற்கிறோம். $appName செயலியை மலேசியாவைச் சேர்ந்த தனிப்பட்ட டெவலப்பர் Neoh Kai Zhi (\"நாங்கள்\", \"எங்கள்\") வெளியிடுகிறார். செயலியைப் பயன்படுத்துவதற்கு முன் இந்தச் சேவை விதிமுறைகளை (\"விதிமுறைகள்\") கவனமாகப் படிக்கவும். $appName-ஐப் பதிவிறக்குவதன், அணுகுவதன் அல்லது பயன்படுத்துவதன் மூலம், இந்த விதிமுறைகளைப் படித்துப் புரிந்துகொண்டதாக நீங்கள் ஒப்புக்கொள்கிறீர்கள். இவற்றை நீங்கள் ஏற்காவிட்டால், செயலியைப் பயன்படுத்த வேண்டாம்.';
  }

  @override
  String get termsS1Title => 'செயலியைப் பற்றி';

  @override
  String termsS1L1(String appName) {
    return '$appName ஓர் ஆவண ஸ்கேனர். இது பக்க விளிம்புகளைக் கண்டறிந்து, புகைப்படங்களை நேராக்கி மேம்படுத்தி, உரையை அங்கீகரித்து, கையொப்பங்களைச் சேர்த்து, PDF மற்றும் பிற கோப்புகளை ஏற்றுமதி செய்கிறது; அனைத்தும் உங்கள் சாதனத்திலேயே நடக்கும். இதில் கணக்குகளோ மேகச் சேவையோ இல்லை. இதை வெளியிடுபவர் தனிப்பட்ட டெவலப்பர் Neoh Kai Zhi.';
  }

  @override
  String get termsS2Title => 'தகுதி';

  @override
  String termsS2L1(String appName) {
    return '$appName-ஐப் பயன்படுத்த உங்களுக்குக் குறைந்தது 13 வயது இருக்க வேண்டும். இந்த விதிமுறைகளை முதன்முறை ஏற்கும்போது இதை உறுதிப்படுத்தச் செயலி கேட்கும். அந்தப் பதில் சுய அறிவிப்பு, சரிபார்க்கப்படுவதில்லை; செயலி உங்கள் \'ஆம்\' என்பதை மட்டுமே வைத்திருக்கும், உங்கள் வயதையோ பிறந்த தேதியையோ அல்ல.';
  }

  @override
  String get termsS3Title => 'உங்கள் உள்ளடக்கம்';

  @override
  String termsS3L1(String appName) {
    return 'உங்கள் ஆவணங்களுக்கு நீங்களே உரிமையாளர். $appName எதையும் பதிவேற்றாது; நாங்கள் எந்த நகலையும் பெறுவதில்லை, எந்த உரிமையையும் கோருவதில்லை. நீங்கள் ஸ்கேன் செய்து பகிரும் உள்ளடக்கத்திற்கு நீங்களே பொறுப்பு.';
  }

  @override
  String get termsS4Title => 'ஏற்றுக்கொள்ளத்தக்க பயன்பாடு';

  @override
  String termsS4L1(String appName) {
    return '$appName-ஐ இதற்காகப் பயன்படுத்தக் கூடாது:';
  }

  @override
  String get termsS4L2 =>
      '• நகலெடுக்க உங்களுக்கு உரிமையில்லாத ஆவணங்களை ஸ்கேன் செய்தல், நகலெடுத்தல் அல்லது மாற்றுதல்; அல்லது அடையாள ஆவணங்கள், சான்றிதழ்கள், அதிகாரப்பூர்வப் பதிவுகளைப் போலியாக்குதல், பொய்யாக்குதல் அல்லது சிதைத்தல்.';

  @override
  String get termsS4L3 =>
      '• பிறரின் பதிப்புரிமை, தனியுரிமை அல்லது உரிமைகளை மீற.';

  @override
  String get termsS4L4 => '• பொருந்தும் எந்தச் சட்டத்தையும் மீற.';

  @override
  String get termsS4L5 =>
      'அடையாள அட்டை முறை, நீங்கள் உருவாக்க உரிமையுள்ள நகல்களுக்கானது. அடையாள அட்டையின் நகலைப் பகிரும்போது, நீர்க்குறி விருப்பத்தைச் சேர்ப்பதைப் பரிசீலித்து, அது தேவைப்படுபவருடன் மட்டுமே பகிரவும்.';

  @override
  String get termsS5Title => 'உங்கள் தரவிற்கான பொறுப்பு';

  @override
  String termsS5L1(String appName) {
    return '$appName ஆவணங்களை உங்கள் சாதனத்தில் மட்டுமே சேமிக்கிறது; அவற்றைக் காப்புப்பிரதிகளில் சேர்ப்பதில்லை (தனியுரிமைக் கொள்கையைப் பார்க்கவும்). கைபேசியைத் தொலைத்தால், மீட்டமைத்தால் அல்லது மாற்றினால், அல்லது செயலியை நிறுவல் நீக்கினால், உங்கள் ஆவணங்கள் அழிந்துவிடும்; மீட்டெடுக்க முடியாது. முக்கியமானவற்றின் நகல்களை ஏற்றுமதி செய்யவும் அல்லது பகிரவும்.';
  }

  @override
  String get termsS5L2 =>
      'திரைப் பூட்டு மூலம் உங்கள் சாதனத்தைப் பாதுகாப்பதும் உங்கள் பொறுப்பு.';

  @override
  String get termsS6Title => 'ஸ்கேன் மற்றும் உரைத் துல்லியம்';

  @override
  String get termsS6L1 =>
      'விளிம்பு கண்டறிதல், பட மேம்பாடு, உரை அங்கீகாரம் ஆகியவை தானியங்கி; அவை தவறு செய்யலாம். சட்டம், நிதி அல்லது மருத்துவம் போன்ற முக்கியமான எதற்கும் நம்புவதற்கு முன், ஸ்கேன் செய்த பக்கங்களையும் அங்கீகரிக்கப்பட்ட உரையையும் சரிபார்க்கவும்.';

  @override
  String termsS6L2(String appName) {
    return 'ஸ்கேன் செல்லுபடியாகுமா என்பதைப் பெறும் நிறுவனமே முடிவு செய்யும், $appName அல்ல.';
  }

  @override
  String get termsS7Title => 'உரிமம் மற்றும் உரிமை';

  @override
  String termsS7L1(String appName) {
    return 'உங்கள் சொந்தத் தனிப்பட்ட அல்லது வணிகப் பயன்பாட்டிற்காக $appName-ஐ நிறுவிப் பயன்படுத்தலாம். பொருந்தும் சட்டம் அனுமதிப்பதைத் தவிர, செயலியை நகலெடுக்கவோ, மறுவிற்பனை செய்யவோ, மறுவிநியோகம் செய்யவோ, அதிலுள்ள அறிவிப்புகளை அகற்றவோ கூடாது.';
  }

  @override
  String termsS7L2(String appName) {
    return '$appName-இல் அவரவர் உரிமங்களின் கீழ் உள்ள மூன்றாம் தரப்புத் திறந்த மூலக் கூறுகள் அடங்கும்; அவை செயலியில் அமைப்புகள் > திறந்த மூல உரிமங்கள் என்பதில் பட்டியலிடப்பட்டுள்ளன.';
  }

  @override
  String get termsS8Title => 'உத்தரவாத மறுப்பு';

  @override
  String termsS8L1(String appName) {
    return 'பொருந்தும் சட்டம் அனுமதிக்கும் அதிகபட்ச அளவில், $appName **\"உள்ளது உள்ளபடி\"** மற்றும் **\"கிடைக்கும் நிலையில்\"** என்ற அடிப்படையில் வழங்கப்படுகிறது.';
  }

  @override
  String get termsS8L2 => 'நாங்கள் உத்தரவாதம் அளிக்காதவை:';

  @override
  String get termsS8L3 =>
      '• செயலி உங்கள் குறிப்பிட்ட தேவைகளைப் பூர்த்தி செய்யும்.';

  @override
  String get termsS8L4 =>
      '• செயலி எப்போதும் கிடைக்கும், தடையின்றி, பாதுகாப்பாக அல்லது பிழையின்றி இயங்கும்.';

  @override
  String get termsS8L5 =>
      '• ஸ்கேன்கள், மேம்பாடுகள், ஏற்றுமதிகள் அல்லது அங்கீகரிக்கப்பட்ட உரை எப்போதும் முழுமையாக, துல்லியமாக அல்லது ஒரு குறிப்பிட்ட நோக்கத்திற்கு ஏற்றதாக இருக்கும்.';

  @override
  String get termsS9Title => 'பொறுப்பு வரம்பு';

  @override
  String termsS9L1(String appName) {
    return 'பொருந்தும் சட்டம் அனுமதிக்கும் அதிகபட்ச அளவில், செயலியைப் பயன்படுத்துவதாலோ பயன்படுத்த இயலாமையாலோ எழும் அல்லது அதனுடன் தொடர்புடைய இழப்புகளுக்கோ சேதங்களுக்கோ நாங்கள் பொறுப்பல்ல.';
  }

  @override
  String get termsS9L2 =>
      'சட்டம் அனுமதிக்கும் அளவில், பின்வருவனவற்றால் ஏற்படும் இழப்புகளும் விளைவுகளும் இதில் அடங்கும்:';

  @override
  String get termsS9L3 =>
      '• சாதனம் தொலைந்த, மீட்டமைக்கப்பட்ட அல்லது மாற்றப்பட்ட பிறகு உட்பட, தொலைந்த, நீக்கப்பட்ட அல்லது மீட்க முடியாத ஆவணங்கள்.';

  @override
  String get termsS9L4 =>
      '• துல்லியமற்றதாக அல்லது முழுமையற்றதாக மாறும் ஸ்கேன்கள் அல்லது அங்கீகரிக்கப்பட்ட உரையை நம்புவது.';

  @override
  String get termsS9L5 => '• மற்ற செயலி அல்லது நபருடன் பகிர்வது.';

  @override
  String get termsS9L6 =>
      '• எங்கள் கட்டுப்பாட்டிற்கு அப்பாற்பட்ட சாதனம், OS அல்லது சேமிப்பகக் கோளாறுகள்.';

  @override
  String get termsS9L7 =>
      'பொருந்தும் சட்டத்தின்கீழ் சட்டப்படி விலக்கவோ வரம்பிடவோ முடியாத எந்தப் பொறுப்பையும் சட்ட உரிமையையும் விலக்குவது அல்லது வரம்பிடுவது இந்த விதிமுறைகளின் நோக்கமல்ல.';

  @override
  String get termsS10Title => 'செயலி மாற்றங்கள் & நிறுத்தம்';

  @override
  String termsS10L1(String appName) {
    return '$appName-இன் எந்த அம்சத்தையும் செயல்பாட்டையும் எந்த நேரத்திலும் நாங்கள் மாற்றலாம், புதுப்பிக்கலாம், இடைநிறுத்தலாம், கட்டுப்படுத்தலாம் அல்லது நிறுத்தலாம்; எந்தக் குறிப்பிட்ட அம்சத்தையும் காலவரையின்றிப் பராமரிக்க நாங்கள் கடமைப்பட்டிருக்கவில்லை.';
  }

  @override
  String get termsS11Title => 'விதிமுறை மாற்றங்கள்';

  @override
  String get termsS11L1 =>
      'இந்த விதிமுறைகளை நாங்கள் அவ்வப்போது புதுப்பிக்கலாம். மாற்றங்கள் செய்யப்படும்போது, புதுப்பிக்கப்பட்ட விதிமுறைகள் செயலியில் கிடைக்கச் செய்யப்பட்டு, \"கடைசியாகப் புதுப்பிக்கப்பட்டது\" தேதி திருத்தப்படும்.';

  @override
  String get termsS11L2 =>
      'விதிமுறைகள் முக்கியமான வகையில் மாறினால், தொடரும் முன் புதிய பதிப்பை ஏற்கச் செயலி கேட்கும்; நீங்கள் ஏற்ற பதிப்பின் பதிவையும் அது வைத்திருக்கும்.';

  @override
  String termsS11L3(String appName) {
    return 'புதுப்பிக்கப்பட்ட விதிமுறைகள் கிடைக்கச் செய்யப்பட்ட பிறகு நீங்கள் $appName-ஐத் தொடர்ந்து பயன்படுத்தினால், பொருந்தும் சட்டம் அனுமதிக்கும் அளவில், உங்கள் பயன்பாடு புதுப்பிக்கப்பட்ட விதிமுறைகளுக்கு உட்பட்டது.';
  }

  @override
  String get termsS12Title => 'ஆளும் சட்டம்';

  @override
  String get termsS12L2 =>
      'இந்த விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கையின் மொழிபெயர்ப்புகள் வசதிக்காக வழங்கப்படுகின்றன. மொழிபெயர்ப்பு ஆங்கிலப் பதிப்பிலிருந்து வேறுபட்டால், நீங்கள் வசிக்கும் இடத்தின் சட்டம் வேறுவிதமாகக் கூறினால் தவிர, ஆங்கிலப் பதிப்பே பொருந்தும்.';

  @override
  String get termsS12L1 =>
      'உங்கள் சொந்த நாட்டின் கட்டாய நுகர்வோர் பாதுகாப்புச் சட்டங்கள் இதனை மீறி உங்களுக்கு கூடுதல் உரிமைகளை வழங்கும் இடங்களைத் தவிர, இந்த விதிமுறைகள் மலேசியாவின் சட்டங்களால் நிர்வகிக்கப்படுகின்றன.';

  @override
  String get termsS13Title => 'தொடர்பு விவரம்';

  @override
  String termsS13L1(String appName) {
    return 'இந்த விதிமுறைகள் அல்லது $appName குறித்த கேள்விகளுக்கு எங்களைத் தொடர்பு கொள்ளவும்:';
  }

  @override
  String get termsS13L2 =>
      '• **வெளியீட்டாளர்:** Neoh Kai Zhi (தனிப்பட்ட டெவலப்பர்)';

  @override
  String termsS13L3(String email) {
    return '• **மின்னஞ்சல்:** $email';
  }

  @override
  String get commonOk => 'சரி';

  @override
  String errorWidgetDebug(String detail) {
    return 'திரையின் இந்தப் பகுதியைக் காட்ட முடியவில்லை.\n\n$detail';
  }

  @override
  String get errorWidgetRelease =>
      'திரையின் இந்தப் பகுதியைக் காட்ட முடியவில்லை. பின்சென்று மீண்டும் முயற்சிக்கவும்.';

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
      other: 'டெவலப்பர் விருப்பங்களை மாற்ற இன்னும் $remaining தட்டல்கள்.',
      one: 'டெவலப்பர் விருப்பங்களை மாற்ற இன்னும் 1 தட்டல்.',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsResetSnack => 'விருப்பங்கள் மீட்டமைக்கப்பட்டன';

  @override
  String get devTurnOffSubtitle =>
      'நிறுத்தினால் அனைத்து விருப்பங்களும் மீட்டமைக்கப்படும்.';

  @override
  String get devSectionDetection => 'கண்டறிதல்';

  @override
  String get devLearnedModelTitle => 'கற்ற பக்க மாதிரி';

  @override
  String get devLearnedModelSubtitle =>
      'முதலில் பக்கத்தைக் கண்டறியும்; பழைய முறை மாற்று.';

  @override
  String get devModelThreads => 'மாதிரி இழைகள்';

  @override
  String get devLiveModelTitle => 'நேரடி முன்னோட்டத்தில் மாதிரி';

  @override
  String get devLiveModelSubtitle =>
      'கேமரா எல்லையும் இதே மாதிரியைப் பயன்படுத்தும்.';

  @override
  String get devWorkersTitle => 'பணியாளர்கள்';

  @override
  String devWorkersAutoHint(int count) {
    return 'தானியங்கி = $count';
  }

  @override
  String get devNativeCodecTitle => 'நேட்டிவ் புகைப்பட கோடெக்';

  @override
  String get devNativeCodecSubtitle =>
      'கைபேசியே புகைப்படங்களைக் குறியாக்கம் செய்யும் (Android).';

  @override
  String get devNativeWarpTitle => 'நேட்டிவ் பக்க வெட்டு';

  @override
  String get devNativeWarpSubtitle =>
      'முழுப் புகைப்படத்திலிருந்து கைபேசியே பக்கத்தை வெட்டும்.';

  @override
  String get devTimingTitle => 'நேரச் சுருக்கம்';

  @override
  String get devTimingSubtitle =>
      'இறக்குமதிக்குப் பின் ஒவ்வொரு கட்டத்தின் நேரம்.';

  @override
  String get devDetectorBenchmarkTitle => 'கண்டறிதல் சோதனை';

  @override
  String get devDetectorBenchmarkSubtitle =>
      'புகைப்படங்களைக் குறி, கண்டறிதலை அளவிடு';

  @override
  String get devModelSpeedTitle => 'மாதிரி வேகம்';

  @override
  String get devCheckingModel => 'மாதிரிக் கோப்பைச் சரிபார்க்கிறது…';

  @override
  String get devNoModelFile => 'மாதிரிக் கோப்பு இல்லை';

  @override
  String devModelFileSize(String mb) {
    return 'மாதிரிக் கோப்பு · $mb MB';
  }

  @override
  String get devModelFileUnreadable => 'மாதிரிக் கோப்பைப் படிக்க முடியவில்லை';

  @override
  String get devReloadModelTitle => 'மாதிரியை மீண்டும் ஏற்று';

  @override
  String get devReloadModelSubtitle => 'புதிய மாதிரியை உடனே பயன்படுத்து';

  @override
  String get devLoadingModel => 'மாதிரி ஏற்றப்படுகிறது…';

  @override
  String get devMeasuring => 'அளவிடுகிறது…';

  @override
  String get devModelOpenFailed =>
      'மாதிரியைத் திறக்க முடியவில்லை (இல்லை, சேதமடைந்துள்ளது அல்லது ஆதரிக்கப்படவில்லை).';

  @override
  String devMeasureFailed(String error) {
    return 'அளவீடு தோல்வி: $error';
  }

  @override
  String incomingTooManyFiles(int count) {
    return 'முதல் $count கோப்புகள் மட்டுமே திறக்கப்பட்டன.';
  }

  @override
  String incomingNotSharedAsFile(String name) {
    return '“$name” கோப்பாகப் பகிரப்படாததால் அதைத் திறக்க முடியவில்லை.';
  }

  @override
  String incomingFileTooLarge(String name) {
    return '“$name” 100 MB-ஐ விட பெரியது.';
  }

  @override
  String incomingShareTooLarge(String name) {
    return '“$name” ஒரு பகிர்வின் 300 MB வரம்பை மீறும்.';
  }

  @override
  String incomingCouldNotRead(String name) {
    return '“$name” கோப்பைப் படிக்க முடியவில்லை.';
  }

  @override
  String get incomingSharedTextFailed =>
      'பகிரப்பட்ட உரையைத் திறக்க முடியவில்லை.';

  @override
  String get incomingSharedTextName => 'பகிரப்பட்ட உரை';

  @override
  String get errorNotEnoughSpace => 'போதுமான சேமிப்பிடம் இல்லை';

  @override
  String get errorNoAppToOpen => 'இந்தக் கோப்பைத் திறக்க செயலி இல்லை';

  @override
  String get errorFileNotFound => 'கோப்பு கிடைக்கவில்லை';

  @override
  String get errorPermissionDenied => 'அனுமதி மறுக்கப்பட்டது';

  @override
  String get errorNoFilePicker =>
      'கணினி கோப்புத் தேர்வியைத் திறக்க முடியவில்லை';

  @override
  String get defaultDocumentFileName => 'ஆவணம்';

  @override
  String get consentPointNoTrackingIos =>
      'கணக்குகள், விளம்பரங்கள் அல்லது கண்காணிப்பு இல்லை. iOS-இல், Google ML Kit உரை அறிதல் அடிப்படை நோயறிதல் தரவை Google-க்கு அனுப்பக்கூடும் (உங்கள் ஆவணங்களை ஒருபோதும் அனுப்பாது).';

  @override
  String get pageManagerDeleteUndoNote =>
      'தேர்ந்தெடுக்கப்பட்ட பக்கங்கள் இந்த ஆவணத்திலிருந்து அகற்றப்படும். இதை உடனே செயல்தவிர்க்கலாம்.';

  @override
  String get commonSelect => 'தேர்ந்தெடு';

  @override
  String get commonCancelling => 'ரத்து செய்கிறது…';

  @override
  String get homeImportCancelled => 'இறக்குமதி ரத்து செய்யப்பட்டது';

  @override
  String get cameraFlashOff => 'ஃப்ளாஷ்: அணைப்பு';

  @override
  String get cameraFlashAuto => 'ஃப்ளாஷ்: தானியங்கி';

  @override
  String get cameraFlashOn => 'ஃப்ளாஷ்: இயக்கம்';

  @override
  String get cropCornerTopLeft => 'மேல்-இடது மூலை';

  @override
  String get cropCornerTopRight => 'மேல்-வலது மூலை';

  @override
  String get cropCornerBottomRight => 'கீழ்-வலது மூலை';

  @override
  String get cropCornerBottomLeft => 'கீழ்-இடது மூலை';

  @override
  String cropCornerSemantics(String corner, int x, int y) {
    return '$corner, இடதுபுறத்திலிருந்து $x%, மேலிருந்து $y%';
  }

  @override
  String get cropMoveLeft => 'இடதுபுறம் நகர்த்து';

  @override
  String get cropMoveRight => 'வலதுபுறம் நகர்த்து';

  @override
  String get cropMoveUp => 'மேலே நகர்த்து';

  @override
  String get cropMoveDown => 'கீழே நகர்த்து';
}

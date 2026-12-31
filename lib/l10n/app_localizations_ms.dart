// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class AppLocalizationsMs extends AppLocalizations {
  AppLocalizationsMs([String locale = 'ms']) : super(locale);

  @override
  String get appTitle => 'Snappaper';

  @override
  String get commonCancel => 'Batal';

  @override
  String get commonDone => 'Selesai';

  @override
  String get commonSave => 'Simpan';

  @override
  String get commonDelete => 'Padam';

  @override
  String get commonUndo => 'Buat asal';

  @override
  String get commonRedo => 'Buat semula';

  @override
  String get commonReset => 'Set semula';

  @override
  String get commonApply => 'Guna';

  @override
  String get commonClose => 'Tutup';

  @override
  String get commonClear => 'Kosongkan';

  @override
  String get commonBack => 'Kembali';

  @override
  String get commonNext => 'Seterusnya';

  @override
  String get commonSkip => 'Langkau';

  @override
  String get commonTryAgain => 'Cuba lagi';

  @override
  String get commonMoreOptions => 'Lagi pilihan';

  @override
  String get commonLoading => 'Memuatkan';

  @override
  String get commonWorking => 'Memproses…';

  @override
  String get commonSaving => 'Menyimpan…';

  @override
  String get commonPreparing => 'Menyediakan…';

  @override
  String get commonApplying => 'Menggunakan…';

  @override
  String get commonEdit => 'Sunting';

  @override
  String get commonShare => 'Kongsi';

  @override
  String get commonCopy => 'Salin';

  @override
  String get commonRemove => 'Buang';

  @override
  String get commonNew => 'Baharu';

  @override
  String get commonKeepEditing => 'Terus menyunting';

  @override
  String get commonDiscard => 'Buang';

  @override
  String get commonDiscardChangesTitle => 'Buang perubahan?';

  @override
  String get commonDiscardChangesMessage => 'Perubahan anda belum digunakan.';

  @override
  String get commonDiscardUnsavedMessage => 'Perubahan anda belum disimpan.';

  @override
  String get commonCopiedToClipboard => 'Disalin ke papan keratan';

  @override
  String get commonSelectAll => 'Pilih semua';

  @override
  String get commonDeselectAll => 'Nyahpilih semua';

  @override
  String commonSelectedCount(int count) {
    return '$count dipilih';
  }

  @override
  String commonPageIndexOfTotal(int current, int total) {
    return 'Halaman $current daripada $total';
  }

  @override
  String commonPageNumber(int number) {
    return 'Halaman $number';
  }

  @override
  String commonWasPageNumber(int number) {
    return 'asal halaman $number';
  }

  @override
  String commonActiveLabel(String label) {
    return '$label, aktif';
  }

  @override
  String get commonPreviousPage => 'Halaman sebelum';

  @override
  String get commonNextPage => 'Halaman seterusnya';

  @override
  String get commonCompare => 'Banding';

  @override
  String get commonCompareOriginal => 'Banding dengan asal';

  @override
  String get commonReview => 'Semak';

  @override
  String get commonAll => 'Semua';

  @override
  String get commonPages => 'Halaman';

  @override
  String commonOfTotal(int selected, int total) {
    return '$selected / $total';
  }

  @override
  String get commonScan => 'Imbas';

  @override
  String get commonGallery => 'Galeri';

  @override
  String get commonAuto => 'Auto';

  @override
  String get commonCrop => 'Pangkas';

  @override
  String get commonFilter => 'Penapis';

  @override
  String get commonAdjust => 'Laras';

  @override
  String get commonRetake => 'Ulang';

  @override
  String get commonRotateLeft => 'Putar kiri';

  @override
  String get commonRotateRight => 'Putar kanan';

  @override
  String get commonRename => 'Namakan semula';

  @override
  String get commonSearchHint => 'Cari tajuk dan teks imbasan';

  @override
  String get commonClearSearch => 'Kosongkan carian';

  @override
  String get commonSaveToDevice => 'Simpan ke peranti';

  @override
  String get commonSaveInProgress => 'Simpanan sedang berjalan.';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count halaman',
    );
    return '$_temp0';
  }

  @override
  String resultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hasil',
    );
    return '$_temp0';
  }

  @override
  String dateToday(String time) {
    return 'Hari ini, $time';
  }

  @override
  String dateYesterday(String time) {
    return 'Semalam, $time';
  }

  @override
  String dateMonthDayTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String get errorSystem => 'ralat sistem berlaku';

  @override
  String get errorFileIo => 'fail tidak dapat dibaca atau ditulis';

  @override
  String get errorUnsupportedFormat => 'format fail tidak disokong';

  @override
  String get errorOutOfMemory => 'peranti kehabisan memori';

  @override
  String get errorTimeout => 'masa terlalu lama';

  @override
  String get errorUnexpected => 'Tidak dapat menyelesaikannya. Cuba lagi.';

  @override
  String get settingsTitle => 'Tetapan';

  @override
  String get settingsSectionAppearance => 'Penampilan';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeSystem => 'Sistem';

  @override
  String get settingsThemeLight => 'Cerah';

  @override
  String get settingsThemeDark => 'Gelap';

  @override
  String get settingsLanguage => 'Bahasa';

  @override
  String settingsLanguageSystemSummary(String language) {
    return 'Lalai sistem ($language)';
  }

  @override
  String get languagePickerTitle => 'Bahasa';

  @override
  String get languageSystemDefault => 'Lalai sistem';

  @override
  String languageSystemSubtitle(String language) {
    return 'Ikut peranti anda ($language)';
  }

  @override
  String get languageNameEn => 'Bahasa Inggeris';

  @override
  String get languageNameMs => 'Bahasa Melayu';

  @override
  String get languageNameTa => 'Bahasa Tamil';

  @override
  String get languageNameZhHans => 'Bahasa Cina Ringkas';

  @override
  String get languageNameZhHant => 'Bahasa Cina Tradisional';

  @override
  String get settingsSectionCamera => 'Kamera';

  @override
  String get settingsAutoCapture => 'Tangkap automatik';

  @override
  String get settingsCameraQuality => 'Kualiti kamera';

  @override
  String get settingsQualityFast => 'Pantas';

  @override
  String get settingsQualityHd => 'HD';

  @override
  String get settingsQualityMax => 'Maks';

  @override
  String get settingsQualityFastName => 'Pantas (1080p)';

  @override
  String get settingsQualityHdName => 'HD (4K)';

  @override
  String get settingsQualityMaxName => 'Maksimum';

  @override
  String get settingsQualityFastDesc =>
      '1080p. Garis panduan paling lancar; teks kecil agak lembut.';

  @override
  String get settingsQualityHdDesc =>
      '4K. Teks tajam pada satu halaman penuh dengan garis lancar. Disyorkan.';

  @override
  String get settingsQualityMaxDesc =>
      'Maksimum kamera. Paling tajam untuk halaman kecil atau jauh; garis boleh perlahan pada sesetengah telefon.';

  @override
  String settingsQualityReducedNote(String chosen, String active) {
    return '$chosen perlahan pada telefon ini, jadi kamera menggunakan $active. Pilih $chosen semula untuk cuba lagi.';
  }

  @override
  String get settingsAutoAdjustQuality => 'Laras kualiti automatik';

  @override
  String get settingsAutoAdjustQualitySubtitle =>
      'Merendahkan kualiti jika telefon ini tidak dapat menampung';

  @override
  String get settingsSectionMore => 'Lagi';

  @override
  String get settingsHomeWidgets => 'Widget skrin utama';

  @override
  String get settingsAbout => 'Perihal';

  @override
  String get settingsDeveloperOptions => 'Pilihan pembangun';

  @override
  String get settingsSectionYourData => 'Data anda';

  @override
  String get settingsDeleteAllData => 'Padam semua data saya';

  @override
  String get settingsDeleteAllDataTitle => 'Padam semua data saya?';

  @override
  String get settingsDeleteAllDataMessage =>
      'Ini memadam semua dokumen, tandatangan dan tetapan daripada peranti ini, termasuk persetujuan anda terhadap Terma dan Dasar Privasi. Ia tidak boleh dibuat asal dan tiada sandaran.';

  @override
  String get settingsDeleteAllDataConfirm => 'Padam semua';

  @override
  String get settingsDeletingAllData => 'Memadam semua data…';

  @override
  String get settingsDeleteAllDataError =>
      'Sesetengah data tidak dapat dipadam. Sila cuba lagi.';

  @override
  String get aboutTitle => 'Perihal';

  @override
  String aboutVersion(String version, String build) {
    return 'Versi $version+$build';
  }

  @override
  String get aboutVersionUnavailable => 'Versi tidak tersedia';

  @override
  String get aboutTaglineTitle => 'Pengimbas poket anda';

  @override
  String get aboutTaglineBody =>
      'Foto kertas menjadi halaman PDF yang bersih dan rata.';

  @override
  String get aboutSectionFeatures => 'Ciri-ciri';

  @override
  String get aboutFeatureCropTitle => 'Imbasan pangkas automatik';

  @override
  String get aboutFeatureCropDesc =>
      'Tepi dikesan dan diluruskan, walaupun bertindih atau berbayang.';

  @override
  String get aboutFeatureFiltersTitle => 'Penapis pembersihan';

  @override
  String get aboutFeatureFiltersDesc =>
      'Tiada bayang, hitam putih, skala kelabu.';

  @override
  String get aboutFeatureOcrTitle => 'Pengecaman teks';

  @override
  String get aboutFeatureOcrDesc =>
      'Baca teks pada halaman dan hantar ke Word.';

  @override
  String get aboutFeaturePdfTitle => 'PDF, tandatangan dan kongsi';

  @override
  String get aboutFeaturePdfDesc =>
      'Gabungkan halaman, tandatangan dan kongsi.';

  @override
  String get aboutSectionLegal => 'Perundangan';

  @override
  String get aboutPrivacyPolicy => 'Dasar Privasi';

  @override
  String get aboutTermsOfService => 'Terma Perkhidmatan';

  @override
  String get aboutReplayIntro => 'Main semula pengenalan';

  @override
  String get aboutOpenSourceLicenses => 'Lesen sumber terbuka';

  @override
  String get aboutDevOffSnack => 'Pilihan pembangun dimatikan.';

  @override
  String get aboutDevOnSnack =>
      'Pilihan pembangun dihidupkan. Cari dalam Tetapan.';

  @override
  String get aboutDevEnableTitle => 'Hidupkan pilihan pembangun?';

  @override
  String get aboutDevEnableBody =>
      'Pilihan ini untuk menguji pengimbas. Menukarnya mungkin memperlahankan imbasan atau mengurangkan ketepatan. Anda boleh mematikannya bila-bila masa.';

  @override
  String get aboutDevEnableConfirm => 'Hidupkan';

  @override
  String get consentSaveError =>
      'Tidak dapat menyimpan pilihan anda. Sila cuba lagi.';

  @override
  String get consentTitleReconsent => 'Kami mengemas kini terma kami';

  @override
  String get consentTitleFirst => 'Sebelum anda bermula';

  @override
  String consentIntroReconsent(String appName) {
    return 'Sila semak dokumen terkini untuk terus menggunakan $appName.';
  }

  @override
  String consentIntroFirst(String appName) {
    return '$appName mengimbas dan menyimpan dokumen anda pada telefon ini. Ini bermaksud:';
  }

  @override
  String get consentPointLocal =>
      'Imbasan anda kekal pada peranti ini. Ia tidak dimuat naik ke mana-mana.';

  @override
  String get consentPointNoTracking =>
      'Tiada akaun, iklan, analitik atau penjejakan.';

  @override
  String get consentPointNoBackup =>
      'Tiada sandaran. Eksport atau kongsi salinan apa-apa yang perlu disimpan.';

  @override
  String get consentAgreePrefix => 'Saya bersetuju dengan ';

  @override
  String get consentAgreeMiddle => ' dan ';

  @override
  String get consentAgreeSuffix => '.';

  @override
  String get consentAgeConfirm => 'Saya berumur 13 tahun ke atas.';

  @override
  String get consentContinue => 'Setuju dan teruskan';

  @override
  String get consentDeclineNote =>
      'Jika anda tidak bersetuju, sila tutup aplikasi.';

  @override
  String get onboardingSlide1Title => 'Imbas halaman dalam beberapa saat';

  @override
  String onboardingSlide1Body(String appName) {
    return '$appName mengesan tepi halaman pada kamera dan meluruskannya untuk anda.';
  }

  @override
  String get onboardingSlide2Title => 'Bersihkan, kemudian kongsi';

  @override
  String get onboardingSlide2Body =>
      'Laras halaman, baca teksnya, tandatangan, dan eksport sebagai PDF bila sedia.';

  @override
  String get onboardingSlide3Title => 'Imbasan anda kekal bersama anda';

  @override
  String get onboardingSlide3Point1 =>
      'Imbasan anda disimpan pada peranti ini. Aplikasi ini tiada pelayan untuk muat naik.';

  @override
  String get onboardingSlide3Point2 =>
      'Kamera digunakan semasa anda mengimbas, dan galeri hanya apabila anda memilih atau menyimpan foto.';

  @override
  String get onboardingSlide3Point3 =>
      'Fail hanya keluar daripada aplikasi apabila anda berkongsi, mengeksport atau menyimpannya.';

  @override
  String get onboardingConsentAccepted =>
      'Anda telah menerima Terma Perkhidmatan dan Dasar Privasi.';

  @override
  String onboardingConsentAcceptedAt(String date) {
    return 'Anda telah menerima Terma Perkhidmatan dan Dasar Privasi ($date).';
  }

  @override
  String get onboardingConsentNotAccepted =>
      'Anda belum menerima Terma Perkhidmatan dan Dasar Privasi semasa.';

  @override
  String get onboardingGetStarted => 'Mula sekarang';

  @override
  String get onboardingSampleBadge => 'CONTOH';

  @override
  String get onboardingScanPreviewLabel =>
      'Contoh: halaman digariskan oleh pengimbas';

  @override
  String get onboardingLibraryPreviewLabel =>
      'Contoh: dokumen dalam pustaka dengan tindakan PDF dan kongsi';

  @override
  String get onboardingSampleDocument => 'Dokumen contoh';

  @override
  String legalLastUpdated(String date) {
    return 'Kemas Kini Terakhir: $date';
  }

  @override
  String get legalCopyTooltip => 'Salin teks';

  @override
  String get legalEmailTooltip => 'E-mel pembangun';

  @override
  String legalNoEmailApp(String email) {
    return 'Tiada aplikasi e-mel ditemui. Alamat disalin: $email';
  }

  @override
  String get licensesTitle => 'Lesen sumber terbuka';

  @override
  String get licensesLoadError => 'Tidak dapat memuatkan lesen sumber terbuka.';

  @override
  String get licensesOtherGroup => 'Lain-lain';

  @override
  String get homeDocumentsTitle => 'Dokumen';

  @override
  String get homeNoDocsToSearch => 'Tiada dokumen untuk dicari lagi.';

  @override
  String get homeDocUnavailable => 'Dokumen itu tidak lagi tersedia.';

  @override
  String get homeNeedTwoToMerge =>
      'Anda memerlukan sekurang-kurangnya dua dokumen untuk digabung.';

  @override
  String get homeMergeDocuments => 'Gabung dokumen';

  @override
  String get homeUpdateFavFailed => 'Tidak dapat mengemas kini kegemaran';

  @override
  String get homeLoadError => 'Tidak dapat memuatkan dokumen anda';

  @override
  String get homeCancelSelection => 'Batal pilihan';

  @override
  String get homeSharePdfs => 'Kongsi PDF';

  @override
  String get homeMergeTooltip => 'Gabung jadi satu dokumen';

  @override
  String get homeListView => 'Paparan senarai';

  @override
  String get homeGridView => 'Paparan grid';

  @override
  String get homeSortTooltip => 'Isih';

  @override
  String get homeSortByHeader => 'Isih ikut';

  @override
  String get sortNewest => 'Terbaharu dahulu';

  @override
  String get sortOldest => 'Terlama dahulu';

  @override
  String get sortNameAsc => 'Nama (A–Z)';

  @override
  String get sortNameDesc => 'Nama (Z–A)';

  @override
  String get sortMostPages => 'Paling banyak halaman';

  @override
  String get sortFewestPages => 'Paling sedikit halaman';

  @override
  String homeFilterAll(int count) {
    return 'Semua ($count)';
  }

  @override
  String homeFilterFavorites(int count) {
    return 'Kegemaran ($count)';
  }

  @override
  String get homeFavAdd => 'Tambah ke kegemaran';

  @override
  String get homeFavRemove => 'Buang daripada kegemaran';

  @override
  String get homeBadgeText => 'Teks';

  @override
  String homeEnhancingBadge(int ready, int total) {
    return 'Memperbaiki $ready/$total';
  }

  @override
  String get homeFoundInText => 'Ditemui dalam teks imbasan';

  @override
  String get homeEmptyTitle => 'Imbas dokumen pertama anda';

  @override
  String get homeEmptySubtitle =>
      'Imbas halaman atau import foto untuk bermula.';

  @override
  String get homeEmptyStartScan => 'Mula mengimbas';

  @override
  String get homeEmptyImportGallery => 'Import daripada galeri';

  @override
  String get homeNoFavoritesTitle => 'Tiada kegemaran lagi';

  @override
  String get homeNoFavoritesBody =>
      'Ketik bintang pada dokumen untuk menyematkannya di sini.';

  @override
  String homeNoResultsFor(String query) {
    return 'Tiada hasil untuk “$query”';
  }

  @override
  String get homeNoMatchesTitle => 'Tiada padanan';

  @override
  String get homeOnlyFavoritesSearched => 'Hanya kegemaran anda dicari.';

  @override
  String get homeNoResultsBody =>
      'Semak ejaan atau cuba kurang perkataan. Carian juga memeriksa teks yang telah diekstrak.';

  @override
  String get homeSearchAllDocs => 'Cari semua dokumen';

  @override
  String get homeLoadingDocs => 'Memuatkan dokumen anda';

  @override
  String homeDeleteDocTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Padam $count dokumen?',
      one: 'Padam dokumen?',
    );
    return '$_temp0';
  }

  @override
  String homeDeleteDocMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ia akan dipadam daripada peranti ini. Anda masih boleh buat asal selepas ini.',
      one: 'Ia akan dipadam daripada peranti ini. Anda masih boleh buat asal selepas ini.',
    );
    return '$_temp0';
  }

  @override
  String homeDeletedSingleSnack(String title) {
    return 'Dipadam “$title”';
  }

  @override
  String homeDeletedMultiSnack(int count) {
    return 'Dipadam $count dokumen';
  }

  @override
  String homeImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fail diimport. Cari dalam pustaka.',
      one: '1 fail diimport.',
    );
    return '$_temp0';
  }

  @override
  String homeImportFailed(String error) {
    return 'Import gagal: $error';
  }

  @override
  String homeSaveScanFailed(String error) {
    return 'Tidak dapat menyimpan imbasan: $error';
  }

  @override
  String homeOpeningPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Membuka $count foto…',
    );
    return '$_temp0';
  }

  @override
  String homeOpenFilePickerFailed(String error) {
    return 'Tidak dapat membuka pemilih fail: $error';
  }

  @override
  String get homeFileTypeUnsupported => 'Jenis fail itu tidak disokong.';

  @override
  String homeFileTypeAllowed(String extensions) {
    return 'Sila pilih fail .$extensions.';
  }

  @override
  String homeFileEmpty(String name) {
    return '“$name” kosong.';
  }

  @override
  String get homeFileTooLarge => 'Fail ini lebih besar daripada 100 MB.';

  @override
  String homeCouldNotReadFile(String error) {
    return 'Tidak dapat membaca fail itu: $error';
  }

  @override
  String homeImportingFile(String name) {
    return 'Mengimport $name…';
  }

  @override
  String homeBusySingleDoc(String title) {
    return '“$title” masih sedang diperbaiki.';
  }

  @override
  String homeBusyMultiDocs(int count) {
    return '$count dokumen masih sedang diperbaiki.';
  }

  @override
  String get homePreparingPdf => 'Menyediakan PDF…';

  @override
  String homePreparePdfFailed(String error) {
    return 'Tidak dapat menyediakan PDF ($error).';
  }

  @override
  String get homeNoPdfToShare => 'Dokumen dipilih tiada PDF untuk dikongsi.';

  @override
  String homeShareFailed(String error) {
    return 'Tidak dapat berkongsi ($error).';
  }

  @override
  String homeMergeDialogTitle(int count) {
    return 'Gabung $count dokumen?';
  }

  @override
  String get homeMergeDialogBody =>
      'Halamannya digabungkan mengikut urutan pilihan anda menjadi satu dokumen dan PDF baharu. \"Ganti yang asal\" memadam dokumen asal (anda boleh buat asal sejurus selepas itu).';

  @override
  String get homeMergeKeepOriginals => 'Simpan asal';

  @override
  String get homeMergeReplaceOriginals => 'Ganti asal';

  @override
  String get homeMergingOverlay => 'Menggabung dokumen…';

  @override
  String homeMergeFailed(String error) {
    return 'Gabungan gagal: $error';
  }

  @override
  String get toolSectionScan => 'Imbas';

  @override
  String get toolSectionImport => 'Import';

  @override
  String get toolSectionConvert => 'Tukar';

  @override
  String get toolSectionEdit => 'Sunting';

  @override
  String get toolSectionUtilities => 'Utiliti';

  @override
  String get toolScanDocument => 'Imbas dokumen';

  @override
  String get toolIdCard => 'Kad pengenalan';

  @override
  String get toolImportImages => 'Import imej';

  @override
  String get toolImportFile => 'Import fail';

  @override
  String get toolWordToPdf => 'Word ke PDF';

  @override
  String get toolPowerpointToPdf => 'PowerPoint ke PDF';

  @override
  String get toolExcelToPdf => 'Excel ke PDF';

  @override
  String get toolTextToPdf => 'Teks ke PDF';

  @override
  String get toolPdfToWord => 'PDF ke Word';

  @override
  String get toolPdfToExcel => 'PDF ke Excel';

  @override
  String get toolPdfToText => 'PDF ke teks';

  @override
  String get toolPdfToImages => 'PDF ke imej';

  @override
  String get toolSearchDocuments => 'Cari dokumen';

  @override
  String get toolMergeDocuments => 'Gabung dokumen';

  @override
  String get toolSign => 'Tandatangan';

  @override
  String get toolEraser => 'Pemadam';

  @override
  String get toolRemoveInk => 'Buang dakwat';

  @override
  String get toolRemoveFingers => 'Buang jari';

  @override
  String get toolCrop => 'Pangkas';

  @override
  String get toolFilter => 'Penapis';

  @override
  String get toolAdjust => 'Laras';

  @override
  String get toolEditText => 'Sunting teks';

  @override
  String get toolReorderPages => 'Susun halaman';

  @override
  String get toolManagePages => 'Urus halaman';

  @override
  String get toolRename => 'Namakan semula';

  @override
  String get toolsMoreTools => 'Lagi alat';

  @override
  String get toolsQuickTools => 'Alat pantas';

  @override
  String get toolsEditQuickTools => 'Sunting Alat pantas';

  @override
  String get toolsPreviewHeader => 'Pratonton';

  @override
  String toolsInQuickToolsHeader(int count, int max) {
    return 'Dalam Alat pantas ($count daripada $max)';
  }

  @override
  String get toolsOnlyMoreShown => 'Hanya Lagi alat dipaparkan.';

  @override
  String get toolsAddToQuickTools => 'Tambah ke Alat pantas';

  @override
  String get toolsQuickToolsFullNote =>
      'Alat pantas penuh. Buang satu untuk tambah yang lain.';

  @override
  String get toolsQuickToolsFullSnack =>
      'Alat pantas penuh. Buang satu dahulu.';

  @override
  String toolsAddedToQuick(String label) {
    return '$label ditambah ke Alat pantas';
  }

  @override
  String toolsRemovedFromQuick(String label) {
    return '$label dibuang daripada Alat pantas';
  }

  @override
  String toolsAddTooltip(String label) {
    return 'Tambah $label ke Alat pantas';
  }

  @override
  String toolsRemoveTooltip(String label) {
    return 'Buang $label daripada Alat pantas';
  }

  @override
  String get chooseDocEmpty => 'Tiada dokumen lagi';

  @override
  String chooseDocEmptyMinPages(int minPages) {
    return 'Tiada dokumen dengan $minPages halaman atau lebih';
  }

  @override
  String get chooseDocNoMatch => 'Tiada dokumen sepadan';

  @override
  String chooseDocMergePosition(int position) {
    return 'Turutan gabung $position';
  }

  @override
  String chooseDocMergeAction(int count) {
    return 'Gabung $count dokumen';
  }

  @override
  String get chooseDocPickTwoOrMore => 'Pilih dua atau lebih';

  @override
  String get chooseDocFromDevice => 'Pilih fail daripada peranti';

  @override
  String get widgetsScreenTitle => 'Widget skrin utama';

  @override
  String get widgetQuickScan => 'Imbas pantas';

  @override
  String get widgetLibrary => 'Pustaka';

  @override
  String get widgetRecentScans => 'Imbasan terkini';

  @override
  String widgetPinFailed(String appName) {
    return 'Tidak dapat membuka gesaan pelancar. Tekan lama skrin utama, pilih Widget, kemudian $appName.';
  }

  @override
  String get widgetOnHomeScreen => 'Pada skrin utama anda';

  @override
  String get widgetAdded => 'Ditambah';

  @override
  String get widgetConfirming => 'Mengesahkan';

  @override
  String get widgetAddToHome => 'Tambah ke skrin utama';

  @override
  String widgetIosNote(String appName) {
    return 'Untuk menambah widget, sentuh dan tahan skrin utama, ketik +, kemudian pilih $appName.';
  }

  @override
  String widgetAndroidNote(String appName) {
    return 'Untuk menambah widget, tekan lama skrin utama, pilih Widget, kemudian $appName.';
  }

  @override
  String get cameraAutoCapture => 'Tangkap automatik';

  @override
  String get cameraAutoOn => 'Tangkap automatik hidup';

  @override
  String get cameraAutoOff => 'Tangkap automatik mati';

  @override
  String get cameraFlashTooltip => 'Denyar';

  @override
  String get cameraOptionsTooltip => 'Pilihan kamera';

  @override
  String get cameraQualityMaxSubtitle => 'Paling tajam, garis lebih perlahan';

  @override
  String cameraReviewPagesSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Semak $count halaman yang diambil',
    );
    return '$_temp0';
  }

  @override
  String get cameraFinishingPages => 'Menyiapkan halaman anda…';

  @override
  String get cameraTakePhoto => 'Ambil foto';

  @override
  String get cameraNoCameraFound => 'Tiada kamera ditemui pada peranti ini.';

  @override
  String cameraProblemDenied(String appName) {
    return 'Akses kamera dimatikan untuk $appName. Benarkan dalam Tetapan, kemudian kembali untuk mengimbas.';
  }

  @override
  String get cameraProblemRestricted =>
      'Akses kamera dihadkan pada peranti ini, contohnya oleh Masa Skrin atau profil kerja. Minta pentadbir peranti membenarkannya.';

  @override
  String cameraProblemOpenFailed(String detail) {
    return 'Tidak dapat membuka kamera: $detail';
  }

  @override
  String get cameraOpenSettings => 'Buka Tetapan';

  @override
  String cameraOpenSettingsFailed(String appName) {
    return 'Tidak dapat membuka Tetapan. Buka sendiri dan benarkan kamera untuk $appName.';
  }

  @override
  String get cameraSteppedDown1080 =>
      'Ditukar ke 1080p supaya garis kekal lancar. Tukar dalam menu kamera.';

  @override
  String get cameraSteppedDown4k =>
      'Ditukar ke HD (4K) supaya garis kekal lancar. Tukar dalam menu kamera.';

  @override
  String cameraCaptureFailed(String error) {
    return 'Tidak dapat mengambil foto: $error';
  }

  @override
  String get cameraDiscardTitle => 'Buang halaman diambil?';

  @override
  String cameraDiscardMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count halaman yang anda ambil akan hilang.',
      one: 'Halaman yang anda ambil akan hilang.',
    );
    return '$_temp0';
  }

  @override
  String get cameraKeepScanning => 'Terus mengimbas';

  @override
  String cameraHintIdPlace(String side) {
    return '$side: letakkan kad di dalam bingkai';
  }

  @override
  String cameraHintIdUnclear(String side) {
    return '$side: tepi kurang jelas, ketik untuk tangkap';
  }

  @override
  String cameraHintIdHold(String side) {
    return '$side: kekal pegun…';
  }

  @override
  String cameraHintIdDetectedAuto(String side) {
    return '$side: kad dikesan, kekal pegun untuk tangkap automatik';
  }

  @override
  String cameraHintIdDetectedManual(String side) {
    return '$side: kad dikesan, ketik untuk tangkap';
  }

  @override
  String get cameraHintDetectorOff =>
      'Kesan automatik mati: rangka halaman dan tekan pengatup';

  @override
  String get cameraHintNoEdges =>
      'Tepi halaman tidak ditemui: cuba latar belakang rata dan kontra';

  @override
  String get cameraHintLooking => 'Mencari halaman…';

  @override
  String get cameraHintUnclear => 'Tepi kurang jelas: ketik untuk tangkap';

  @override
  String get cameraHintHoldSteady => 'Kekal pegun…';

  @override
  String get cameraHintFoundAuto =>
      'Halaman ditemui: kekal pegun untuk tangkap automatik';

  @override
  String get cameraHintFoundManual => 'Halaman ditemui: ketik untuk tangkap';

  @override
  String get shotReviewPageRemoved => 'Halaman dibuang';

  @override
  String get shotReviewEmpty => 'Tiada halaman lagi';

  @override
  String get shotReviewNotCropped => 'Belum dipangkas';

  @override
  String shotReviewDeletePage(int number) {
    return 'Padam halaman $number';
  }

  @override
  String get cropDiscardMessage =>
      'Pangkas yang dilaraskan tidak akan digunakan.';

  @override
  String get cropLoadError => 'Tidak dapat memuatkan imej ini untuk dipangkas.';

  @override
  String get cropAutoDetect => 'Kesan auto';

  @override
  String get cropFullImage => 'Imej penuh';

  @override
  String get cropOutlineCheck =>
      'Semak garis panduan. Seret bucu ke tepi halaman.';

  @override
  String get cropOutlineNotFound =>
      'Tiada halaman ditemui. Seret bucu ke tepi halaman.';

  @override
  String get filterOriginal => 'Asal';

  @override
  String get filterNoShadow => 'Tiada bayang';

  @override
  String get filterBwShort => 'Hitam putih';

  @override
  String get filterBw => 'Hitam & putih';

  @override
  String get filterGrayscale => 'Skala kelabu';

  @override
  String get filterCustom => 'Tersuai';

  @override
  String get adjustBrightness => 'Kecerahan';

  @override
  String get adjustBrightnessDesc =>
      'Lebih cerah atau gelap secara keseluruhan.';

  @override
  String get adjustContrast => 'Kontras';

  @override
  String get adjustContrastDesc => 'Memisahkan teks daripada kertas.';

  @override
  String get adjustSharpness => 'Ketajaman';

  @override
  String get adjustSharpnessDesc => 'Teks dan tepi garisan lebih tajam.';

  @override
  String get adjustShadows => 'Bayang';

  @override
  String get adjustShadowsDesc =>
      'Menyeragamkan bayang dan pencahayaan tidak sekata pada halaman.';

  @override
  String get adjustGlare => 'Silau';

  @override
  String get adjustGlareDesc =>
      'Memulihkan teks yang pudar akibat pantulan cahaya terang.';

  @override
  String get adjustShowThrough => 'Tembus cetak';

  @override
  String get adjustShowThroughDesc =>
      'Menyembunyikan teks yang tercetak di sebelah lain kertas nipis.';

  @override
  String adjustResetToolTooltip(String tool) {
    return 'Set semula $tool';
  }

  @override
  String filterSignedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count halaman dipilih bertandatangan. Menukar penapis akan membuang tandatangan.',
      one: 'Satu halaman dipilih bertandatangan. Menukar penapisnya akan membuang tandatangan.',
    );
    return '$_temp0';
  }

  @override
  String get pageSelectTitle => 'Pilih halaman';

  @override
  String get pageSelectApplyTitle => 'Guna pada halaman';

  @override
  String get enhanceNotInChosen => 'Tiada dalam halaman dipilih';

  @override
  String get enhancePagesToApply => 'Halaman digunakan';

  @override
  String enhanceOpenPageFailed(String error) {
    return 'Tidak dapat membuka halaman ini: $error';
  }

  @override
  String get eraserClearTitle => 'Kosongkan semua pemadaman?';

  @override
  String get eraserClearBody => 'Semua yang telah anda padam akan dibuat asal.';

  @override
  String get eraserClearAll => 'Kosongkan';

  @override
  String get eraserLookingFingers => 'Mencari jari…';

  @override
  String eraserRemovedFingers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jari dibuang',
    );
    return '$_temp0';
  }

  @override
  String get eraserNoFingersBorders => 'Tiada jari ditemui di tepi halaman';

  @override
  String get eraserNoFingersDetected => 'Tiada jari dikesan pada tepi halaman';

  @override
  String eraserRemoveFingersFailed(String error) {
    return 'Tidak dapat membuang jari: $error';
  }

  @override
  String get eraserRemovingPen => 'Membuang dakwat pen…';

  @override
  String get eraserNoPenUnderBrush =>
      'Tiada dakwat pen di bawah berus. Sapu betul-betul pada tulisan.';

  @override
  String eraserRemovePenFailed(String error) {
    return 'Tidak dapat membuang pen: $error';
  }

  @override
  String eraserSaveFailed(String error) {
    return 'Tidak dapat menyimpan: $error';
  }

  @override
  String get eraserPanOnTooltip =>
      'Alih dan zum aktif. Ketik untuk melukis semula';

  @override
  String get eraserPanOffTooltip => 'Alih dan zum halaman';

  @override
  String get eraserBrushSize => 'Saiz berus';

  @override
  String eraserBrushPx(int px) {
    return '$px px';
  }

  @override
  String eraserBrushSemantics(int px) {
    return 'Saiz berus $px piksel';
  }

  @override
  String get eraserPenHint =>
      'Sapu pada tulisan, kemudian ketik Buang pen. Garisan jadual dan cetakan luar berus dikekalkan.';

  @override
  String get eraserPenOnly => 'Pen sahaja';

  @override
  String get eraserRemovePen => 'Buang pen';

  @override
  String get eraserMatchPaper => 'Ikut kertas';

  @override
  String get eraserPureWhite => 'Putih tulen';

  @override
  String get eraserHintPan => 'Seret untuk alih · cubit untuk zum';

  @override
  String get eraserHintDraw => 'Lukis pada bahagian yang mahu dipadam';

  @override
  String docNeedsMinPages(int count) {
    return 'Dokumen ini memerlukan sekurang-kurangnya $count halaman.';
  }

  @override
  String get docNoPages => 'Dokumen ini tiada halaman.';

  @override
  String get docStillPreparing =>
      'Halaman masih disediakan. Cuba lagi sebentar.';

  @override
  String get docOpenPdf => 'Buka PDF';

  @override
  String docOpenPdfFailed(String message) {
    return 'Tidak dapat membuka PDF: $message';
  }

  @override
  String get docNoPdfAvailable => 'Tiada fail PDF tersedia untuk dokumen ini.';

  @override
  String get docBuildPdfFailed => 'Tidak dapat membina PDF';

  @override
  String get docReorderMinPages =>
      'Penyusunan memerlukan sekurang-kurangnya 2 halaman.';

  @override
  String get docManageMinPages =>
      'Pengurusan halaman memerlukan sekurang-kurangnya 2 halaman.';

  @override
  String get docAddPages => 'Tambah halaman';

  @override
  String get docScanMorePages => 'Imbas lagi halaman';

  @override
  String docAddPagesFailed(String error) {
    return 'Tidak dapat menambah halaman: $error';
  }

  @override
  String get docAddPagesFailedPrefix => 'Tidak dapat menambah halaman';

  @override
  String docFilteringPage(int current, int total) {
    return 'Menapis halaman $current daripada $total…';
  }

  @override
  String get docAddingPages => 'Menambah halaman…';

  @override
  String docAddedPagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count halaman ditambah',
    );
    return '$_temp0';
  }

  @override
  String get docDeletingPage => 'Memadam halaman…';

  @override
  String docDeletePageFailed(String error) {
    return 'Tidak dapat memadam halaman: $error';
  }

  @override
  String docPageDeletedSingle(int number) {
    return 'Halaman $number dipadam';
  }

  @override
  String docPagesDeletedMulti(int count) {
    return '$count halaman dipadam';
  }

  @override
  String get docUndoDeleteChanged =>
      'Dokumen berubah; tidak dapat buat asal pemadaman halaman.';

  @override
  String docRestorePageFailed(String error) {
    return 'Tidak dapat memulihkan halaman: $error';
  }

  @override
  String docRenameFailed(String error) {
    return 'Tidak dapat menamakan semula: $error';
  }

  @override
  String get docDeleteOnlyPageTitle => 'Padam satu-satunya halaman?';

  @override
  String get docDeleteOnlyPageMsg =>
      'Ini satu-satunya halaman, jadi keseluruhan dokumen akan dipadam. Anda masih boleh buat asal selepas ini.';

  @override
  String get docDeleteDocumentTitle => 'Padam dokumen?';

  @override
  String get docDeleteDocumentMsg =>
      'Dokumen dan PDF-nya akan dipadam daripada peranti ini. Anda masih boleh buat asal selepas ini.';

  @override
  String docEnhancingSubtitle(int ready, int total) {
    return 'Memperbaiki $ready daripada $total halaman';
  }

  @override
  String get docEnhancingSemantics => 'Memperbaiki halaman';

  @override
  String get docEnhancingPill => 'Memperbaiki…';

  @override
  String get docRemoveSignature => 'Buang tandatangan';

  @override
  String get docDeleteThisPage => 'Padam halaman ini';

  @override
  String get docDeleteDocument => 'Padam dokumen';

  @override
  String get docToolbarAdd => 'Tambah';

  @override
  String get docToolbarToWord => 'Ke Word';

  @override
  String get docEditTabImages => 'Imej';

  @override
  String get docEditTabMarkup => 'Tanda';

  @override
  String get docEditTabPage => 'Halaman';

  @override
  String get docEditRemoveSign => 'Buang tandatangan';

  @override
  String get docEditReorder => 'Susun';

  @override
  String get docEditManage => 'Urus';

  @override
  String get docEditDeletePage => 'Padam';

  @override
  String get docReorderHintSnack =>
      'Tambah halaman kedua untuk menyusun halaman.';

  @override
  String get docManageHintSnack =>
      'Tambah halaman kedua untuk mengurus halaman.';

  @override
  String get docNoImagesFound => 'Tiada imej ditemui';

  @override
  String get docLoadingPage => 'Memuatkan halaman';

  @override
  String get docRenameTitle => 'Namakan semula dokumen';

  @override
  String get docRenameFieldLabel => 'Nama dokumen';

  @override
  String get docCropConfirmTitle => 'Pangkas halaman ini?';

  @override
  String get docCropConfirmSignature =>
      'Pemangkasan membina semula halaman daripada foto asal, jadi tandatangannya akan dibuang.';

  @override
  String get docCropConfirmRetouched =>
      'Pemangkasan membina semula halaman daripada foto asal, jadi bahagian dipadam atau dibersihkan akan dibuang.';

  @override
  String get docCropConfirmFilter =>
      'Pemangkasan membina semula halaman daripada foto asal, jadi pelarasan penapisnya akan dibuang.';

  @override
  String get docCropAnyway => 'Tetap pangkas';

  @override
  String get docCroppingBusy => 'Memangkas…';

  @override
  String get docCropFailedPrefix => 'Tidak dapat memangkas';

  @override
  String get docFilterNeedsOriginal =>
      'Penapis memerlukan foto asal yang tiada pada dokumen ini. Gunakan Laras.';

  @override
  String get docDiscardEditsTitle => 'Buang suntingan halaman?';

  @override
  String docDiscardEditsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ini membina semula halaman daripada asalnya, membuang tandatangan atau bahagian dipadam pada $count halaman.',
      one: 'Ini membina semula halaman daripada asalnya, membuang tandatangan atau bahagian dipadam.',
    );
    return '$_temp0';
  }

  @override
  String get docApplyAnyway => 'Tetap guna';

  @override
  String docApplyingPage(int current, int total) {
    return 'Menggunakan pada halaman $current daripada $total…';
  }

  @override
  String get docFilterFailedPrefix => 'Tidak dapat menggunakan penapis';

  @override
  String get docAdjustFailedPrefix => 'Tidak dapat menggunakan perubahan';

  @override
  String get docAddingSigBusy => 'Menambah tandatangan…';

  @override
  String get docAddSigFailedPrefix => 'Tidak dapat menambah tandatangan';

  @override
  String docSigAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tandatangan ditambah',
      one: 'Tandatangan ditambah',
    );
    return '$_temp0';
  }

  @override
  String get docRemoveSigTitle => 'Buang tandatangan?';

  @override
  String docRemoveSigRetouched(int number) {
    return 'Semua tandatangan pada halaman $number akan dibuang. Bahagian yang dipadam atau dibersihkan juga akan kembali.';
  }

  @override
  String docRemoveSigPlain(int number) {
    return 'Semua tandatangan pada halaman $number akan dibuang. Bahagian lain kekal seperti biasa.';
  }

  @override
  String get docRemovingSigBusy => 'Membuang tandatangan…';

  @override
  String get docRemoveSigFailedPrefix => 'Tidak dapat membuang tandatangan';

  @override
  String get docUndoPageChanged =>
      'Halaman telah berubah, jadi ini tidak dapat dibuat asal.';

  @override
  String get docEditUndone => 'Suntingan dibuat asal';

  @override
  String docUndoFailed(String error) {
    return 'Tidak dapat buat asal: $error';
  }

  @override
  String get docApplyingEraserBusy => 'Menggunakan pemadam…';

  @override
  String get docApplyEraserFailedPrefix => 'Tidak dapat menggunakan pemadam';

  @override
  String get docPageErased => 'Kesan pemadam digunakan';

  @override
  String get docScanningFingersBusy => 'Mengimbas jari di tepi halaman…';

  @override
  String docFingerRemovedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jari dibuang',
    );
    return '$_temp0';
  }

  @override
  String get docKeptPageAsWas => 'Halaman dikekalkan seperti asal';

  @override
  String get docRemovingFingersBusy => 'Membuang jari…';

  @override
  String get docRemoveFingersFailedPrefix => 'Tidak dapat membuang jari';

  @override
  String get docRemovingInkBusy => 'Membuang dakwat…';

  @override
  String get docNoColoredInk =>
      'Tiada dakwat berwarna ditemui pada halaman ini';

  @override
  String get docNoDarkInk => 'Tiada dakwat gelap ditemui pada halaman ini';

  @override
  String get docInkRemoved => 'Dakwat dibuang';

  @override
  String get docRemoveInkFailedPrefix => 'Tidak dapat membuang dakwat';

  @override
  String docRemoveInkFailed(String error) {
    return 'Tidak dapat membuang dakwat: $error';
  }

  @override
  String get inkSheetBrushTitle => 'Sapu pada tulisan';

  @override
  String get inkSheetBrushDesc =>
      'Hanya pen atau pensel di bawah berus; cetakan dikekalkan.';

  @override
  String get inkSheetColorTitle => 'Pen berwarna, automatik';

  @override
  String get inkSheetColorDesc =>
      'Dakwat biru, merah, hijau atau ungu pada seluruh halaman.';

  @override
  String get inkSheetDarkTitle => 'Semua dakwat gelap, automatik';

  @override
  String get inkSheetDarkDesc =>
      'Semua tanda gelap termasuk cetakan. Untuk halaman buku nota sahaja.';

  @override
  String get shareSaveToGallery => 'Simpan ke galeri';

  @override
  String shareSavedFile(String name) {
    return '$name disimpan';
  }

  @override
  String shareSaveFailed(String error) {
    return 'Tidak dapat menyimpan fail ($error). Cuba Kongsi.';
  }

  @override
  String shareFileFailed(String error) {
    return 'Tidak dapat berkongsi fail ($error).';
  }

  @override
  String get sharePdfLabel => 'PDF';

  @override
  String get sharePdfPrepareRetry =>
      'Tidak dapat menyediakan PDF. Sila cuba lagi.';

  @override
  String get shareImagesLabel => 'Imej';

  @override
  String get sharePhotoPermission =>
      'Benarkan akses foto untuk menyimpan halaman ke galeri.';

  @override
  String shareSavedToGallery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count halaman disimpan ke galeri',
      one: 'Disimpan ke galeri',
    );
    return '$_temp0';
  }

  @override
  String shareGalleryFailed(String error) {
    return 'Tidak dapat menyimpan ke galeri: $error';
  }

  @override
  String sharePicturesFailed(String error) {
    return 'Tidak dapat berkongsi gambar ($error).';
  }

  @override
  String sharePrepareImagesFailed(String error) {
    return 'Tidak dapat menyediakan imej: $error';
  }

  @override
  String get shareWordDoc => 'Dokumen Word';

  @override
  String get shareWordPictures => 'Dokumen Word (gambar)';

  @override
  String get shareExcelTable => 'Jadual Excel';

  @override
  String get shareTextFile => 'Fail teks';

  @override
  String shareReadingPage(int page, int total) {
    return 'Membaca halaman $page daripada $total…';
  }

  @override
  String shareExportFailed(String error) {
    return 'Eksport gagal: $error';
  }

  @override
  String get shareConvertToHeader => 'Tukar ke';

  @override
  String get shareWordEditableRow => 'Word, teks boleh disunting (.docx)';

  @override
  String get shareWordPicturesRow => 'Word, gambar halaman (.docx)';

  @override
  String get shareExcelRow => 'Jadual Excel (.xlsx), beta';

  @override
  String get shareTextRow => 'Fail teks (.txt)';

  @override
  String get ocrLangLatin => 'Inggeris / Latin';

  @override
  String ocrJoinPageHeader(int number) {
    return '— Halaman $number —';
  }

  @override
  String get ocrTitle => 'Teks diekstrak';

  @override
  String get ocrRescanTooltip => 'Imbas teks semula';

  @override
  String get ocrDiscardTitle => 'Buang suntingan anda?';

  @override
  String get ocrDiscardBody =>
      'Mengimbas semula akan menggantikan teks yang anda sunting di sini.';

  @override
  String get ocrScanAgain => 'Imbas semula';

  @override
  String ocrFailed(String error) {
    return 'Pengecaman teks gagal. $error';
  }

  @override
  String get ocrSaveFailed => 'Tidak dapat menyimpan teks. Sila cuba lagi.';

  @override
  String get ocrTextCopied => 'Teks disalin';

  @override
  String get ocrNoTextToShare => 'Tiada teks untuk dikongsi';

  @override
  String get ocrShareFailed => 'Tidak dapat berkongsi teks';

  @override
  String get ocrShareTextButton => 'Kongsi teks';

  @override
  String get ocrReadingText => 'Membaca teks…';

  @override
  String get ocrReadingDeviceNote =>
      'Diproses pada peranti anda, tiada muat naik.';

  @override
  String get ocrReadingSemantics => 'Membaca teks';

  @override
  String get ocrCouldNotRead => 'Tidak dapat membaca teks';

  @override
  String get ocrNoTextFound => 'Tiada teks ditemui';

  @override
  String get ocrNoTextHint =>
      'Cuba penapis Hitam & putih atau imbasan lebih tajam dan cerah. Jika halaman berbahasa Cina, tukar bahasa di atas. Tulisan tangan tidak disokong.';

  @override
  String ocrStats(int words, int chars) {
    return '$words patah perkataan · $chars aksara · ketik untuk sunting';
  }

  @override
  String get pageManagerTitle => 'Urus halaman';

  @override
  String get pageManagerHint =>
      'Ketik halaman untuk memilih, kemudian pisah atau padam.';

  @override
  String get pageManagerSplitToNew => 'Pisah dokumen';

  @override
  String get pageManagerSplitFailed => 'Pisahan gagal';

  @override
  String get pageManagerDeleteFailed => 'Padaman gagal';

  @override
  String pageManagerDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Padam $count halaman?',
    );
    return '$_temp0';
  }

  @override
  String get pageManagerCannotUndo => 'Ini tidak boleh dibuat asal.';

  @override
  String get pageReorderTitle => 'Susun halaman';

  @override
  String get pageReorderHint => 'Tekan dan seret halaman untuk mengalihkannya.';

  @override
  String pageReorderSaveFailed(String error) {
    return 'Tidak dapat menyimpan urutan: $error';
  }

  @override
  String get pageReorderDiscardMsg =>
      'Urutan halaman baharu tidak akan disimpan.';

  @override
  String get idCardScreenTitle => 'Kad pengenalan & pasport';

  @override
  String get idCardScreenIntro =>
      'Imbas setiap bahagian untuk diletakkan pada satu halaman A4 bersaiz sebenar, sedia dicetak atau dihantar sebagai PDF.';

  @override
  String get idTemplateIdCard => 'Kad pengenalan';

  @override
  String get idTemplateDrivers => 'Lesen memandu';

  @override
  String get idTemplatePassport => 'Pasport';

  @override
  String get idTemplateBankCard => 'Kad bank';

  @override
  String get idTemplateBusinessCard => 'Kad perniagaan';

  @override
  String get idSideFront => 'Depan';

  @override
  String get idSideBack => 'Belakang';

  @override
  String get idSidePhotoPage => 'Halaman foto';

  @override
  String idHintOneSide(int width, int height) {
    return '$width × $height mm · satu sisi';
  }

  @override
  String idHintTwoSides(int width, int height) {
    return '$width × $height mm · depan & belakang';
  }

  @override
  String get idCropAutoFailed =>
      'Tidak dapat memangkas sisi secara automatik. Ketik gambar untuk laras bucu.';

  @override
  String idOnlyOneSideCaptured(int count) {
    return 'Hanya $count sisi diambil. Imbas sisi lagi di bawah.';
  }

  @override
  String idOpenGalleryFailed(String error) {
    return 'Tidak dapat membuka galeri: $error';
  }

  @override
  String get idEdgesNotFound =>
      'Tidak dapat mengesan tepi kad. Ketik gambar untuk laras pangkas.';

  @override
  String idCropSideFailed(String error) {
    return 'Tidak dapat memangkas sisi: $error';
  }

  @override
  String idRotateFailed(String error) {
    return 'Tidak dapat memutar: $error';
  }

  @override
  String idCreatePageFailed(String error) {
    return 'Tidak dapat mencipta halaman: $error';
  }

  @override
  String idCroppingSide(String side) {
    return 'Memangkas $side…';
  }

  @override
  String get idBuildingPage => 'Membina halaman anda…';

  @override
  String get idDiscardMessage => 'Sisi yang anda ambil akan dibuang.';

  @override
  String get idScanBothSides => 'Imbas kedua-dua sisi sekali';

  @override
  String get idEnhanceColors => 'Perbaiki warna';

  @override
  String get idEnhanceColorsDesc => 'Membuang bayang dan silau';

  @override
  String get idPreviewLabel => 'Pratonton halaman PDF';

  @override
  String get idCreatePdf => 'Cipta PDF';

  @override
  String idCaptureMoreSides(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ambil $count sisi lagi',
    );
    return '$_temp0';
  }

  @override
  String get idPlaceCardPlaceholder =>
      'Letakkan kad pada permukaan rata dan gelap';

  @override
  String get idTapToCrop => 'Ketik untuk pangkas';

  @override
  String get idTurnUpsideDown => 'Terbalikkan';

  @override
  String get watermarkTitle => 'Tera air anti-curi';

  @override
  String get watermarkSubtitleOn => 'Dicop pada setiap kad';

  @override
  String get watermarkSubtitleOff => 'Menghalang salinan ID disalah guna';

  @override
  String watermarkEditSemantics(String text) {
    return 'Sunting teks tera air: $text';
  }

  @override
  String get watermarkSheetTitle => 'Teks tera air';

  @override
  String get watermarkSheetDesc =>
      'Nyatakan kegunaan salinan ini. Salinan bertanda lebih sukar disalah guna.';

  @override
  String get watermarkFieldLabel => 'Teks cop';

  @override
  String get watermarkAddDate => 'Tambah tarikh hari ini';

  @override
  String get watermarkApply => 'Guna tera air';

  @override
  String get sigDrawTitle => 'Lukis tandatangan';

  @override
  String get sigDrawHint =>
      'Tandatangan dalam kotak dengan jari atau stilus. Sekali sahaja: disimpan pada telefon ini untuk semua halaman.';

  @override
  String get sigDrawingAreaSemantics => 'Ruang melukis tandatangan';

  @override
  String get sigSignHere => '×  Tandatangan di sini';

  @override
  String get sigInkLabel => 'Dakwat';

  @override
  String sigInkColorSemantics(String color) {
    return 'Dakwat $color';
  }

  @override
  String get sigInkBlack => 'Hitam';

  @override
  String get sigInkBlue => 'Biru';

  @override
  String get sigInkRed => 'Merah';

  @override
  String get sigUndoStrokeTooltip => 'Buat asal garisan terakhir';

  @override
  String get sigSaveButton => 'Simpan tandatangan';

  @override
  String get sigDrawFirstSnack => 'Lukis tandatangan anda sepenuhnya dahulu.';

  @override
  String sigSaveFailed(String error) {
    return 'Tidak dapat menyimpan tandatangan: $error';
  }

  @override
  String get sigDiscardDrawMsg =>
      'Tandatangan yang anda lukis tidak akan disimpan.';

  @override
  String get sigMaxLimitSnack =>
      'Anda boleh menyimpan sehingga 6 tandatangan. Padam satu dahulu.';

  @override
  String get sigDeleteTitle => 'Padam tandatangan ini?';

  @override
  String get sigDeleteBody =>
      'Ia dipadam daripada telefon ini dan halaman ini jika diletakkan. Halaman yang sudah ditandatangani kekal.';

  @override
  String get sigPageTitle => 'Tandatangan';

  @override
  String sigPageTitleCount(int count) {
    return 'Tandatangan ($count)';
  }

  @override
  String get sigDiscardPlacedMsg =>
      'Tandatangan yang diletakkan tidak akan ditambah.';

  @override
  String get sigStraighten => 'Luruskan';

  @override
  String get sigHintTapToEdit => 'Ketik tandatangan untuk menyunting';

  @override
  String get sigHintDragResize =>
      'Seret untuk alih · cubit atau guna titik bucu untuk saiz';

  @override
  String get sigSizeLabel => 'Saiz';

  @override
  String sigSizeSemantics(int percent) {
    return 'Saiz tandatangan $percent peratus lebar halaman';
  }

  @override
  String get sigDeleteFromPageSemantics => 'Padam tandatangan daripada halaman';

  @override
  String get sigResizeRotateSemantics => 'Ubah saiz dan putar tandatangan';

  @override
  String get sigDrawNewSemantics => 'Lukis tandatangan baharu';

  @override
  String get sigSavedSemantics => 'Tandatangan tersimpan';

  @override
  String get sigDeleteTooltip => 'Padam tandatangan';

  @override
  String serviceDefaultScanTitle(String timestamp) {
    return 'Imbasan $timestamp';
  }

  @override
  String serviceDefaultMergedTitle(String timestamp) {
    return 'Gabungan $timestamp';
  }

  @override
  String serviceDefaultSplitTitle(String title) {
    return '$title (pisah)';
  }

  @override
  String get serviceStillProcessing =>
      'Halaman masih sedang diperbaiki. Cuba lagi sebentar.';

  @override
  String get serviceDocNotFound => 'Dokumen ini tidak lagi wujud.';

  @override
  String get servicePhotosUnreadable => 'Foto tidak dapat dibaca.';

  @override
  String get serviceNothingToAdd => 'Tiada apa untuk ditambah ke dokumen.';

  @override
  String get serviceNoOriginalsToFilter =>
      'Dokumen ini tiada halaman asal untuk ditapis semula.';

  @override
  String get serviceNoOriginalToRestore =>
      'Halaman ini tiada asal untuk dipulihkan.';

  @override
  String get serviceNoPagesCaptured => 'Tiada halaman diambil.';

  @override
  String get serviceNeedAtLeastOnePage =>
      'Dokumen memerlukan sekurang-kurangnya satu halaman.';

  @override
  String get serviceNothingToMerge => 'Tiada apa untuk digabung.';

  @override
  String get serviceSplitSelectionInvalid =>
      'Pilih sebahagian halaman, bukan semua, untuk dipisah.';

  @override
  String get serviceDeleteWholeDocInstead => 'Padam keseluruhan dokumen.';

  @override
  String get serviceBackupUnavailable => 'Sandaran tidak lagi tersedia.';

  @override
  String get exportNoTextWord =>
      'Tiada teks ditemui. Cuba penapis Hitam & putih, atau guna “Word (gambar halaman)”.';

  @override
  String get exportNoTextExcel =>
      'Tiada jadual atau teks ditemui pada halaman ini.';

  @override
  String get exportNoTextPlain => 'Tiada teks ditemui.';

  @override
  String exportExcelSheetName(int number) {
    return 'Halaman $number';
  }

  @override
  String get importFileNoData => 'Fail ini tiada data.';

  @override
  String get importEnhancingImage => 'Memperbaiki imej…';

  @override
  String importOldOfficeUnsupported(String ext, String newExt) {
    return 'Fail .$ext lama tidak boleh dibuka. Buka dalam aplikasinya dan simpan sebagai .$newExt dahulu.';
  }

  @override
  String importUnsupportedExt(String ext) {
    return 'Fail .$ext belum disokong.';
  }

  @override
  String get importFileEmpty => 'Fail ini kosong.';

  @override
  String get importConvertingPdf => 'Menukar ke PDF…';

  @override
  String get importPdfNoPages => 'PDF ini tiada halaman.';

  @override
  String importPdfTooManyPages(int count, int max) {
    return 'PDF ini mempunyai $count halaman; had ialah $max. Pisahkan kepada fail lebih kecil dahulu.';
  }

  @override
  String importReadingPdfPage(int current, int total) {
    return 'Membaca halaman $current daripada $total…';
  }

  @override
  String importPdfPageFailed(int number) {
    return 'Tidak dapat membaca halaman $number PDF.';
  }

  @override
  String incomingOldOffice(String name, String ext, String newExt) {
    return '“$name” ialah fail .$ext lama. Simpan sebagai .$newExt dahulu, kemudian buka semula.';
  }

  @override
  String incomingUnsupportedType(String name, String appName) {
    return '“$name” bukan jenis fail yang boleh dibuka oleh $appName.';
  }

  @override
  String get officeEmptySlide => '(tiada teks pada slaid ini)';

  @override
  String officePartOfTotal(String name, int part, int total) {
    return '$name (bahagian $part daripada $total)';
  }

  @override
  String officeRowsTruncated(int max) {
    return '… baris selepas $max tidak dipaparkan';
  }

  @override
  String officeDefaultSheetName(int number) {
    return 'Lembaran $number';
  }

  @override
  String get officeFileTooLarge =>
      'Fail ini terlalu besar untuk ditukar pada peranti.';

  @override
  String get officePartDamaged =>
      'Sebahagian fail ini rosak atau terlalu besar untuk dibaca.';

  @override
  String officePackageEmpty(String kind) {
    return 'Fail $kind ini kosong atau rosak.';
  }

  @override
  String officePasswordProtected(String kind) {
    return 'Fail $kind ini dilindungi kata laluan atau format lama. Buang kata laluan atau simpan dalam format baharu, kemudian cuba lagi.';
  }

  @override
  String officeInvalidFile(String kind) {
    return 'Ini bukan fail $kind yang sah.';
  }

  @override
  String officeDamagedFile(String kind) {
    return 'Fail $kind ini rosak dan tidak dapat dibaca.';
  }

  @override
  String get officeNoSlides => 'Tiada slaid ditemui dalam persembahan ini.';

  @override
  String officeTooManySlides(int count, int max) {
    return 'Persembahan ini ada $count slaid; had ialah $max.';
  }

  @override
  String get officeNoSlideText =>
      'Tiada teks ditemui pada slaid ini. Ia mungkin hanya mengandungi gambar.';

  @override
  String get officeInvalidExcel => 'Ini bukan fail Excel yang sah.';

  @override
  String get officeNoWorkbookData => 'Tiada data ditemui dalam buku kerja ini.';

  @override
  String privacyTitle(String appName) {
    return 'Dasar Privasi untuk $appName';
  }

  @override
  String privacyIntro(String appName) {
    return '$appName (\"aplikasi\") ialah pengimbas dokumen yang berfungsi pada peranti anda. Ia diterbitkan oleh Neoh Kai Zhi, pembangun individu di Malaysia (\"kami\"). Dasar Privasi ini menerangkan cara aplikasi mengendalikan maklumat anda. Ringkasnya: tiada akaun, tiada iklan, tiada analitik, tiada penjejakan dan tiada pelayan yang menerima dokumen anda.';
  }

  @override
  String get privacyS1Title => 'Apa yang Kekal pada Peranti Anda';

  @override
  String privacyS1L1(String appName) {
    return '$appName menyimpan perkara berikut dalam storan peribadi aplikasi pada telefon anda:';
  }

  @override
  String get privacyS1L2 =>
      '• Foto dan halaman yang anda imbas atau import, termasuk kad pengenalan, kontrak dan apa-apa sahaja yang anda imbas.';

  @override
  String get privacyS1L3 =>
      '• Teks yang dikenali daripada halaman anda (OCR) dan indeks carian yang dibina daripadanya.';

  @override
  String get privacyS1L4 => '• Tandatangan yang anda lukis.';

  @override
  String get privacyS1L5 =>
      '• Tajuk dokumen, kegemaran dan tetapan anda seperti tema, pilihan kamera dan urutan isih.';

  @override
  String get privacyS1L6 =>
      '• Rekod versi dokumen yang anda terima dan masanya; pengesahan anda berumur 13 tahun ke atas (hanya ya, bukan umur atau tarikh lahir); serta status pengenalan.';

  @override
  String get privacyS1L7 =>
      'Kami tidak dapat melihat, menerima atau memulihkan mana-mana maklumat ini.';

  @override
  String get privacyS2Title => 'Kebenaran';

  @override
  String get privacyS2L1 =>
      '• **Kamera:** digunakan hanya untuk mengimbas dokumen. Tiada audio dirakam.';

  @override
  String get privacyS2L2 =>
      '• **Foto dan fail:** digunakan hanya apabila anda mengimport foto/fail atau menyimpan imbasan ke galeri. Pada Android 9 dan ke bawah, kebenaran tulis storan hanya diminta untuk tindakan tersebut.';

  @override
  String get privacyS2L3 =>
      'Aplikasi ini tidak menggunakan lokasi, kenalan atau mikrofon anda.';

  @override
  String get privacyS3Title => 'Tiada Akaun, Iklan, Analitik atau Penjejakan';

  @override
  String privacyS3L1(String appName) {
    return '$appName tiada akaun atau log masuk, tidak memaparkan iklan dan tidak mengandungi komponen pengiklanan, analitik, pelaporan ranap atau atribusi. Ia tidak membina profil tentang anda dan tidak menjejak anda merentas aplikasi atau laman web.';
  }

  @override
  String get privacyS4Title => 'Komponen Pihak Ketiga';

  @override
  String privacyS4L1(String appName) {
    return '• **Pengecaman teks Google ML Kit** membaca teks pada peranti anda menggunakan model dalam aplikasi. $appName tidak menghantar imej atau teks anda kepada Google atau pihak lain.';
  }

  @override
  String get privacyS4L2 =>
      '• **Diagnostik:** Google mendokumentasikan bahawa SDK ML Kit boleh menghantar maklumat diagnostik kepada Google melalui HTTPS: maklumat peranti seperti pengeluar, model dan versi sistem pengendalian, maklumat aplikasi seperti nama pakej dan versi, metrik prestasi, serta pengecam bagi setiap pemasangan yang tidak bertujuan untuk mengenal pasti anda atau peranti anda. Ini bukan kandungan dokumen anda.';

  @override
  String privacyS4L3(String appName) {
    return '• **Android:** binaan keluaran $appName tidak meminta kebenaran rangkaian, jadi trafik diagnostik ini tidak boleh dihantar.';
  }

  @override
  String get privacyS4L4 =>
      '• **iPhone dan iPad:** sistem operasi tidak membenarkan aplikasi mematikan rangkaian, jadi ML Kit mungkin menghantar diagnostik di atas. Maklumat lanjut di developers.google.com/ml-kit/ios-data-disclosure dan developers.google.com/ml-kit/android-data-disclosure.';

  @override
  String get privacyS4L5 => 'Kami tidak menerima mana-mana maklumat ini.';

  @override
  String get privacyS5Title => 'Widget Skrin Utama';

  @override
  String get privacyS5L1 =>
      'Widget menunjukkan bilangan dokumen anda, kegemaran anda dan tarikh imbasan terakhir. Widget \"Imbasan terkini\" turut memaparkan tajuk dan bilangan halaman dokumen terbaharu anda pada skrin utama, di mana orang lain mungkin melihatnya. Jika sesuatu tajuk sensitif, tukar nama dokumen itu atau jangan tambah widget tersebut.';

  @override
  String privacyS5L2(String appName) {
    return 'Data widget kekal pada peranti anda dan hanya dikongsi antara $appName dan widgetnya sendiri.';
  }

  @override
  String get privacyS6Title => 'Perkongsian dan Eksport';

  @override
  String privacyS6L1(String appName) {
    return 'Tiada apa yang keluar daripada peranti melainkan anda mengeksport atau berkongsinya. Fail yang dikongsi tertakluk pada dasar privasi aplikasi penerima. $appName tidak melihat ke mana ia dihantar.';
  }

  @override
  String get privacyS6L2 =>
      'Mengetik butang e-mel membuka aplikasi e-mel anda dengan draf baharu ke alamat di bahagian Hubungi. Tiada apa dihantar sehingga anda menghantarnya sendiri.';

  @override
  String get privacyS7Title => 'Sandaran, Penyimpanan dan Pemadaman';

  @override
  String get privacyS7L1 =>
      '• Dokumen disimpan sehingga anda memadamnya atau menyahpasang aplikasi. Memadam dokumen akan membuang failnya daripada aplikasi. Salinan yang boleh dipulihkan mungkin kekal dalam storan sementara selama beberapa jam supaya fungsi Buat asal berfungsi, kemudian dibersihkan secara automatik.';

  @override
  String get privacyS7L2 =>
      '• Menyahpasang aplikasi memadam semua data yang disimpannya.';

  @override
  String get privacyS7L3 =>
      '• Data aplikasi dikecualikan daripada sandaran awan dan peranti pada Android serta iOS. Jika telefon hilang, ditetapkan semula atau aplikasi dinyahpasang, imbasan tidak dapat dipulihkan. Eksport salinan penting.';

  @override
  String get privacyS7L4 =>
      '• Tetapan > \"Padam semua data saya\" memadam semua dokumen, tandatangan, tetapan dan rekod persetujuan serta-merta. Ia tidak boleh dibuat asal.';

  @override
  String get privacyS7L5 =>
      '• Oleh sebab kami tidak menyimpan data tentang anda pada mana-mana pelayan, tiada apa-apa untuk kami akses, betulkan atau padam bagi pihak anda. Anda boleh melakukan semuanya sendiri dalam aplikasi.';

  @override
  String get privacyS8Title => 'Keselamatan';

  @override
  String privacyS8L1(String appName) {
    return 'Dokumen anda berada dalam storan peribadi aplikasi, dilindungi oleh sistem pengendalian telefon anda dan, jika anda telah menetapkannya, kunci skrin serta penyulitan peranti. $appName tidak menambah penyulitannya sendiri.';
  }

  @override
  String get privacyS8L2 =>
      'Dokumen seperti kad pengenalan adalah sensitif: gunakan kunci skrin dan berhati-hati semasa berkongsi. Tiada kaedah storan yang dijamin selamat sepenuhnya.';

  @override
  String get privacyS9Title => 'Kanak-kanak';

  @override
  String privacyS9L1(String appName) {
    return '$appName tidak ditujukan kepada kanak-kanak di bawah 13 tahun, dan kami tidak mengumpul maklumat peribadi daripada sesiapa dengan sengaja. Aplikasi meminta anda mengesahkan bahawa anda berumur 13 tahun atau lebih. Jawapan itu ialah akuan sendiri: aplikasi tidak dapat menyemaknya dan hanya menyimpan jawapan ya anda, bukan umur atau tarikh lahir anda.';
  }

  @override
  String get privacyS10Title => 'Perubahan pada Dasar Ini';

  @override
  String get privacyS10L1 =>
      'Jika tingkah laku aplikasi berubah sehingga menjejaskan dasar ini, contohnya dengan menambah ciri yang menghantar data keluar daripada peranti anda, kami akan mengemas kini dasar ini sebelum versi tersebut dikeluarkan dan mengubah tarikh \"Kemas Kini Terakhir\". Jika perubahan itu penting, aplikasi akan meminta anda menerima versi baharu sebelum meneruskan.';

  @override
  String get privacyS11Title => 'Maklumat Hubungan';

  @override
  String get privacyS11L1 =>
      'Jika anda mempunyai soalan mengenai Dasar Privasi ini, hubungi kami di:';

  @override
  String get privacyS11L2 =>
      '• **Penerbit:** Neoh Kai Zhi (pembangun individu)';

  @override
  String privacyS11L3(String email) {
    return '• **E-mel:** $email';
  }

  @override
  String get privacyS11L4 =>
      'Sila jangan e-mel dokumen imbasan atau maklumat peribadi lain.';

  @override
  String termsTitle(String appName) {
    return 'Terma Perkhidmatan untuk $appName';
  }

  @override
  String termsIntro(String appName) {
    return 'Selamat datang ke $appName. $appName diterbitkan oleh Neoh Kai Zhi, pembangun individu yang berpangkalan di Malaysia (\"kami\"). Sila baca Terma Perkhidmatan (\"Terma\") ini dengan teliti sebelum menggunakan aplikasi. Dengan memuat turun, mengakses atau menggunakan $appName, anda mengakui bahawa anda telah membaca dan memahami Terma ini. Jika anda tidak bersetuju dengan Terma ini, sila jangan gunakan aplikasi.';
  }

  @override
  String get termsS1Title => 'Perihal Aplikasi';

  @override
  String termsS1L1(String appName) {
    return '$appName ialah pengimbas dokumen. Ia mencari tepi halaman, meluruskan dan memperbaiki foto, mengecam teks, menambah tandatangan serta mengeksport PDF dan fail lain, semuanya pada peranti anda. Ia tiada akaun dan tiada perkhidmatan awan. Ia diterbitkan oleh Neoh Kai Zhi, pembangun individu.';
  }

  @override
  String get termsS2Title => 'Kelayakan';

  @override
  String termsS2L1(String appName) {
    return 'Anda mestilah berumur sekurang-kurangnya 13 tahun untuk menggunakan $appName. Aplikasi meminta anda mengesahkannya apabila anda mula-mula menerima Terma ini. Jawapan itu ialah akuan sendiri dan tidak disahkan, dan aplikasi hanya menyimpan jawapan ya anda, bukan umur atau tarikh lahir anda.';
  }

  @override
  String get termsS3Title => 'Kandungan Anda';

  @override
  String termsS3L1(String appName) {
    return 'Anda memiliki dokumen anda. $appName tidak memuat naiknya, kami tidak menerima salinan dan kami tidak menuntut sebarang hak. Anda bertanggungjawab ke atas kandungan yang diimbas, disimpan dan dikongsi.';
  }

  @override
  String get termsS4Title => 'Penggunaan yang Dibenarkan';

  @override
  String termsS4L1(String appName) {
    return 'Anda bersetuju untuk tidak menggunakan $appName bagi:';
  }

  @override
  String get termsS4L2 =>
      '• Mengimbas, menyalin atau meminda dokumen tanpa hak, atau memalsukan dokumen pengenalan, sijil atau rekod rasmi.';

  @override
  String get termsS4L3 => '• Melanggar hak cipta, privasi atau hak pihak lain.';

  @override
  String get termsS4L4 => '• Melanggar mana-mana undang-undang yang terpakai.';

  @override
  String get termsS4L5 =>
      'Mod kad pengenalan adalah untuk salinan sah sahaja. Pertimbangkan menambah tera air dan berkongsi hanya dengan pihak yang memerlukannya.';

  @override
  String get termsS5Title => 'Tanggungjawab Data Anda';

  @override
  String termsS5L1(String appName) {
    return '$appName menyimpan dokumen hanya pada peranti anda dan mengecualikannya daripada sandaran (lihat Dasar Privasi). Jika anda kehilangan, menetapkan semula atau menggantikan telefon, atau menyahpasang aplikasi, dokumen anda akan hilang dan tidak dapat dipulihkan. Eksport atau kongsi salinan apa-apa yang penting.';
  }

  @override
  String get termsS5L2 =>
      'Anda juga bertanggungjawab melindungi peranti anda, contohnya dengan kunci skrin.';

  @override
  String get termsS6Title => 'Ketepatan Imbasan dan Pengecaman Teks';

  @override
  String get termsS6L1 =>
      'Pengesanan tepi, pembaikan imej dan pengecaman teks boleh melakukan kesilapan. Semak halaman dan teks sebelum digunakan untuk tujuan penting seperti perundangan, kewangan atau perubatan.';

  @override
  String termsS6L2(String appName) {
    return 'Penerimaan imbasan sebagai salinan sah ditentukan oleh organisasi penerima, bukan oleh $appName.';
  }

  @override
  String get termsS7Title => 'Lesen dan Pemilikan';

  @override
  String termsS7L1(String appName) {
    return 'Anda boleh memasang dan menggunakan $appName untuk kegunaan peribadi atau perniagaan anda sendiri. Jangan salin, jual semula atau edar semula aplikasi ini, atau membuang notis daripadanya, kecuali sebagaimana dibenarkan oleh undang-undang yang terpakai.';
  }

  @override
  String termsS7L2(String appName) {
    return '$appName mengandungi komponen sumber terbuka pihak ketiga di bawah lesen masing-masing, disenaraikan dalam aplikasi di Tetapan > Lesen sumber terbuka.';
  }

  @override
  String get termsS8Title => 'Penafian Jaminan';

  @override
  String termsS8L1(String appName) {
    return '$appName disediakan atas dasar **\"SEBAGAIMANA ADANYA\"** dan **\"SEBAGAIMANA TERSEDIA\"**, setakat maksimum yang dibenarkan oleh undang-undang.';
  }

  @override
  String get termsS8L2 => 'Kami tidak menjamin bahawa:';

  @override
  String get termsS8L3 => '• Aplikasi ini akan memenuhi keperluan khusus anda.';

  @override
  String get termsS8L4 =>
      '• Aplikasi ini sentiasa tersedia, tanpa gangguan, selamat atau bebas ralat.';

  @override
  String get termsS8L5 =>
      '• Imbasan, pembaikan, eksport atau teks akan sentiasa lengkap, tepat atau sesuai untuk tujuan tertentu.';

  @override
  String get termsS9Title => 'Had Liabiliti';

  @override
  String termsS9L1(String appName) {
    return 'Setakat maksimum yang dibenarkan oleh undang-undang yang terpakai, kami tidak bertanggungjawab atas kerugian atau ganti rugi yang timbul daripada atau berkaitan dengan penggunaan anda, atau ketidakupayaan anda menggunakan, aplikasi ini.';
  }

  @override
  String get termsS9L2 =>
      'Ini termasuk, setakat yang dibenarkan oleh undang-undang, kerugian atau akibat yang timbul daripada:';

  @override
  String get termsS9L3 =>
      '• Dokumen yang hilang, dipadam atau tidak dapat dipulihkan, termasuk selepas peranti hilang, ditetapkan semula atau diganti.';

  @override
  String get termsS9L4 =>
      '• Kebergantungan pada imbasan atau teks yang tidak tepat atau tidak lengkap.';

  @override
  String get termsS9L5 =>
      '• Perkongsian dokumen dengan aplikasi atau individu lain.';

  @override
  String get termsS9L6 =>
      '• Masalah peranti, sistem operasi atau storan di luar kawalan kami.';

  @override
  String get termsS9L7 =>
      'Tiada apa dalam Terma ini yang mengecualikan liabiliti atau hak undang-undang yang tidak boleh dikecualikan mengikut undang-undang.';

  @override
  String get termsS10Title => 'Pengubahsuaian & Penghentian Aplikasi';

  @override
  String termsS10L1(String appName) {
    return 'Kami boleh mengubah suai, mengemas kini, menggantung, menyekat atau menghentikan mana-mana ciri atau fungsi $appName pada bila-bila masa, dan kami tidak berkewajipan mengekalkan mana-mana ciri tertentu selama-lamanya.';
  }

  @override
  String get termsS11Title => 'Perubahan pada Terma Ini';

  @override
  String get termsS11L1 =>
      'Kami mungkin mengemas kini Terma ini dari semasa ke semasa di dalam aplikasi dan tarikh \"Kemas Kini Terakhir\" akan disemak semula.';

  @override
  String get termsS11L2 =>
      'Jika Terma berubah dengan cara yang penting, aplikasi akan meminta anda menerima versi baharu sebelum meneruskan, dan ia menyimpan rekod versi yang anda terima.';

  @override
  String termsS11L3(String appName) {
    return 'Penggunaan berterusan $appName selepas kemas kini tertakluk kepada Terma baharu setakat dibenarkan oleh undang-undang.';
  }

  @override
  String get termsS12Title => 'Undang-undang yang Mentadbir';

  @override
  String get termsS12L2 =>
      'Terjemahan Terma ini dan Dasar Privasi disediakan untuk kemudahan. Jika terjemahan berbeza daripada versi bahasa Inggeris, versi bahasa Inggeris terpakai, melainkan undang-undang di tempat anda tinggal menetapkan sebaliknya.';

  @override
  String get termsS12L1 =>
      'Terma ini ditadbir oleh undang-undang Malaysia, kecuali apabila undang-undang perlindungan pengguna mandatori di negara anda sendiri mengatasi perkara ini dan memberi anda hak tambahan.';

  @override
  String get termsS13Title => 'Maklumat Hubungan';

  @override
  String termsS13L1(String appName) {
    return 'Jika anda mempunyai soalan atau maklum balas tentang Terma Perkhidmatan atau $appName, hubungi kami di:';
  }

  @override
  String get termsS13L2 => '• **Penerbit:** Neoh Kai Zhi (pembangun individu)';

  @override
  String termsS13L3(String email) {
    return '• **E-mel:** $email';
  }

  @override
  String get commonOk => 'OK';

  @override
  String errorWidgetDebug(String detail) {
    return 'Bahagian skrin ini tidak dapat dipaparkan.\n\n$detail';
  }

  @override
  String get errorWidgetRelease =>
      'Bahagian skrin ini tidak dapat dipaparkan. Kembali dan cuba lagi.';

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
      other: '$remaining ketikan lagi untuk menogol pilihan pembangun.',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsResetSnack => 'Pilihan diset semula';

  @override
  String get devTurnOffSubtitle =>
      'Mematikannya menetapkan semula semua pilihan.';

  @override
  String get devSectionDetection => 'Pengesanan';

  @override
  String get devLearnedModelTitle => 'Model halaman pintar';

  @override
  String get devLearnedModelSubtitle =>
      'Mengesan halaman dahulu; pengesan klasik sebagai sandaran.';

  @override
  String get devModelThreads => 'Jaluran model';

  @override
  String get devLiveModelTitle => 'Model dalam pratonton langsung';

  @override
  String get devLiveModelSubtitle =>
      'Garis panduan kamera menggunakan model yang sama.';

  @override
  String get devWorkersTitle => 'Pekerja proses';

  @override
  String devWorkersAutoHint(int count) {
    return 'Auto = $count';
  }

  @override
  String get devNativeCodecTitle => 'Kodek foto asli';

  @override
  String get devNativeCodecSubtitle =>
      'Telefon menyahkod dan mengekod foto (Android).';

  @override
  String get devNativeWarpTitle => 'Potongan halaman asli';

  @override
  String get devNativeWarpSubtitle =>
      'Telefon memotong halaman daripada foto penuh.';

  @override
  String get devTimingTitle => 'Ringkasan masa';

  @override
  String get devTimingSubtitle => 'Masa setiap peringkat selepas import.';

  @override
  String get devDetectorBenchmarkTitle => 'Penanda aras pengesan';

  @override
  String get devDetectorBenchmarkSubtitle =>
      'Label foto, ukur ketepatan pengesan';

  @override
  String get devModelSpeedTitle => 'Kelajuan model';

  @override
  String get devCheckingModel => 'Menyemak fail model…';

  @override
  String get devNoModelFile => 'Tiada fail model';

  @override
  String devModelFileSize(String mb) {
    return 'Fail model · $mb MB';
  }

  @override
  String get devModelFileUnreadable => 'Fail model tidak dapat dibaca';

  @override
  String get devReloadModelTitle => 'Muat semula model';

  @override
  String get devReloadModelSubtitle => 'Guna model terbaharu sekarang';

  @override
  String get devLoadingModel => 'Memuatkan model…';

  @override
  String get devMeasuring => 'Mengukur…';

  @override
  String get devModelOpenFailed =>
      'Model tidak dapat dibuka (hilang, rosak atau tidak disokong pada telefon ini).';

  @override
  String devMeasureFailed(String error) {
    return 'Pengukuran gagal: $error';
  }

  @override
  String incomingTooManyFiles(int count) {
    return 'Hanya $count fail pertama dibuka.';
  }

  @override
  String incomingNotSharedAsFile(String name) {
    return '“$name” tidak dikongsi sebagai fail, jadi ia tidak dapat dibuka.';
  }

  @override
  String incomingFileTooLarge(String name) {
    return '“$name” lebih besar daripada 100 MB.';
  }

  @override
  String incomingShareTooLarge(String name) {
    return '“$name” akan melebihi had 300 MB bagi satu perkongsian.';
  }

  @override
  String incomingCouldNotRead(String name) {
    return '“$name” tidak dapat dibaca.';
  }

  @override
  String get incomingSharedTextFailed =>
      'Teks yang dikongsi tidak dapat dibuka.';

  @override
  String get incomingSharedTextName => 'Teks dikongsi';

  @override
  String get errorNotEnoughSpace => 'ruang storan tidak mencukupi';

  @override
  String get errorNoAppToOpen =>
      'tiada aplikasi ditemui untuk membuka fail ini';

  @override
  String get errorFileNotFound => 'fail tidak ditemui';

  @override
  String get errorPermissionDenied => 'kebenaran ditolak';

  @override
  String get errorNoFilePicker => 'tidak dapat membuka pemilih fail sistem';

  @override
  String get defaultDocumentFileName => 'dokumen';

  @override
  String get consentPointNoTrackingIos =>
      'Tiada akaun, iklan atau penjejakan. Pada iOS, pengecaman teks Google ML Kit mungkin menghantar diagnostik asas ke Google (tidak pernah dokumen anda).';

  @override
  String get pageManagerDeleteUndoNote =>
      'Halaman yang dipilih akan dibuang daripada dokumen ini. Anda boleh buat asal sejurus selepas itu.';

  @override
  String get commonSelect => 'Pilih';

  @override
  String get commonCancelling => 'Membatalkan…';

  @override
  String get homeImportCancelled => 'Import dibatalkan';

  @override
  String get cameraFlashOff => 'Denyar: mati';

  @override
  String get cameraFlashAuto => 'Denyar: auto';

  @override
  String get cameraFlashOn => 'Denyar: hidup';

  @override
  String get cropCornerTopLeft => 'Bucu kiri atas';

  @override
  String get cropCornerTopRight => 'Bucu kanan atas';

  @override
  String get cropCornerBottomRight => 'Bucu kanan bawah';

  @override
  String get cropCornerBottomLeft => 'Bucu kiri bawah';

  @override
  String cropCornerSemantics(String corner, int x, int y) {
    return '$corner, $x% dari kiri, $y% dari atas';
  }

  @override
  String get cropMoveLeft => 'Alih ke kiri';

  @override
  String get cropMoveRight => 'Alih ke kanan';

  @override
  String get cropMoveUp => 'Alih ke atas';

  @override
  String get cropMoveDown => 'Alih ke bawah';
}

// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Snappaper';

  @override
  String get commonCancel => '取消';

  @override
  String get commonDone => '完成';

  @override
  String get commonSave => '保存';

  @override
  String get commonDelete => '删除';

  @override
  String get commonUndo => '撤销';

  @override
  String get commonRedo => '重做';

  @override
  String get commonReset => '重置';

  @override
  String get commonApply => '应用';

  @override
  String get commonClose => '关闭';

  @override
  String get commonClear => '清除';

  @override
  String get commonBack => '返回';

  @override
  String get commonNext => '下一步';

  @override
  String get commonSkip => '跳过';

  @override
  String get commonTryAgain => '重试';

  @override
  String get commonMoreOptions => '更多选项';

  @override
  String get commonLoading => '加载中';

  @override
  String get commonWorking => '处理中…';

  @override
  String get commonSaving => '保存中…';

  @override
  String get commonPreparing => '准备中…';

  @override
  String get commonApplying => '应用中…';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonShare => '分享';

  @override
  String get commonCopy => '复制';

  @override
  String get commonRemove => '移除';

  @override
  String get commonNew => '新建';

  @override
  String get commonKeepEditing => '继续编辑';

  @override
  String get commonDiscard => '放弃';

  @override
  String get commonDiscardChangesTitle => '放弃更改？';

  @override
  String get commonDiscardChangesMessage => '您的更改尚未应用。';

  @override
  String get commonDiscardUnsavedMessage => '您的更改尚未保存。';

  @override
  String get commonCopiedToClipboard => '已复制到剪贴板';

  @override
  String get commonSelectAll => '全选';

  @override
  String get commonDeselectAll => '取消全选';

  @override
  String commonSelectedCount(int count) {
    return '已选 $count 项';
  }

  @override
  String commonPageIndexOfTotal(int current, int total) {
    return '第 $current 页，共 $total 页';
  }

  @override
  String commonPageNumber(int number) {
    return '第 $number 页';
  }

  @override
  String commonWasPageNumber(int number) {
    return '原第 $number 页';
  }

  @override
  String commonActiveLabel(String label) {
    return '$label，已启用';
  }

  @override
  String get commonPreviousPage => '上一页';

  @override
  String get commonNextPage => '下一页';

  @override
  String get commonCompare => '对比';

  @override
  String get commonCompareOriginal => '与原图对比';

  @override
  String get commonReview => '预览';

  @override
  String get commonAll => '全部';

  @override
  String get commonPages => '页面';

  @override
  String commonOfTotal(int selected, int total) {
    return '$selected/$total';
  }

  @override
  String get commonScan => '扫描';

  @override
  String get commonGallery => '相册';

  @override
  String get commonAuto => '自动';

  @override
  String get commonCrop => '裁剪';

  @override
  String get commonFilter => '滤镜';

  @override
  String get commonAdjust => '调整';

  @override
  String get commonRetake => '重拍';

  @override
  String get commonRotateLeft => '向左旋转';

  @override
  String get commonRotateRight => '向右旋转';

  @override
  String get commonRename => '重命名';

  @override
  String get commonSearchHint => '搜索标题和识别文本';

  @override
  String get commonClearSearch => '清除搜索';

  @override
  String get commonSaveToDevice => '保存到设备';

  @override
  String get commonSaveInProgress => '正在保存中，请稍候。';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页',
    );
    return '$_temp0';
  }

  @override
  String resultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条结果',
    );
    return '$_temp0';
  }

  @override
  String dateToday(String time) {
    return '今天 $time';
  }

  @override
  String dateYesterday(String time) {
    return '昨天 $time';
  }

  @override
  String dateMonthDayTime(String date, String time) {
    return '$date $time';
  }

  @override
  String get errorSystem => '发生系统错误';

  @override
  String get errorFileIo => '无法读写该文件';

  @override
  String get errorUnsupportedFormat => '不支持该文件格式';

  @override
  String get errorOutOfMemory => '设备内存不足';

  @override
  String get errorTimeout => '操作超时';

  @override
  String get errorUnexpected => '未能完成此操作，请重试。';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionAppearance => '外观';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeSystem => '系统';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsLanguage => '语言';

  @override
  String settingsLanguageSystemSummary(String language) {
    return '跟随系统（$language）';
  }

  @override
  String get languagePickerTitle => '语言';

  @override
  String get languageSystemDefault => '跟随系统';

  @override
  String languageSystemSubtitle(String language) {
    return '与设备一致（$language）';
  }

  @override
  String get languageNameEn => '英语';

  @override
  String get languageNameMs => '马来语';

  @override
  String get languageNameTa => '泰米尔语';

  @override
  String get languageNameZhHans => '简体中文';

  @override
  String get languageNameZhHant => '繁体中文';

  @override
  String get settingsSectionCamera => '相机';

  @override
  String get settingsAutoCapture => '自动拍摄';

  @override
  String get settingsCameraQuality => '相机画质';

  @override
  String get settingsQualityFast => '流畅';

  @override
  String get settingsQualityHd => '高清';

  @override
  String get settingsQualityMax => '最高';

  @override
  String get settingsQualityFastName => '流畅（1080p）';

  @override
  String get settingsQualityHdName => '高清（4K）';

  @override
  String get settingsQualityMaxName => '最高画质';

  @override
  String get settingsQualityFastDesc => '1080p。实时边框最流畅，小字略微柔和。';

  @override
  String get settingsQualityHdDesc => '4K。整页文字清晰且边框流畅，推荐。';

  @override
  String get settingsQualityMaxDesc => '相机最高分辨率。适合小字或远距离页面；部分手机边框可能略卡。';

  @override
  String settingsQualityReducedNote(String chosen, String active) {
    return '$chosen 在此设备上运行较慢，相机已切换为 $active。再次选择 $chosen 可重试。';
  }

  @override
  String get settingsAutoAdjustQuality => '自动调整画质';

  @override
  String get settingsAutoAdjustQualitySubtitle => '设备卡顿时自动降低画质';

  @override
  String get settingsSectionMore => '更多';

  @override
  String get settingsHomeWidgets => '主屏幕小组件';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsDeveloperOptions => '开发者选项';

  @override
  String get settingsSectionYourData => '您的数据';

  @override
  String get settingsDeleteAllData => '删除我的所有数据';

  @override
  String get settingsDeleteAllDataTitle => '删除我的所有数据？';

  @override
  String get settingsDeleteAllDataMessage =>
      '这将移除此设备上的所有文档、签名和设置（包括条款与隐私政策的同意记录）。此操作无法撤销，且没有备份。';

  @override
  String get settingsDeleteAllDataConfirm => '全部删除';

  @override
  String get settingsDeletingAllData => '正在删除所有数据…';

  @override
  String get settingsDeleteAllDataError => '部分数据未能删除，请重试。';

  @override
  String get aboutTitle => '关于';

  @override
  String aboutVersion(String version, String build) {
    return '版本 $version+$build';
  }

  @override
  String get aboutVersionUnavailable => '版本不可用';

  @override
  String get aboutTaglineTitle => '你的随身扫描仪';

  @override
  String get aboutTaglineBody => '纸张照片一键变成清晰平整的 PDF 页面。';

  @override
  String get aboutSectionFeatures => '功能特点';

  @override
  String get aboutFeatureCropTitle => '自动裁剪扫描';

  @override
  String get aboutFeatureCropDesc => '自动识别边缘并矫正，即使在叠放或阴影环境下。';

  @override
  String get aboutFeatureFiltersTitle => '图像净化滤镜';

  @override
  String get aboutFeatureFiltersDesc => '去阴影、黑白、灰度等多种模式。';

  @override
  String get aboutFeatureOcrTitle => '文字识别';

  @override
  String get aboutFeatureOcrDesc => '识别页面文字并导出至 Word。';

  @override
  String get aboutFeaturePdfTitle => 'PDF、签名与分享';

  @override
  String get aboutFeaturePdfDesc => '合并页面、添加签名并轻松分享。';

  @override
  String get aboutSectionLegal => '法律信息';

  @override
  String get aboutPrivacyPolicy => '隐私政策';

  @override
  String get aboutTermsOfService => '服务条款';

  @override
  String get aboutReplayIntro => '重播介绍';

  @override
  String get aboutOpenSourceLicenses => '开源许可';

  @override
  String get aboutDevOffSnack => '已关闭开发者选项。';

  @override
  String get aboutDevOnSnack => '已开启开发者选项，可在设置中查看。';

  @override
  String get aboutDevEnableTitle => '开启开发者选项？';

  @override
  String get aboutDevEnableBody => '这些选项用于测试扫描器。更改设置可能导致扫描变慢或精度下降。您可以随时关闭。';

  @override
  String get aboutDevEnableConfirm => '开启';

  @override
  String get consentSaveError => '无法保存您的选择，请重试。';

  @override
  String get consentTitleReconsent => '我们更新了条款';

  @override
  String get consentTitleFirst => '开始之前';

  @override
  String consentIntroReconsent(String appName) {
    return '请查阅更新后的文件以继续使用 $appName。';
  }

  @override
  String consentIntroFirst(String appName) {
    return '$appName 仅在这部手机上扫描和存储您的文档。这意味着：';
  }

  @override
  String get consentPointLocal => '您的扫描件仅保存在此设备上，不会上传到任何地方。';

  @override
  String get consentPointNoTracking => '无账号、无广告、无分析、无追踪。';

  @override
  String get consentPointNoBackup => '没有云端备份。请自行导出或分享需要保留的副本。';

  @override
  String get consentAgreePrefix => '我同意';

  @override
  String get consentAgreeMiddle => '和';

  @override
  String get consentAgreeSuffix => '。';

  @override
  String get consentAgeConfirm => '我已年满 13 周岁。';

  @override
  String get consentContinue => '同意并继续';

  @override
  String get consentDeclineNote => '如果您不同意，请关闭此应用。';

  @override
  String get onboardingSlide1Title => '数秒完成页面扫描';

  @override
  String onboardingSlide1Body(String appName) {
    return '$appName 会自动识别取景框中的页面边缘并为您拉直矫正。';
  }

  @override
  String get onboardingSlide2Title => '清晰优化，轻松分享';

  @override
  String get onboardingSlide2Body => '按需调整页面、识别文字、添加签名，随时导出为 PDF。';

  @override
  String get onboardingSlide3Title => '扫描文件完全归您掌控';

  @override
  String get onboardingSlide3Point1 => '扫描件仅存于此设备，本应用没有服务器可上传。';

  @override
  String get onboardingSlide3Point2 => '仅在扫描时使用相机，仅在选取或保存照片时访问相册。';

  @override
  String get onboardingSlide3Point3 => '仅当您主动分享、导出或保存时，文件才会离开本应用。';

  @override
  String get onboardingConsentAccepted => '您已同意服务条款和隐私政策。';

  @override
  String onboardingConsentAcceptedAt(String date) {
    return '您已同意服务条款和隐私政策（$date）。';
  }

  @override
  String get onboardingConsentNotAccepted => '您尚未同意当前版本的服务条款和隐私政策。';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingSampleBadge => '示例';

  @override
  String get onboardingScanPreviewLabel => '示例：扫描仪框选的页面';

  @override
  String get onboardingLibraryPreviewLabel => '示例：含 PDF 和分享操作的库文档';

  @override
  String get onboardingSampleDocument => '示例文档';

  @override
  String legalLastUpdated(String date) {
    return '最后更新：$date';
  }

  @override
  String get legalCopyTooltip => '复制文本';

  @override
  String get legalEmailTooltip => '发邮件给开发者';

  @override
  String legalNoEmailApp(String email) {
    return '未找到邮件应用，已复制地址：$email';
  }

  @override
  String get licensesTitle => '开源许可';

  @override
  String get licensesLoadError => '无法加载开源许可。';

  @override
  String get licensesOtherGroup => '其他';

  @override
  String get homeDocumentsTitle => '文档';

  @override
  String get homeNoDocsToSearch => '暂时没有可搜索的文档。';

  @override
  String get homeDocUnavailable => '该文档已不可用。';

  @override
  String get homeNeedTwoToMerge => '至少需要两个文档才能合并。';

  @override
  String get homeMergeDocuments => '合并文档';

  @override
  String get homeUpdateFavFailed => '无法更新收藏状态';

  @override
  String get homeLoadError => '无法加载您的文档';

  @override
  String get homeCancelSelection => '取消选择';

  @override
  String get homeSharePdfs => '分享 PDF';

  @override
  String get homeMergeTooltip => '合并为一个文档';

  @override
  String get homeListView => '列表视图';

  @override
  String get homeGridView => '网格视图';

  @override
  String get homeSortTooltip => '排序';

  @override
  String get homeSortByHeader => '排序方式';

  @override
  String get sortNewest => '最新优先';

  @override
  String get sortOldest => '最早优先';

  @override
  String get sortNameAsc => '名称（A–Z）';

  @override
  String get sortNameDesc => '名称（Z–A）';

  @override
  String get sortMostPages => '页数最多';

  @override
  String get sortFewestPages => '页数最少';

  @override
  String homeFilterAll(int count) {
    return '全部（$count）';
  }

  @override
  String homeFilterFavorites(int count) {
    return '收藏（$count）';
  }

  @override
  String get homeFavAdd => '加入收藏';

  @override
  String get homeFavRemove => '取消收藏';

  @override
  String get homeBadgeText => '文字';

  @override
  String homeEnhancingBadge(int ready, int total) {
    return '增强中 $ready/$total';
  }

  @override
  String get homeFoundInText => '在识别文本中找到';

  @override
  String get homeEmptyTitle => '扫描您的第一份文档';

  @override
  String get homeEmptySubtitle => '扫描页面或导入照片即可开始。';

  @override
  String get homeEmptyStartScan => '开始扫描';

  @override
  String get homeEmptyImportGallery => '从相册导入';

  @override
  String get homeNoFavoritesTitle => '暂无收藏';

  @override
  String get homeNoFavoritesBody => '点击文档上的星标即可收藏到这里。';

  @override
  String homeNoResultsFor(String query) {
    return '未找到“$query”的相关结果';
  }

  @override
  String get homeNoMatchesTitle => '无匹配项';

  @override
  String get homeOnlyFavoritesSearched => '仅在收藏文档中搜索。';

  @override
  String get homeNoResultsBody => '请检查拼写或减少关键词。搜索也会查找已识别的文本内容。';

  @override
  String get homeSearchAllDocs => '搜索全部文档';

  @override
  String get homeLoadingDocs => '正在加载文档';

  @override
  String homeDeleteDocTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 份文档？',
      one: '删除文档？',
    );
    return '$_temp0';
  }

  @override
  String homeDeleteDocMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这些文档将从此设备移除，您仍可立即撤销。',
      one: '该文档将从此设备移除，您仍可立即撤销。',
    );
    return '$_temp0';
  }

  @override
  String homeDeletedSingleSnack(String title) {
    return '已删除“$title”';
  }

  @override
  String homeDeletedMultiSnack(int count) {
    return '已删除 $count 份文档';
  }

  @override
  String homeImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个文件，可在文档库中查看。',
      one: '已导入 1 个文件。',
    );
    return '$_temp0';
  }

  @override
  String homeImportFailed(String error) {
    return '导入失败：$error';
  }

  @override
  String homeSaveScanFailed(String error) {
    return '无法保存扫描件：$error';
  }

  @override
  String homeOpeningPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在打开 $count 张照片…',
    );
    return '$_temp0';
  }

  @override
  String homeOpenFilePickerFailed(String error) {
    return '无法打开文件选择器：$error';
  }

  @override
  String get homeFileTypeUnsupported => '不支持该文件类型。';

  @override
  String homeFileTypeAllowed(String extensions) {
    return '请选择 .$extensions 文件。';
  }

  @override
  String homeFileEmpty(String name) {
    return '“$name”为空文件。';
  }

  @override
  String get homeFileTooLarge => '此文件超过 100 MB。';

  @override
  String homeCouldNotReadFile(String error) {
    return '无法读取该文件：$error';
  }

  @override
  String homeImportingFile(String name) {
    return '正在导入 $name…';
  }

  @override
  String homeBusySingleDoc(String title) {
    return '“$title”仍在增强中。';
  }

  @override
  String homeBusyMultiDocs(int count) {
    return '$count 份文档仍在增强中。';
  }

  @override
  String get homePreparingPdf => '正在准备 PDF…';

  @override
  String homePreparePdfFailed(String error) {
    return '无法准备 PDF（$error）。';
  }

  @override
  String get homeNoPdfToShare => '所选文档没有可分享的 PDF。';

  @override
  String homeShareFailed(String error) {
    return '分享失败（$error）。';
  }

  @override
  String homeMergeDialogTitle(int count) {
    return '合并 $count 份文档？';
  }

  @override
  String get homeMergeDialogBody =>
      '这些文档的页面将按您的选择顺序合并为一份新文档和 PDF。“替换原文档”会删除原文档（完成后可立即撤销）。';

  @override
  String get homeMergeKeepOriginals => '保留原件';

  @override
  String get homeMergeReplaceOriginals => '替换原件';

  @override
  String get homeMergingOverlay => '正在合并文档…';

  @override
  String homeMergeFailed(String error) {
    return '合并失败：$error';
  }

  @override
  String get toolSectionScan => '扫描';

  @override
  String get toolSectionImport => '导入';

  @override
  String get toolSectionConvert => '转换';

  @override
  String get toolSectionEdit => '编辑';

  @override
  String get toolSectionUtilities => '实用工具';

  @override
  String get toolScanDocument => '扫描文档';

  @override
  String get toolIdCard => '证件扫描';

  @override
  String get toolImportImages => '导入图片';

  @override
  String get toolImportFile => '导入文件';

  @override
  String get toolWordToPdf => 'Word 转 PDF';

  @override
  String get toolPowerpointToPdf => 'PPT 转 PDF';

  @override
  String get toolExcelToPdf => 'Excel 转 PDF';

  @override
  String get toolTextToPdf => '文本转 PDF';

  @override
  String get toolPdfToWord => 'PDF 转 Word';

  @override
  String get toolPdfToExcel => 'PDF 转 Excel';

  @override
  String get toolPdfToText => 'PDF 转文本';

  @override
  String get toolPdfToImages => 'PDF 转图片';

  @override
  String get toolSearchDocuments => '搜索文档';

  @override
  String get toolMergeDocuments => '合并文档';

  @override
  String get toolSign => '签名';

  @override
  String get toolEraser => '橡皮擦';

  @override
  String get toolRemoveInk => '去手写';

  @override
  String get toolRemoveFingers => '去手指';

  @override
  String get toolCrop => '裁剪';

  @override
  String get toolFilter => '滤镜';

  @override
  String get toolAdjust => '调整';

  @override
  String get toolEditText => '编辑文字';

  @override
  String get toolReorderPages => '调整页序';

  @override
  String get toolManagePages => '管理页面';

  @override
  String get toolRename => '重命名';

  @override
  String get toolsMoreTools => '更多工具';

  @override
  String get toolsQuickTools => '快捷工具';

  @override
  String get toolsEditQuickTools => '编辑快捷工具';

  @override
  String get toolsPreviewHeader => '预览';

  @override
  String toolsInQuickToolsHeader(int count, int max) {
    return '已添加快捷工具（$count/$max）';
  }

  @override
  String get toolsOnlyMoreShown => '仅显示“更多工具”。';

  @override
  String get toolsAddToQuickTools => '添加到快捷工具';

  @override
  String get toolsQuickToolsFullNote => '快捷工具已满，请先移除一个。';

  @override
  String get toolsQuickToolsFullSnack => '快捷工具已满，请先移除一个。';

  @override
  String toolsAddedToQuick(String label) {
    return '已将“$label”添加到快捷工具';
  }

  @override
  String toolsRemovedFromQuick(String label) {
    return '已将“$label”从快捷工具移除';
  }

  @override
  String toolsAddTooltip(String label) {
    return '将 $label 添加到快捷工具';
  }

  @override
  String toolsRemoveTooltip(String label) {
    return '从快捷工具移除 $label';
  }

  @override
  String get chooseDocEmpty => '暂无文档';

  @override
  String chooseDocEmptyMinPages(int minPages) {
    return '没有达到 $minPages 页的文档';
  }

  @override
  String get chooseDocNoMatch => '没有匹配的文档';

  @override
  String chooseDocMergePosition(int position) {
    return '合并顺序 $position';
  }

  @override
  String chooseDocMergeAction(int count) {
    return '合并 $count 份文档';
  }

  @override
  String get chooseDocPickTwoOrMore => '请选择至少两份';

  @override
  String get chooseDocFromDevice => '从设备选择文件';

  @override
  String get widgetsScreenTitle => '主屏幕小组件';

  @override
  String get widgetQuickScan => '快速扫描';

  @override
  String get widgetLibrary => '文档库';

  @override
  String get widgetRecentScans => '最近扫描';

  @override
  String widgetPinFailed(String appName) {
    return '无法打开添加提示。请长按主屏幕，选择“小组件”，然后选择 $appName。';
  }

  @override
  String get widgetOnHomeScreen => '已添加到主屏幕';

  @override
  String get widgetAdded => '已添加';

  @override
  String get widgetConfirming => '确认中';

  @override
  String get widgetAddToHome => '添加到主屏幕';

  @override
  String widgetIosNote(String appName) {
    return '添加小组件：长按主屏幕，点击 +，然后选择 $appName。';
  }

  @override
  String widgetAndroidNote(String appName) {
    return '添加小组件：长按主屏幕，选择“小组件”，然后选择 $appName。';
  }

  @override
  String get cameraAutoCapture => '自动拍摄';

  @override
  String get cameraAutoOn => '自动拍摄已开启';

  @override
  String get cameraAutoOff => '自动拍摄已关闭';

  @override
  String get cameraFlashTooltip => '闪光灯';

  @override
  String get cameraOptionsTooltip => '相机选项';

  @override
  String get cameraQualityMaxSubtitle => '最清晰，边框较慢';

  @override
  String cameraReviewPagesSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '查看已拍的 $count 页',
    );
    return '$_temp0';
  }

  @override
  String get cameraFinishingPages => '正在处理页面…';

  @override
  String get cameraTakePhoto => '拍照';

  @override
  String get cameraNoCameraFound => '未在此设备上检测到相机。';

  @override
  String cameraProblemDenied(String appName) {
    return '$appName 的相机权限已关闭。请在系统设置中允许后返回扫描。';
  }

  @override
  String get cameraProblemRestricted =>
      '此设备的相机访问受限（例如屏幕使用时间或工作资料）。请联系设备管理员开启权限。';

  @override
  String cameraProblemOpenFailed(String detail) {
    return '无法打开相机：$detail';
  }

  @override
  String get cameraOpenSettings => '打开设置';

  @override
  String cameraOpenSettingsFailed(String appName) {
    return '无法打开系统设置，请手动前往设置允许 $appName 访问相机。';
  }

  @override
  String get cameraSteppedDown1080 => '已切换至 1080p 以保持边框流畅，可在相机菜单更改。';

  @override
  String get cameraSteppedDown4k => '已切换至 HD（4K）以保持边框流畅，可在相机菜单更改。';

  @override
  String cameraCaptureFailed(String error) {
    return '拍照失败：$error';
  }

  @override
  String get cameraDiscardTitle => '放弃已拍页面？';

  @override
  String cameraDiscardMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已拍摄的 $count 页将丢失。',
      one: '已拍摄的页面将丢失。',
    );
    return '$_temp0';
  }

  @override
  String get cameraKeepScanning => '继续扫描';

  @override
  String cameraHintIdPlace(String side) {
    return '$side：请将证件放入框内';
  }

  @override
  String cameraHintIdUnclear(String side) {
    return '$side：边缘不够清晰，点击拍摄';
  }

  @override
  String cameraHintIdHold(String side) {
    return '$side：请保持稳定…';
  }

  @override
  String cameraHintIdDetectedAuto(String side) {
    return '$side：已识别证件，保持稳定自动拍摄';
  }

  @override
  String cameraHintIdDetectedManual(String side) {
    return '$side：已识别证件，点击拍摄';
  }

  @override
  String get cameraHintDetectorOff => '自动检测已关闭：对准页面后点击快门';

  @override
  String get cameraHintNoEdges => '未找到页面边缘：请换用纯色对比背景';

  @override
  String get cameraHintLooking => '正在查找页面…';

  @override
  String get cameraHintUnclear => '边缘不够清晰：点击拍摄';

  @override
  String get cameraHintHoldSteady => '请保持稳定…';

  @override
  String get cameraHintFoundAuto => '已找到页面：保持稳定自动拍摄';

  @override
  String get cameraHintFoundManual => '已找到页面：点击拍摄';

  @override
  String get shotReviewPageRemoved => '已移除该页';

  @override
  String get shotReviewEmpty => '暂无页面';

  @override
  String get shotReviewNotCropped => '未裁剪';

  @override
  String shotReviewDeletePage(int number) {
    return '删除第 $number 页';
  }

  @override
  String get cropDiscardMessage => '您刚刚调整的裁剪将不会应用。';

  @override
  String get cropLoadError => '无法加载该图片进行裁剪。';

  @override
  String get cropAutoDetect => '自动识别';

  @override
  String get cropFullImage => '全图';

  @override
  String get cropOutlineCheck => '请检查边框，拖动四角对齐页面边缘。';

  @override
  String get cropOutlineNotFound => '未检测到页面，请拖动四角对齐边缘。';

  @override
  String get filterOriginal => '原图';

  @override
  String get filterNoShadow => '去阴影';

  @override
  String get filterBwShort => '黑白';

  @override
  String get filterBw => '黑白';

  @override
  String get filterGrayscale => '灰度';

  @override
  String get filterCustom => '自定义';

  @override
  String get adjustBrightness => '亮度';

  @override
  String get adjustBrightnessDesc => '整体变亮或变暗。';

  @override
  String get adjustContrast => '对比度';

  @override
  String get adjustContrastDesc => '增强文字与纸张背景的反差。';

  @override
  String get adjustSharpness => '锐度';

  @override
  String get adjustSharpnessDesc => '使文字和线条边缘更锐利。';

  @override
  String get adjustShadows => '阴影';

  @override
  String get adjustShadowsDesc => '均匀消除页面阴影和明暗不均。';

  @override
  String get adjustGlare => '反光';

  @override
  String get adjustGlareDesc => '还原被强光反射冲淡的文字。';

  @override
  String get adjustShowThrough => '透印消除';

  @override
  String get adjustShowThroughDesc => '隐藏薄纸背面透出的文字。';

  @override
  String adjustResetToolTooltip(String tool) {
    return '重置$tool';
  }

  @override
  String filterSignedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '所选的 $count 页包含签名，更换滤镜将移除签名。',
      one: '所选的 1 页包含签名，更换滤镜将移除签名。',
    );
    return '$_temp0';
  }

  @override
  String get pageSelectTitle => '选择页面';

  @override
  String get pageSelectApplyTitle => '应用到页面';

  @override
  String get enhanceNotInChosen => '不在所选页面中';

  @override
  String get enhancePagesToApply => '应用范围';

  @override
  String enhanceOpenPageFailed(String error) {
    return '无法打开此页面：$error';
  }

  @override
  String get eraserClearTitle => '清除所有擦除？';

  @override
  String get eraserClearBody => '此前的所有擦除操作将被撤销。';

  @override
  String get eraserClearAll => '全部清除';

  @override
  String get eraserLookingFingers => '正在检测手指…';

  @override
  String eraserRemovedFingers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已移除 $count 处手指',
    );
    return '$_temp0';
  }

  @override
  String get eraserNoFingersBorders => '页面边缘未检测到手指';

  @override
  String get eraserNoFingersDetected => '未检测到边缘手指';

  @override
  String eraserRemoveFingersFailed(String error) {
    return '去除手指失败：$error';
  }

  @override
  String get eraserRemovingPen => '正在去除笔迹…';

  @override
  String get eraserNoPenUnderBrush => '画笔区域未发现笔迹，请涂抹在文字上方。';

  @override
  String eraserRemovePenFailed(String error) {
    return '去除笔迹失败：$error';
  }

  @override
  String eraserSaveFailed(String error) {
    return '保存失败：$error';
  }

  @override
  String get eraserPanOnTooltip => '已开启平移缩放，点击继续涂抹';

  @override
  String get eraserPanOffTooltip => '平移和缩放页面';

  @override
  String get eraserBrushSize => '画笔大小';

  @override
  String eraserBrushPx(int px) {
    return '$px px';
  }

  @override
  String eraserBrushSemantics(int px) {
    return '画笔大小 $px 像素';
  }

  @override
  String get eraserPenHint => '涂抹在手写字迹上，然后点击“去笔迹”。画笔外的表格线与印刷字会保留。';

  @override
  String get eraserPenOnly => '仅笔迹';

  @override
  String get eraserRemovePen => '去笔迹';

  @override
  String get eraserMatchPaper => '匹配纸色';

  @override
  String get eraserPureWhite => '纯白';

  @override
  String get eraserHintPan => '拖动移动 · 双指缩放';

  @override
  String get eraserHintDraw => '在需要擦除的区域涂抹';

  @override
  String docNeedsMinPages(int count) {
    return '此文档至少需要 $count 页。';
  }

  @override
  String get docNoPages => '此文档没有页面。';

  @override
  String get docStillPreparing => '页面仍在准备中，请稍后再试。';

  @override
  String get docOpenPdf => '打开 PDF';

  @override
  String docOpenPdfFailed(String message) {
    return '无法打开 PDF：$message';
  }

  @override
  String get docNoPdfAvailable => '此文档暂无可用的 PDF 文件。';

  @override
  String get docBuildPdfFailed => '无法生成 PDF';

  @override
  String get docReorderMinPages => '至少需要 2 页才能调整顺序。';

  @override
  String get docManageMinPages => '至少需要 2 页才能管理页面。';

  @override
  String get docAddPages => '添加页面';

  @override
  String get docScanMorePages => '继续扫描页面';

  @override
  String docAddPagesFailed(String error) {
    return '添加页面失败：$error';
  }

  @override
  String get docAddPagesFailedPrefix => '无法添加页面';

  @override
  String docFilteringPage(int current, int total) {
    return '正在优化第 $current/$total 页…';
  }

  @override
  String get docAddingPages => '正在添加页面…';

  @override
  String docAddedPagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 页',
    );
    return '$_temp0';
  }

  @override
  String get docDeletingPage => '正在删除页面…';

  @override
  String docDeletePageFailed(String error) {
    return '删除页面失败：$error';
  }

  @override
  String docPageDeletedSingle(int number) {
    return '已删除第 $number 页';
  }

  @override
  String docPagesDeletedMulti(int count) {
    return '已删除 $count 页';
  }

  @override
  String get docUndoDeleteChanged => '文档已变更，无法撤销删除页面。';

  @override
  String docRestorePageFailed(String error) {
    return '无法恢复页面：$error';
  }

  @override
  String docRenameFailed(String error) {
    return '重命名失败：$error';
  }

  @override
  String get docDeleteOnlyPageTitle => '删除最后一页？';

  @override
  String get docDeleteOnlyPageMsg => '这是最后一页，删除后整个文档也会被移除。您仍可立即撤销。';

  @override
  String get docDeleteDocumentTitle => '删除文档？';

  @override
  String get docDeleteDocumentMsg => '该文档及其 PDF 将从此设备移除，您仍可立即撤销。';

  @override
  String docEnhancingSubtitle(int ready, int total) {
    return '正在增强 $ready/$total 页';
  }

  @override
  String get docEnhancingSemantics => '正在增强页面';

  @override
  String get docEnhancingPill => '增强中…';

  @override
  String get docRemoveSignature => '移除签名';

  @override
  String get docDeleteThisPage => '删除此页';

  @override
  String get docDeleteDocument => '删除文档';

  @override
  String get docToolbarAdd => '添加';

  @override
  String get docToolbarToWord => '转 Word';

  @override
  String get docEditTabImages => '图像';

  @override
  String get docEditTabMarkup => '标注';

  @override
  String get docEditTabPage => '页面';

  @override
  String get docEditRemoveSign => '删签名';

  @override
  String get docEditReorder => '排序';

  @override
  String get docEditManage => '管理';

  @override
  String get docEditDeletePage => '删页';

  @override
  String get docReorderHintSnack => '添加第二页后即可调整顺序。';

  @override
  String get docManageHintSnack => '添加第二页后即可管理页面。';

  @override
  String get docNoImagesFound => '未找到图片';

  @override
  String get docLoadingPage => '正在加载页面';

  @override
  String get docRenameTitle => '重命名文档';

  @override
  String get docRenameFieldLabel => '文档名称';

  @override
  String get docCropConfirmTitle => '裁剪此页？';

  @override
  String get docCropConfirmSignature => '重新裁剪会从原图重新生成此页，原有签名将被移除。';

  @override
  String get docCropConfirmRetouched => '重新裁剪会从原图重新生成此页，原有擦除或清理效果将被移除。';

  @override
  String get docCropConfirmFilter => '重新裁剪会从原图重新生成此页，原有滤镜调整将被移除。';

  @override
  String get docCropAnyway => '仍然裁剪';

  @override
  String get docCroppingBusy => '裁剪中…';

  @override
  String get docCropFailedPrefix => '无法裁剪';

  @override
  String get docFilterNeedsOriginal => '此文档缺少原图，无法使用滤镜。请改用“调整”。';

  @override
  String get docDiscardEditsTitle => '放弃页面编辑？';

  @override
  String docDiscardEditsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这将从原图重新生成页面，其中 $count 页的签名或擦除效果将被移除。',
      one: '这将从原图重新生成页面，原有签名或擦除效果将被移除。',
    );
    return '$_temp0';
  }

  @override
  String get docApplyAnyway => '仍然应用';

  @override
  String docApplyingPage(int current, int total) {
    return '正在应用到第 $current/$total 页…';
  }

  @override
  String get docFilterFailedPrefix => '无法应用滤镜';

  @override
  String get docAdjustFailedPrefix => '无法应用更改';

  @override
  String get docAddingSigBusy => '正在添加签名…';

  @override
  String get docAddSigFailedPrefix => '无法添加签名';

  @override
  String docSigAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 个签名',
      one: '已添加签名',
    );
    return '$_temp0';
  }

  @override
  String get docRemoveSigTitle => '移除签名？';

  @override
  String docRemoveSigRetouched(int number) {
    return '第 $number 页上的所有签名将被移除，之前擦除或清理的内容也会恢复。';
  }

  @override
  String docRemoveSigPlain(int number) {
    return '第 $number 页上的所有签名将被移除，其余内容保持不变。';
  }

  @override
  String get docRemovingSigBusy => '正在移除签名…';

  @override
  String get docRemoveSigFailedPrefix => '无法移除签名';

  @override
  String get docUndoPageChanged => '页面已变更，无法撤销此操作。';

  @override
  String get docEditUndone => '已撤销编辑';

  @override
  String docUndoFailed(String error) {
    return '撤销失败：$error';
  }

  @override
  String get docApplyingEraserBusy => '正在应用橡皮擦…';

  @override
  String get docApplyEraserFailedPrefix => '无法应用橡皮擦';

  @override
  String get docPageErased => '已应用擦除';

  @override
  String get docScanningFingersBusy => '正在扫描边缘手指…';

  @override
  String docFingerRemovedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已去除 $count 处手指',
    );
    return '$_temp0';
  }

  @override
  String get docKeptPageAsWas => '已保留原页面';

  @override
  String get docRemovingFingersBusy => '正在去除手指…';

  @override
  String get docRemoveFingersFailedPrefix => '无法去除手指';

  @override
  String get docRemovingInkBusy => '正在去除手写…';

  @override
  String get docNoColoredInk => '此页未检测到彩色笔迹';

  @override
  String get docNoDarkInk => '此页未检测到深色笔迹';

  @override
  String get docInkRemoved => '已去除手写';

  @override
  String get docRemoveInkFailedPrefix => '无法去除手写';

  @override
  String docRemoveInkFailed(String error) {
    return '去除手写失败：$error';
  }

  @override
  String get inkSheetBrushTitle => '手动涂抹擦除';

  @override
  String get inkSheetBrushDesc => '仅清除画笔覆盖的手写字迹，保留印刷文字。';

  @override
  String get inkSheetColorTitle => '自动去彩色笔迹';

  @override
  String get inkSheetColorDesc => '自动移除整页的蓝、红、绿、紫等彩色笔迹。';

  @override
  String get inkSheetDarkTitle => '自动去全部深色字迹';

  @override
  String get inkSheetDarkDesc => '清除整页包括印刷在内的所有深色笔迹，仅适合笔记本。';

  @override
  String get shareSaveToGallery => '保存到相册';

  @override
  String shareSavedFile(String name) {
    return '已保存 $name';
  }

  @override
  String shareSaveFailed(String error) {
    return '保存文件失败（$error），请改用“分享”。';
  }

  @override
  String shareFileFailed(String error) {
    return '分享文件失败（$error）。';
  }

  @override
  String get sharePdfLabel => 'PDF';

  @override
  String get sharePdfPrepareRetry => '无法准备 PDF，请重试。';

  @override
  String get shareImagesLabel => '图片';

  @override
  String get sharePhotoPermission => '请允许访问相册以保存页面。';

  @override
  String shareSavedToGallery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已保存 $count 页到相册',
      one: '已保存到相册',
    );
    return '$_temp0';
  }

  @override
  String shareGalleryFailed(String error) {
    return '保存到相册失败：$error';
  }

  @override
  String sharePicturesFailed(String error) {
    return '分享图片失败（$error）。';
  }

  @override
  String sharePrepareImagesFailed(String error) {
    return '无法准备图片：$error';
  }

  @override
  String get shareWordDoc => 'Word 文档';

  @override
  String get shareWordPictures => 'Word 文档（图片版）';

  @override
  String get shareExcelTable => 'Excel 表格';

  @override
  String get shareTextFile => '文本文件';

  @override
  String shareReadingPage(int page, int total) {
    return '正在识别第 $page/$total 页…';
  }

  @override
  String shareExportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String get shareConvertToHeader => '转换为';

  @override
  String get shareWordEditableRow => 'Word，可编辑文本（.docx）';

  @override
  String get shareWordPicturesRow => 'Word，页面图片（.docx）';

  @override
  String get shareExcelRow => 'Excel 表格（.xlsx），测试版';

  @override
  String get shareTextRow => '文本文件（.txt）';

  @override
  String get ocrLangLatin => '英文 / 拉丁文';

  @override
  String ocrJoinPageHeader(int number) {
    return '— 第 $number 页 —';
  }

  @override
  String get ocrTitle => '识别文本';

  @override
  String get ocrRescanTooltip => '重新识别文字';

  @override
  String get ocrDiscardTitle => '放弃您的编辑？';

  @override
  String get ocrDiscardBody => '重新识别将覆盖您在此页面编辑的内容。';

  @override
  String get ocrScanAgain => '重新识别';

  @override
  String ocrFailed(String error) {
    return '文字识别失败。$error';
  }

  @override
  String get ocrSaveFailed => '无法保存文本，请重试。';

  @override
  String get ocrTextCopied => '文本已复制';

  @override
  String get ocrNoTextToShare => '没有可分享的文本';

  @override
  String get ocrShareFailed => '无法分享文本';

  @override
  String get ocrShareTextButton => '分享文本';

  @override
  String get ocrReadingText => '正在识别文字…';

  @override
  String get ocrReadingDeviceNote => '本地设备识别，不会上传任何内容。';

  @override
  String get ocrReadingSemantics => '正在识别文字';

  @override
  String get ocrCouldNotRead => '无法识别文字';

  @override
  String get ocrNoTextFound => '未识别到文字';

  @override
  String get ocrNoTextHint =>
      '请尝试黑白滤镜，或拍摄更清晰、光线更好的页面。若是中文页面，请在上方切换识别语言。不支持手写识别。';

  @override
  String ocrStats(int words, int chars) {
    return '$words 词 · $chars 字符 · 点击编辑';
  }

  @override
  String get pageManagerTitle => '管理页面';

  @override
  String get pageManagerHint => '点击选择页面，然后拆分或删除。';

  @override
  String get pageManagerSplitToNew => '拆分新文档';

  @override
  String get pageManagerSplitFailed => '拆分失败';

  @override
  String get pageManagerDeleteFailed => '删除失败';

  @override
  String pageManagerDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 页？',
    );
    return '$_temp0';
  }

  @override
  String get pageManagerCannotUndo => '此操作无法撤销。';

  @override
  String get pageReorderTitle => '调整页序';

  @override
  String get pageReorderHint => '长按并拖动页面以调整顺序。';

  @override
  String pageReorderSaveFailed(String error) {
    return '无法保存顺序：$error';
  }

  @override
  String get pageReorderDiscardMsg => '新的页面顺序将不会保存。';

  @override
  String get idCardScreenTitle => '证件与护照';

  @override
  String get idCardScreenIntro => '扫描正反面并按真实尺寸排版到同一张 A4 页面，随时打印或发送 PDF。';

  @override
  String get idTemplateIdCard => '身份证';

  @override
  String get idTemplateDrivers => '驾驶证';

  @override
  String get idTemplatePassport => '护照';

  @override
  String get idTemplateBankCard => '银行卡';

  @override
  String get idTemplateBusinessCard => '名片';

  @override
  String get idSideFront => '正面';

  @override
  String get idSideBack => '背面';

  @override
  String get idSidePhotoPage => '资料页';

  @override
  String idHintOneSide(int width, int height) {
    return '$width × $height 毫米 · 单面';
  }

  @override
  String idHintTwoSides(int width, int height) {
    return '$width × $height 毫米 · 正反面';
  }

  @override
  String get idCropAutoFailed => '未能自动裁剪，请点击图片手动调整四角。';

  @override
  String idOnlyOneSideCaptured(int count) {
    return '仅拍摄了 $count 面，请在下方扫描另一面。';
  }

  @override
  String idOpenGalleryFailed(String error) {
    return '无法打开相册：$error';
  }

  @override
  String get idEdgesNotFound => '未能识别卡片边缘，请点击图片调整裁剪。';

  @override
  String idCropSideFailed(String error) {
    return '裁剪失败：$error';
  }

  @override
  String idRotateFailed(String error) {
    return '旋转失败：$error';
  }

  @override
  String idCreatePageFailed(String error) {
    return '无法生成页面：$error';
  }

  @override
  String idCroppingSide(String side) {
    return '正在裁剪$side…';
  }

  @override
  String get idBuildingPage => '正在生成页面…';

  @override
  String get idDiscardMessage => '已拍摄的证件正反面将被丢弃。';

  @override
  String get idScanBothSides => '一次连拍正反面';

  @override
  String get idEnhanceColors => '增强色彩';

  @override
  String get idEnhanceColorsDesc => '去除阴影和反光';

  @override
  String get idPreviewLabel => 'PDF 页面预览';

  @override
  String get idCreatePdf => '生成 PDF';

  @override
  String idCaptureMoreSides(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还需拍摄 $count 面',
    );
    return '$_temp0';
  }

  @override
  String get idPlaceCardPlaceholder => '请将证件平放在深色背景上';

  @override
  String get idTapToCrop => '点击裁剪';

  @override
  String get idTurnUpsideDown => '旋转 180°';

  @override
  String get watermarkTitle => '防盗用水印';

  @override
  String get watermarkSubtitleOn => '已盖印到每张证件';

  @override
  String get watermarkSubtitleOff => '防止证件复印件被他人冒用';

  @override
  String watermarkEditSemantics(String text) {
    return '编辑水印文字：$text';
  }

  @override
  String get watermarkSheetTitle => '水印文字';

  @override
  String get watermarkSheetDesc => '写明此复印件的用途和对象，可大幅降低被冒用的风险。';

  @override
  String get watermarkFieldLabel => '水印内容（仅限英文字母）';

  @override
  String get watermarkAddDate => '添加今日日期';

  @override
  String get watermarkApply => '应用水印';

  @override
  String get sigDrawTitle => '手写签名';

  @override
  String get sigDrawHint => '请用手指或触控笔在框内签名。只需一次，将保存在本机供所有页面使用。';

  @override
  String get sigDrawingAreaSemantics => '签名绘制区域';

  @override
  String get sigSignHere => '×  在此签名';

  @override
  String get sigInkLabel => '墨色';

  @override
  String sigInkColorSemantics(String color) {
    return '$color墨水';
  }

  @override
  String get sigInkBlack => '黑色';

  @override
  String get sigInkBlue => '蓝色';

  @override
  String get sigInkRed => '红色';

  @override
  String get sigUndoStrokeTooltip => '撤销上一笔';

  @override
  String get sigSaveButton => '保存签名';

  @override
  String get sigDrawFirstSnack => '请先完成签名绘制。';

  @override
  String sigSaveFailed(String error) {
    return '保存签名失败：$error';
  }

  @override
  String get sigDiscardDrawMsg => '您绘制的签名将不会保存。';

  @override
  String get sigMaxLimitSnack => '最多可保存 6 个签名，请先删除一个。';

  @override
  String get sigDeleteTitle => '删除此签名？';

  @override
  String get sigDeleteBody => '该签名将从此设备及当前页面移除，已保存签署的页面不受影响。';

  @override
  String get sigPageTitle => '签名';

  @override
  String sigPageTitleCount(int count) {
    return '签名（$count）';
  }

  @override
  String get sigDiscardPlacedMsg => '已放置的签名将不会被添加。';

  @override
  String get sigStraighten => '摆正';

  @override
  String get sigHintTapToEdit => '点击签名进行调整';

  @override
  String get sigHintDragResize => '拖动移动 · 双指或拖动角点缩放';

  @override
  String get sigSizeLabel => '大小';

  @override
  String sigSizeSemantics(int percent) {
    return '签名大小占页面宽度的 $percent%';
  }

  @override
  String get sigDeleteFromPageSemantics => '从页面删除此签名';

  @override
  String get sigResizeRotateSemantics => '调整大小和旋转签名';

  @override
  String get sigDrawNewSemantics => '绘制新签名';

  @override
  String get sigSavedSemantics => '已保存的签名';

  @override
  String get sigDeleteTooltip => '删除签名';

  @override
  String serviceDefaultScanTitle(String timestamp) {
    return '扫描 $timestamp';
  }

  @override
  String serviceDefaultMergedTitle(String timestamp) {
    return '合并 $timestamp';
  }

  @override
  String serviceDefaultSplitTitle(String title) {
    return '$title（拆分）';
  }

  @override
  String get serviceStillProcessing => '页面仍在增强中，请稍后再试。';

  @override
  String get serviceDocNotFound => '此文档已不存在。';

  @override
  String get servicePhotosUnreadable => '无法读取这些照片。';

  @override
  String get serviceNothingToAdd => '没有可添加到文档的内容。';

  @override
  String get serviceNoOriginalsToFilter => '此文档没有可用于重新滤镜的原图。';

  @override
  String get serviceNoOriginalToRestore => '此页没有可恢复的原图。';

  @override
  String get serviceNoPagesCaptured => '未拍摄任何页面。';

  @override
  String get serviceNeedAtLeastOnePage => '文档至少需要保留一页。';

  @override
  String get serviceNothingToMerge => '没有可合并的内容。';

  @override
  String get serviceSplitSelectionInvalid => '请选择部分（而非全部）页面进行拆分。';

  @override
  String get serviceDeleteWholeDocInstead => '请直接删除整个文档。';

  @override
  String get serviceBackupUnavailable => '备份已失效。';

  @override
  String get exportNoTextWord => '未识别到文字。请尝试黑白滤镜，或改用“Word（页面图片）”。';

  @override
  String get exportNoTextExcel => '这些页面未识别到表格或文字。';

  @override
  String get exportNoTextPlain => '未识别到文字。';

  @override
  String exportExcelSheetName(int number) {
    return '第$number页';
  }

  @override
  String get importFileNoData => '此文件没有数据。';

  @override
  String get importEnhancingImage => '正在增强图像…';

  @override
  String importOldOfficeUnsupported(String ext, String newExt) {
    return '暂不支持旧版 .$ext 文件，请先在对应应用中另存为 .$newExt。';
  }

  @override
  String importUnsupportedExt(String ext) {
    return '暂不支持 .$ext 文件。';
  }

  @override
  String get importFileEmpty => '此文件为空。';

  @override
  String get importConvertingPdf => '正在转换为 PDF…';

  @override
  String get importPdfNoPages => '此 PDF 没有页面。';

  @override
  String importPdfTooManyPages(int count, int max) {
    return '此 PDF 共 $count 页，超过上限 $max 页，请先拆分为更小的文件。';
  }

  @override
  String importReadingPdfPage(int current, int total) {
    return '正在读取第 $current/$total 页…';
  }

  @override
  String importPdfPageFailed(int number) {
    return '无法读取 PDF 第 $number 页。';
  }

  @override
  String incomingOldOffice(String name, String ext, String newExt) {
    return '“$name”是旧版 .$ext 文件，请另存为 .$newExt 后再打开。';
  }

  @override
  String incomingUnsupportedType(String name, String appName) {
    return '$appName 无法打开“$name”这种文件类型。';
  }

  @override
  String get officeEmptySlide => '（此幻灯片无文字）';

  @override
  String officePartOfTotal(String name, int part, int total) {
    return '$name（第 $part/$total 部分）';
  }

  @override
  String officeRowsTruncated(int max) {
    return '… 第 $max 行之后未显示';
  }

  @override
  String officeDefaultSheetName(int number) {
    return '工作表 $number';
  }

  @override
  String get officeFileTooLarge => '此文件过大，无法在设备上转换。';

  @override
  String get officePartDamaged => '文件的部分内容已损坏或过大，无法读取。';

  @override
  String officePackageEmpty(String kind) {
    return '此 $kind 文件为空或已损坏。';
  }

  @override
  String officePasswordProtected(String kind) {
    return '此 $kind 文件已加密或为旧格式。请移除密码或另存为新格式后重试。';
  }

  @override
  String officeInvalidFile(String kind) {
    return '这不是有效的 $kind 文件。';
  }

  @override
  String officeDamagedFile(String kind) {
    return '此 $kind 文件已损坏，无法读取。';
  }

  @override
  String get officeNoSlides => '此演示文稿中未找到幻灯片。';

  @override
  String officeTooManySlides(int count, int max) {
    return '此演示文稿共 $count 页，超过上限 $max 页。';
  }

  @override
  String get officeNoSlideText => '未在幻灯片中找到文字，可能仅包含图片。';

  @override
  String get officeInvalidExcel => '这不是有效的 Excel 文件。';

  @override
  String get officeNoWorkbookData => '此工作簿中没有数据。';

  @override
  String privacyTitle(String appName) {
    return '$appName 隐私政策';
  }

  @override
  String privacyIntro(String appName) {
    return '$appName（“本应用”）是一款完全在您设备上运行的文档扫描应用，由马来西亚个人开发者 Neoh Kai Zhi（“我们”）发布。简言之：无账号、无广告、无分析、无追踪，也没有任何接收您文档的服务器。';
  }

  @override
  String get privacyS1Title => '保留在您设备上的数据';

  @override
  String privacyS1L1(String appName) {
    return '$appName 在您手机的私有应用存储空间中保存以下内容：';
  }

  @override
  String get privacyS1L2 => '• 您扫描或导入的照片和页面，包括证件、合同等任意内容。';

  @override
  String get privacyS1L3 => '• 从页面识别出的文本（OCR）以及据此建立的搜索索引。';

  @override
  String get privacyS1L4 => '• 您绘制的签名。';

  @override
  String get privacyS1L5 => '• 文档标题、收藏状态以及主题、相机选项、排序方式等设置。';

  @override
  String get privacyS1L6 =>
      '• 您接受条款与政策的版本及时间、年满 13 岁的确认（仅记录“是”，绝不记录年龄或出生日期）以及是否完成介绍。';

  @override
  String get privacyS1L7 => '我们无法查看、接收或恢复上述任何内容。';

  @override
  String get privacyS2Title => '应用权限';

  @override
  String get privacyS2L1 => '• **相机：** 仅用于扫描文档，不录制音频。';

  @override
  String get privacyS2L2 =>
      '• **照片与文件：** 仅在您导入照片/文件或主动保存到相册时使用。在 Android 9 及更早版本上，仅在“保存到相册”时请求写入权限。';

  @override
  String get privacyS2L3 => '本应用不会访问您的位置、通讯录或麦克风。';

  @override
  String get privacyS3Title => '无账号、广告、分析或追踪';

  @override
  String privacyS3L1(String appName) {
    return '$appName 没有账号或登录系统，不展示广告，不包含任何广告、分析、崩溃上报或归因组件，也不会构建用户画像或跨应用追踪。';
  }

  @override
  String get privacyS4Title => '第三方组件';

  @override
  String privacyS4L1(String appName) {
    return '• **Google ML Kit 文字识别** 使用内置模型在本地识别文字。$appName 不会向 Google 或任何第三方发送您的图片或识别文本。';
  }

  @override
  String get privacyS4L2 =>
      '• **诊断信息：** Google 文档说明 ML Kit SDK 可能通过 HTTPS 发送设备型号、系统版本、应用包名、性能指标及非个人识别的安装标识符。这些不包含您的文档内容。';

  @override
  String privacyS4L3(String appName) {
    return '• **Android：** $appName 正式版不请求网络权限，因此无法发送上述诊断流量。';
  }

  @override
  String get privacyS4L4 =>
      '• **iPhone 与 iPad：** 操作系统不允许应用关闭网络访问，因此 ML Kit 可能发送上述诊断信息。详情请参阅 developers.google.com/ml-kit/ios-data-disclosure 和 developers.google.com/ml-kit/android-data-disclosure。';

  @override
  String get privacyS4L5 => '我们不会收到上述任何信息。';

  @override
  String get privacyS5Title => '主屏幕小组件';

  @override
  String get privacyS5L1 =>
      '小组件会显示文档总数、收藏数和上次扫描日期。“最近扫描”小组件还会在主屏幕显示最新文档的标题和页数，旁人可能看到。若标题涉及隐私，请重命名文档或勿添加该小组件。';

  @override
  String privacyS5L2(String appName) {
    return '小组件数据仅保留在您的设备上，仅在 $appName 与其自身小组件之间共享。';
  }

  @override
  String get privacyS6Title => '分享与导出';

  @override
  String privacyS6L1(String appName) {
    return '除非您主动导出或分享，否则任何内容都不会离开您的设备。分享时文件将交给您在系统分享面板中选择的应用，并适用该应用的隐私政策，$appName 无法得知去向。';
  }

  @override
  String get privacyS6L2 => '点击应用内的邮件按钮仅会打开您的邮件应用并预填联系邮箱，在您亲自发送前不会发出任何内容。';

  @override
  String get privacyS7Title => '备份、保留与删除';

  @override
  String get privacyS7L1 =>
      '• 文档将保留至您主动删除或卸载应用。删除文档后会移除其文件；为支持“撤销”，临时目录中可能保留数小时并随后自动清理。';

  @override
  String get privacyS7L2 => '• 卸载本应用将删除其存储的所有数据。';

  @override
  String get privacyS7L3 =>
      '• 本应用数据已排除在 Android 和 iOS 的云端及设备备份之外。若丢失、重置、更换手机或卸载应用，扫描件无法恢复。请及时导出重要副本。';

  @override
  String get privacyS7L4 => '• 在“设置”中点击“删除我的所有数据”将立即清除所有文档、签名、设置及条款同意记录，且无法撤销。';

  @override
  String get privacyS7L5 => '• 由于我们不在任何服务器上存储您的数据，您可直接在应用内自行访问、修改或删除所有数据。';

  @override
  String get privacyS8Title => '安全性';

  @override
  String privacyS8L1(String appName) {
    return '您的文档保存在应用的私有存储空间中，受手机操作系统、锁屏及设备加密保护。$appName 不额外添加自建加密层。';
  }

  @override
  String get privacyS8L2 => '证件等文件较为敏感，请开启锁屏并谨慎分享导出副本。没有任何存储方式绝对安全，我们无法保证绝对安全。';

  @override
  String get privacyS9Title => '儿童隐私';

  @override
  String privacyS9L1(String appName) {
    return '$appName 不面向 13 岁以下儿童，我们也不会刻意收集任何人的个人信息。年满 13 周岁的确认属用户自行声明，本应用仅记录“是”，不收集年龄或出生日期。';
  }

  @override
  String get privacyS10Title => '本政策的变更';

  @override
  String get privacyS10L1 =>
      '若应用行为发生影响本政策的变更（例如新增上传数据的功能），我们将于发布前更新本政策及“最后更新”日期；如有重大变更，将要求您重新同意。';

  @override
  String get privacyS11Title => '联系方式';

  @override
  String get privacyS11L1 => '如您对本隐私政策有任何疑问，请联系我们：';

  @override
  String get privacyS11L2 => '• **发布者：** Neoh Kai Zhi（个人开发者）';

  @override
  String privacyS11L3(String email) {
    return '• **邮箱：** $email';
  }

  @override
  String get privacyS11L4 => '请勿通过邮件发送扫描件或其他个人敏感信息。';

  @override
  String termsTitle(String appName) {
    return '$appName 服务条款';
  }

  @override
  String termsIntro(String appName) {
    return '欢迎使用 $appName。$appName 由马来西亚个人开发者 Neoh Kai Zhi（“我们”）发布。使用前请仔细阅读本服务条款（“条款”）。下载、访问或使用 $appName 即表示您已阅读并理解本条款。如不同意，请勿使用本应用。';
  }

  @override
  String get termsS1Title => '关于本应用';

  @override
  String termsS1L1(String appName) {
    return '$appName 是一款完全在设备端运行的文档扫描应用，支持边缘检测、矫正增强、文字识别、签名及导出 PDF 等功能，无账号、无云服务，由个人开发者 Neoh Kai Zhi 发布。';
  }

  @override
  String get termsS2Title => '使用资格';

  @override
  String termsS2L1(String appName) {
    return '您须年满 13 周岁方可使用 $appName。该确认由您自行声明且不作核验，应用仅记录“是”，不保存年龄或出生日期。';
  }

  @override
  String get termsS3Title => '您的内容';

  @override
  String termsS3L1(String appName) {
    return '您拥有自己文档的全部权利。$appName 不会上传文档，我们不会获取副本，也不主张任何权利。您须对所扫描、存储和分享的内容自行负责。';
  }

  @override
  String get termsS4Title => '合理使用';

  @override
  String termsS4L1(String appName) {
    return '您同意不将 $appName 用于以下行为：';
  }

  @override
  String get termsS4L2 => '• 扫描、复制或篡改无权复制的文件，或伪造证件、证书及官方记录。';

  @override
  String get termsS4L3 => '• 侵犯他人的著作权、隐私权或其他合法权益。';

  @override
  String get termsS4L4 => '• 违反任何适用的法律法规。';

  @override
  String get termsS4L5 => '证件模式仅适用于制作您有权制作的复印件。分享证件副本时，建议添加水印并仅发送给必要对象。';

  @override
  String get termsS5Title => '您对数据的责任';

  @override
  String termsS5L1(String appName) {
    return '$appName 仅在设备端保存文档且排除在备份之外（详见隐私政策）。如丢失、重置、更换手机或卸载应用，数据将无法恢复，请自行导出备份。';
  }

  @override
  String get termsS5L2 => '您也应负责妥善保护自己的设备（例如设置锁屏密码）。';

  @override
  String get termsS6Title => '扫描与文字识别准确性';

  @override
  String get termsS6L1 =>
      '边缘检测、图像增强与文字识别均为自动处理，可能存在误差。用于法律、财务或医疗等重要场合前，请务必人工核对。';

  @override
  String termsS6L2(String appName) {
    return '扫描件是否被视作有效副本由接收机构决定，而非 $appName。';
  }

  @override
  String get termsS7Title => '许可与所有权';

  @override
  String termsS7L1(String appName) {
    return '您可在个人或商业用途范围内安装并使用 $appName。除适用法律允许外，不得复制、转售、再分发本应用或移除版权声明。';
  }

  @override
  String termsS7L2(String appName) {
    return '$appName 包含第三方开源组件，其各自许可协议可在“设置 > 开源许可”中查看。';
  }

  @override
  String get termsS8Title => '免责声明';

  @override
  String termsS8L1(String appName) {
    return '在适用法律允许的最大范围内，$appName 按**“现状”**和**“可用”**基础提供。';
  }

  @override
  String get termsS8L2 => '我们不保证：';

  @override
  String get termsS8L3 => '• 本应用能满足您的特定需求。';

  @override
  String get termsS8L4 => '• 本应用始终可用、不中断、绝对安全或无错误。';

  @override
  String get termsS8L5 => '• 扫描、增强、导出或文字识别结果始终完整、准确或适用于特定用途。';

  @override
  String get termsS9Title => '责任限制';

  @override
  String termsS9L1(String appName) {
    return '在适用法律允许的最大范围内，我们不对因使用或无法使用本应用而产生的任何损失或损害承担责任。';
  }

  @override
  String get termsS9L2 => '在法律允许范围内，这包括但不限于以下原因造成的后果：';

  @override
  String get termsS9L3 => '• 因设备丢失、重置或更换导致的文档丢失或无法恢复。';

  @override
  String get termsS9L4 => '• 依赖不准确或不完整的扫描件或识别文本。';

  @override
  String get termsS9L5 => '• 将文档分享给其他应用或他人。';

  @override
  String get termsS9L6 => '• 超出我们控制范围的设备、系统或存储问题。';

  @override
  String get termsS9L7 => '本条款无意排除或限制任何依法不得排除或限制的责任或法定权利。';

  @override
  String get termsS10Title => '应用变更与停止服务';

  @override
  String termsS10L1(String appName) {
    return '我们可随时修改、更新、暂停、限制或停止 $appName 的任何功能，无义务永久维护特定功能。';
  }

  @override
  String get termsS11Title => '条款变更';

  @override
  String get termsS11L1 => '我们可能不时更新本条款。更新后将在应用内展示并修订“最后更新”日期。';

  @override
  String get termsS11L2 => '若条款有重大变更，应用将在您继续使用前请求重新同意，并记录所接受的版本。';

  @override
  String termsS11L3(String appName) {
    return '在适用法律允许范围内，更新后继续使用 $appName 即受新版条款约束。';
  }

  @override
  String get termsS12Title => '适用法律';

  @override
  String get termsS12L2 =>
      '本条款及隐私政策的译文仅为方便阅读而提供。若译文与英文版本不一致，以英文版本为准，但您居住地法律另有规定的除外。';

  @override
  String get termsS12L1 =>
      '本条款受马来西亚法律管辖，但您所在国家/地区的强制性消费者保护法律优先适用并赋予您额外权利的情况除外。';

  @override
  String get termsS13Title => '联系方式';

  @override
  String termsS13L1(String appName) {
    return '如您对本服务条款或 $appName 有任何疑问或反馈，请联系我们：';
  }

  @override
  String get termsS13L2 => '• **发布者：** Neoh Kai Zhi（个人开发者）';

  @override
  String termsS13L3(String email) {
    return '• **邮箱：** $email';
  }

  @override
  String get commonOk => '确定';

  @override
  String errorWidgetDebug(String detail) {
    return '此部分屏幕无法显示。\n\n$detail';
  }

  @override
  String get errorWidgetRelease => '此部分屏幕无法显示，请返回重试。';

  @override
  String errorWithReason(String prefix, String reason) {
    return '$prefix：$reason';
  }

  @override
  String docMetaSubtitle(String pages, String filter, String date) {
    return '$pages，$filter，$date';
  }

  @override
  String idDefaultDocTitle(String template, String date, String time) {
    return '$template $date $time';
  }

  @override
  String aboutDevTapCountdown(int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '再点击 $remaining 次即可切换开发者选项。',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsResetSnack => '已重置选项';

  @override
  String get devTurnOffSubtitle => '关闭后将重置所有选项。';

  @override
  String get devSectionDetection => '边缘检测';

  @override
  String get devLearnedModelTitle => '机器学习页面模型';

  @override
  String get devLearnedModelSubtitle => '优先识别页面，传统检测器作为后备。';

  @override
  String get devModelThreads => '模型线程数';

  @override
  String get devLiveModelTitle => '实时预览启用模型';

  @override
  String get devLiveModelSubtitle => '相机实时边框使用同一模型。';

  @override
  String get devWorkersTitle => '并发工作线程';

  @override
  String devWorkersAutoHint(int count) {
    return '自动 = $count';
  }

  @override
  String get devNativeCodecTitle => '原生图像编解码';

  @override
  String get devNativeCodecSubtitle => '由系统解码与编码照片（Android）。';

  @override
  String get devNativeWarpTitle => '原生页面透视裁剪';

  @override
  String get devNativeWarpSubtitle => '由系统直接从原图裁出页面。';

  @override
  String get devTimingTitle => '耗时摘要';

  @override
  String get devTimingSubtitle => '导入完成后显示各阶段耗时。';

  @override
  String get devDetectorBenchmarkTitle => '检测器基准测试';

  @override
  String get devDetectorBenchmarkSubtitle => '标注照片并测量各检测器';

  @override
  String get devModelSpeedTitle => '模型速度';

  @override
  String get devCheckingModel => '正在检查模型文件…';

  @override
  String get devNoModelFile => '无模型文件';

  @override
  String devModelFileSize(String mb) {
    return '模型文件 · $mb MB';
  }

  @override
  String get devModelFileUnreadable => '模型文件无法读取';

  @override
  String get devReloadModelTitle => '重新加载模型';

  @override
  String get devReloadModelSubtitle => '立即加载最新内置或覆盖模型';

  @override
  String get devLoadingModel => '正在加载模型…';

  @override
  String get devMeasuring => '正在测试速度…';

  @override
  String get devModelOpenFailed => '无法打开模型（缺失、损坏或此设备不支持）。';

  @override
  String devMeasureFailed(String error) {
    return '测试失败：$error';
  }

  @override
  String incomingTooManyFiles(int count) {
    return '仅打开了前 $count 个文件。';
  }

  @override
  String incomingNotSharedAsFile(String name) {
    return '“$name”不是以文件形式分享的，无法打开。';
  }

  @override
  String incomingFileTooLarge(String name) {
    return '“$name”超过 100 MB。';
  }

  @override
  String incomingShareTooLarge(String name) {
    return '“$name”将超出单次分享 300 MB 的上限。';
  }

  @override
  String incomingCouldNotRead(String name) {
    return '无法读取“$name”。';
  }

  @override
  String get incomingSharedTextFailed => '无法打开分享的文本。';

  @override
  String get incomingSharedTextName => '共享文本';

  @override
  String get errorNotEnoughSpace => '存储空间不足';

  @override
  String get errorNoAppToOpen => '未找到可打开此文件的应用';

  @override
  String get errorFileNotFound => '找不到该文件';

  @override
  String get errorPermissionDenied => '权限被拒绝';

  @override
  String get errorNoFilePicker => '无法打开系统文件选择器';

  @override
  String get defaultDocumentFileName => '文档';

  @override
  String get consentPointNoTrackingIos =>
      '无账户、广告或追踪。在 iOS 上，Google ML Kit 文字识别可能会向 Google 发送基础诊断信息（绝不包含您的文档）。';

  @override
  String get pageManagerDeleteUndoNote => '所选页面将从此文档中移除。完成后可立即撤销。';

  @override
  String get commonSelect => '选择';

  @override
  String get commonCancelling => '正在取消…';

  @override
  String get homeImportCancelled => '已取消导入';

  @override
  String get cameraFlashOff => '闪光灯：关';

  @override
  String get cameraFlashAuto => '闪光灯：自动';

  @override
  String get cameraFlashOn => '闪光灯：开';

  @override
  String get cropCornerTopLeft => '左上角';

  @override
  String get cropCornerTopRight => '右上角';

  @override
  String get cropCornerBottomRight => '右下角';

  @override
  String get cropCornerBottomLeft => '左下角';

  @override
  String cropCornerSemantics(String corner, int x, int y) {
    return '$corner，距左侧 $x%，距顶部 $y%';
  }

  @override
  String get cropMoveLeft => '向左移动';

  @override
  String get cropMoveRight => '向右移动';

  @override
  String get cropMoveUp => '向上移动';

  @override
  String get cropMoveDown => '向下移动';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appTitle => 'Snappaper';

  @override
  String get commonCancel => '取消';

  @override
  String get commonDone => '完成';

  @override
  String get commonSave => '儲存';

  @override
  String get commonDelete => '刪除';

  @override
  String get commonUndo => '復原';

  @override
  String get commonRedo => '重做';

  @override
  String get commonReset => '重設';

  @override
  String get commonApply => '套用';

  @override
  String get commonClose => '關閉';

  @override
  String get commonClear => '清除';

  @override
  String get commonBack => '返回';

  @override
  String get commonNext => '下一步';

  @override
  String get commonSkip => '略過';

  @override
  String get commonTryAgain => '重試';

  @override
  String get commonMoreOptions => '更多選項';

  @override
  String get commonLoading => '載入中';

  @override
  String get commonWorking => '處理中…';

  @override
  String get commonSaving => '儲存中…';

  @override
  String get commonPreparing => '準備中…';

  @override
  String get commonApplying => '套用中…';

  @override
  String get commonEdit => '編輯';

  @override
  String get commonShare => '分享';

  @override
  String get commonCopy => '複製';

  @override
  String get commonRemove => '移除';

  @override
  String get commonNew => '新增';

  @override
  String get commonKeepEditing => '繼續編輯';

  @override
  String get commonDiscard => '捨棄';

  @override
  String get commonDiscardChangesTitle => '捨棄變更？';

  @override
  String get commonDiscardChangesMessage => '您的變更尚未套用。';

  @override
  String get commonDiscardUnsavedMessage => '您的變更尚未儲存。';

  @override
  String get commonCopiedToClipboard => '已複製到剪貼簿';

  @override
  String get commonSelectAll => '全選';

  @override
  String get commonDeselectAll => '取消全選';

  @override
  String commonSelectedCount(int count) {
    return '已選 $count 項';
  }

  @override
  String commonPageIndexOfTotal(int current, int total) {
    return '第 $current 頁，共 $total 頁';
  }

  @override
  String commonPageNumber(int number) {
    return '第 $number 頁';
  }

  @override
  String commonWasPageNumber(int number) {
    return '原第 $number 頁';
  }

  @override
  String commonActiveLabel(String label) {
    return '$label，已啟用';
  }

  @override
  String get commonPreviousPage => '上一頁';

  @override
  String get commonNextPage => '下一頁';

  @override
  String get commonCompare => '對比';

  @override
  String get commonCompareOriginal => '與原圖對比';

  @override
  String get commonReview => '預覽';

  @override
  String get commonAll => '全部';

  @override
  String get commonPages => '頁面';

  @override
  String commonOfTotal(int selected, int total) {
    return '$selected/$total';
  }

  @override
  String get commonScan => '掃描';

  @override
  String get commonGallery => '相簿';

  @override
  String get commonAuto => '自動';

  @override
  String get commonCrop => '裁切';

  @override
  String get commonFilter => '濾鏡';

  @override
  String get commonAdjust => '調整';

  @override
  String get commonRetake => '重拍';

  @override
  String get commonRotateLeft => '向左旋轉';

  @override
  String get commonRotateRight => '向右旋轉';

  @override
  String get commonRename => '重新命名';

  @override
  String get commonSearchHint => '搜尋標題和辨識文字';

  @override
  String get commonClearSearch => '清除搜尋';

  @override
  String get commonSaveToDevice => '儲存到裝置';

  @override
  String get commonSaveInProgress => '正在儲存中，請稍候。';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 頁',
    );
    return '$_temp0';
  }

  @override
  String resultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 筆結果',
    );
    return '$_temp0';
  }

  @override
  String dateToday(String time) {
    return '今天 $time';
  }

  @override
  String dateYesterday(String time) {
    return '昨天 $time';
  }

  @override
  String dateMonthDayTime(String date, String time) {
    return '$date $time';
  }

  @override
  String get errorSystem => '發生系統錯誤';

  @override
  String get errorFileIo => '無法讀寫該檔案';

  @override
  String get errorUnsupportedFormat => '不支援該檔案格式';

  @override
  String get errorOutOfMemory => '裝置記憶體不足';

  @override
  String get errorTimeout => '操作逾時';

  @override
  String get errorUnexpected => '未能完成此操作，請重試。';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsSectionAppearance => '外觀';

  @override
  String get settingsTheme => '主題';

  @override
  String get settingsThemeSystem => '系統';

  @override
  String get settingsThemeLight => '淺色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsLanguage => '語言';

  @override
  String settingsLanguageSystemSummary(String language) {
    return '跟隨系統（$language）';
  }

  @override
  String get languagePickerTitle => '語言';

  @override
  String get languageSystemDefault => '跟隨系統';

  @override
  String languageSystemSubtitle(String language) {
    return '與裝置一致（$language）';
  }

  @override
  String get languageNameEn => '英語';

  @override
  String get languageNameMs => '馬來語';

  @override
  String get languageNameTa => '坦米爾語';

  @override
  String get languageNameZhHans => '簡體中文';

  @override
  String get languageNameZhHant => '繁體中文';

  @override
  String get settingsSectionCamera => '相機';

  @override
  String get settingsAutoCapture => '自動拍攝';

  @override
  String get settingsCameraQuality => '相機畫質';

  @override
  String get settingsQualityFast => '流暢';

  @override
  String get settingsQualityHd => '高畫質';

  @override
  String get settingsQualityMax => '最高';

  @override
  String get settingsQualityFastName => '流暢（1080p）';

  @override
  String get settingsQualityHdName => '高畫質（4K）';

  @override
  String get settingsQualityMaxName => '最高畫質';

  @override
  String get settingsQualityFastDesc => '1080p。即時邊框最流暢，小字略為柔和。';

  @override
  String get settingsQualityHdDesc => '4K。整頁文字清晰且邊框流暢，推薦。';

  @override
  String get settingsQualityMaxDesc => '相機最高解析度。適合小字或遠距離頁面；部分手機邊框可能略頓。';

  @override
  String settingsQualityReducedNote(String chosen, String active) {
    return '$chosen 在此裝置上執行較慢，相機已切換為 $active。再次選擇 $chosen 可重試。';
  }

  @override
  String get settingsAutoAdjustQuality => '自動調整畫質';

  @override
  String get settingsAutoAdjustQualitySubtitle => '裝置卡頓時自動降低畫質';

  @override
  String get settingsSectionMore => '更多';

  @override
  String get settingsHomeWidgets => '主畫面小工具';

  @override
  String get settingsAbout => '關於';

  @override
  String get settingsDeveloperOptions => '開發者選項';

  @override
  String get settingsSectionYourData => '您的資料';

  @override
  String get settingsDeleteAllData => '刪除我的所有資料';

  @override
  String get settingsDeleteAllDataTitle => '刪除我的所有資料？';

  @override
  String get settingsDeleteAllDataMessage =>
      '這將移除此裝置上的所有文件、簽名和設定（包括條款與隱私權政策的同意紀錄）。此操作無法復原，且沒有備份。';

  @override
  String get settingsDeleteAllDataConfirm => '全部刪除';

  @override
  String get settingsDeletingAllData => '正在刪除所有資料…';

  @override
  String get settingsDeleteAllDataError => '部分資料未能刪除，請重試。';

  @override
  String get aboutTitle => '關於';

  @override
  String aboutVersion(String version, String build) {
    return '版本 $version+$build';
  }

  @override
  String get aboutVersionUnavailable => '版本無法取得';

  @override
  String get aboutTaglineTitle => '你的隨身掃描器';

  @override
  String get aboutTaglineBody => '紙張照片一鍵變成清晰平整的 PDF 頁面。';

  @override
  String get aboutSectionFeatures => '功能特色';

  @override
  String get aboutFeatureCropTitle => '自動裁切掃描';

  @override
  String get aboutFeatureCropDesc => '自動辨識邊緣並矯正，即使在疊放或陰影環境下。';

  @override
  String get aboutFeatureFiltersTitle => '影像淨化濾鏡';

  @override
  String get aboutFeatureFiltersDesc => '去陰影、黑白、灰階等多種模式。';

  @override
  String get aboutFeatureOcrTitle => '文字辨識';

  @override
  String get aboutFeatureOcrDesc => '辨識頁面文字並匯出至 Word。';

  @override
  String get aboutFeaturePdfTitle => 'PDF、簽名與分享';

  @override
  String get aboutFeaturePdfDesc => '合併頁面、加入簽名並輕鬆分享。';

  @override
  String get aboutSectionLegal => '法律資訊';

  @override
  String get aboutPrivacyPolicy => '隱私權政策';

  @override
  String get aboutTermsOfService => '服務條款';

  @override
  String get aboutReplayIntro => '重播介紹';

  @override
  String get aboutOpenSourceLicenses => '開源授權';

  @override
  String get aboutDevOffSnack => '已關閉開發者選項。';

  @override
  String get aboutDevOnSnack => '已開啟開發者選項，可在設定中查看。';

  @override
  String get aboutDevEnableTitle => '開啟開發者選項？';

  @override
  String get aboutDevEnableBody => '這些選項用於測試掃描器。變更設定可能導致掃描變慢或精準度下降。您可以隨時關閉。';

  @override
  String get aboutDevEnableConfirm => '開啟';

  @override
  String get consentSaveError => '無法儲存您的選擇，請重試。';

  @override
  String get consentTitleReconsent => '我們更新了條款';

  @override
  String get consentTitleFirst => '開始之前';

  @override
  String consentIntroReconsent(String appName) {
    return '請查閱更新後的文件以繼續使用 $appName。';
  }

  @override
  String consentIntroFirst(String appName) {
    return '$appName 僅在這部手機上掃描和儲存您的文件。這表示：';
  }

  @override
  String get consentPointLocal => '您的掃描檔僅儲存在此裝置上，不會上傳到任何地方。';

  @override
  String get consentPointNoTracking => '無帳號、無廣告、無分析、無追蹤。';

  @override
  String get consentPointNoBackup => '沒有雲端備份。請自行匯出或分享需要保留的副本。';

  @override
  String get consentAgreePrefix => '我同意';

  @override
  String get consentAgreeMiddle => '與';

  @override
  String get consentAgreeSuffix => '。';

  @override
  String get consentAgeConfirm => '我已年滿 13 歲。';

  @override
  String get consentContinue => '同意並繼續';

  @override
  String get consentDeclineNote => '如果您不同意，請關閉此應用程式。';

  @override
  String get onboardingSlide1Title => '數秒完成頁面掃描';

  @override
  String onboardingSlide1Body(String appName) {
    return '$appName 會自動辨識取景框中的頁面邊緣並為您拉直矯正。';
  }

  @override
  String get onboardingSlide2Title => '清晰最佳化，輕鬆分享';

  @override
  String get onboardingSlide2Body => '按需調整頁面、辨識文字、加入簽名，隨時匯出為 PDF。';

  @override
  String get onboardingSlide3Title => '掃描文件完全歸您掌控';

  @override
  String get onboardingSlide3Point1 => '掃描檔僅存於此裝置，本應用程式沒有伺服器可上傳。';

  @override
  String get onboardingSlide3Point2 => '僅在掃描時使用相機，僅在選取或儲存照片時存取相簿。';

  @override
  String get onboardingSlide3Point3 => '僅當您主動分享、匯出或儲存時，檔案才會離開本應用程式。';

  @override
  String get onboardingConsentAccepted => '您已同意服務條款與隱私權政策。';

  @override
  String onboardingConsentAcceptedAt(String date) {
    return '您已同意服務條款與隱私權政策（$date）。';
  }

  @override
  String get onboardingConsentNotAccepted => '您尚未同意目前版本的服務條款與隱私權政策。';

  @override
  String get onboardingGetStarted => '開始使用';

  @override
  String get onboardingSampleBadge => '範例';

  @override
  String get onboardingScanPreviewLabel => '範例：掃描器框選的頁面';

  @override
  String get onboardingLibraryPreviewLabel => '範例：含 PDF 和分享操作的檔案庫文件';

  @override
  String get onboardingSampleDocument => '範例文件';

  @override
  String legalLastUpdated(String date) {
    return '最後更新：$date';
  }

  @override
  String get legalCopyTooltip => '複製文字';

  @override
  String get legalEmailTooltip => '寄信給開發者';

  @override
  String legalNoEmailApp(String email) {
    return '找不到郵件應用程式，已複製地址：$email';
  }

  @override
  String get licensesTitle => '開源授權';

  @override
  String get licensesLoadError => '無法載入開源授權。';

  @override
  String get licensesOtherGroup => '其他';

  @override
  String get homeDocumentsTitle => '文件';

  @override
  String get homeNoDocsToSearch => '暫時沒有可搜尋的文件。';

  @override
  String get homeDocUnavailable => '該文件已無法使用。';

  @override
  String get homeNeedTwoToMerge => '至少需要兩份文件才能合併。';

  @override
  String get homeMergeDocuments => '合併文件';

  @override
  String get homeUpdateFavFailed => '無法更新收藏狀態';

  @override
  String get homeLoadError => '無法載入您的文件';

  @override
  String get homeCancelSelection => '取消選擇';

  @override
  String get homeSharePdfs => '分享 PDF';

  @override
  String get homeMergeTooltip => '合併為單一文件';

  @override
  String get homeListView => '清單檢視';

  @override
  String get homeGridView => '網格檢視';

  @override
  String get homeSortTooltip => '排序';

  @override
  String get homeSortByHeader => '排序方式';

  @override
  String get sortNewest => '最新優先';

  @override
  String get sortOldest => '最舊優先';

  @override
  String get sortNameAsc => '名稱（A–Z）';

  @override
  String get sortNameDesc => '名稱（Z–A）';

  @override
  String get sortMostPages => '頁數最多';

  @override
  String get sortFewestPages => '頁數最少';

  @override
  String homeFilterAll(int count) {
    return '全部（$count）';
  }

  @override
  String homeFilterFavorites(int count) {
    return '收藏（$count）';
  }

  @override
  String get homeFavAdd => '加入收藏';

  @override
  String get homeFavRemove => '取消收藏';

  @override
  String get homeBadgeText => '文字';

  @override
  String homeEnhancingBadge(int ready, int total) {
    return '增強中 $ready/$total';
  }

  @override
  String get homeFoundInText => '在辨識文字中找到';

  @override
  String get homeEmptyTitle => '掃描您的第一份文件';

  @override
  String get homeEmptySubtitle => '掃描頁面或匯入照片即可開始。';

  @override
  String get homeEmptyStartScan => '開始掃描';

  @override
  String get homeEmptyImportGallery => '從相簿匯入';

  @override
  String get homeNoFavoritesTitle => '尚無收藏';

  @override
  String get homeNoFavoritesBody => '點擊文件上的星號即可收藏到這裡。';

  @override
  String homeNoResultsFor(String query) {
    return '找不到「$query」的相關結果';
  }

  @override
  String get homeNoMatchesTitle => '無符合項目';

  @override
  String get homeOnlyFavoritesSearched => '僅在收藏文件中搜尋。';

  @override
  String get homeNoResultsBody => '請檢查拼寫或減少關鍵字。搜尋也會查找已辨識的文字內容。';

  @override
  String get homeSearchAllDocs => '搜尋全部文件';

  @override
  String get homeLoadingDocs => '正在載入文件';

  @override
  String homeDeleteDocTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '刪除 $count 份文件？',
      one: '刪除文件？',
    );
    return '$_temp0';
  }

  @override
  String homeDeleteDocMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '這些文件將從此裝置移除，您仍可立即復原。',
      one: '該文件將從此裝置移除，您仍可立即復原。',
    );
    return '$_temp0';
  }

  @override
  String homeDeletedSingleSnack(String title) {
    return '已刪除「$title」';
  }

  @override
  String homeDeletedMultiSnack(int count) {
    return '已刪除 $count 份文件';
  }

  @override
  String homeImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已匯入 $count 個檔案，可在檔案庫中查看。',
      one: '已匯入 1 個檔案。',
    );
    return '$_temp0';
  }

  @override
  String homeImportFailed(String error) {
    return '匯入失敗：$error';
  }

  @override
  String homeSaveScanFailed(String error) {
    return '無法儲存掃描檔：$error';
  }

  @override
  String homeOpeningPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在開啟 $count 張照片…',
    );
    return '$_temp0';
  }

  @override
  String homeOpenFilePickerFailed(String error) {
    return '無法開啟檔案選擇器：$error';
  }

  @override
  String get homeFileTypeUnsupported => '不支援該檔案類型。';

  @override
  String homeFileTypeAllowed(String extensions) {
    return '請選擇 .$extensions 檔案。';
  }

  @override
  String homeFileEmpty(String name) {
    return '「$name」是空檔案。';
  }

  @override
  String get homeFileTooLarge => '此檔案超過 100 MB。';

  @override
  String homeCouldNotReadFile(String error) {
    return '無法讀取該檔案：$error';
  }

  @override
  String homeImportingFile(String name) {
    return '正在匯入 $name…';
  }

  @override
  String homeBusySingleDoc(String title) {
    return '「$title」仍在增強中。';
  }

  @override
  String homeBusyMultiDocs(int count) {
    return '$count 份文件仍在增強中。';
  }

  @override
  String get homePreparingPdf => '正在準備 PDF…';

  @override
  String homePreparePdfFailed(String error) {
    return '無法準備 PDF（$error）。';
  }

  @override
  String get homeNoPdfToShare => '所選文件沒有可分享的 PDF。';

  @override
  String homeShareFailed(String error) {
    return '分享失敗（$error）。';
  }

  @override
  String homeMergeDialogTitle(int count) {
    return '合併 $count 份文件？';
  }

  @override
  String get homeMergeDialogBody =>
      '這些文件的頁面將依您的選擇順序合併為一份新文件與 PDF。「取代原文件」會刪除原文件（完成後可立即復原）。';

  @override
  String get homeMergeKeepOriginals => '保留原件';

  @override
  String get homeMergeReplaceOriginals => '取代原件';

  @override
  String get homeMergingOverlay => '正在合併文件…';

  @override
  String homeMergeFailed(String error) {
    return '合併失敗：$error';
  }

  @override
  String get toolSectionScan => '掃描';

  @override
  String get toolSectionImport => '匯入';

  @override
  String get toolSectionConvert => '轉換';

  @override
  String get toolSectionEdit => '編輯';

  @override
  String get toolSectionUtilities => '實用工具';

  @override
  String get toolScanDocument => '掃描文件';

  @override
  String get toolIdCard => '證件掃描';

  @override
  String get toolImportImages => '匯入圖片';

  @override
  String get toolImportFile => '匯入檔案';

  @override
  String get toolWordToPdf => 'Word 轉 PDF';

  @override
  String get toolPowerpointToPdf => 'PPT 轉 PDF';

  @override
  String get toolExcelToPdf => 'Excel 轉 PDF';

  @override
  String get toolTextToPdf => '文字轉 PDF';

  @override
  String get toolPdfToWord => 'PDF 轉 Word';

  @override
  String get toolPdfToExcel => 'PDF 轉 Excel';

  @override
  String get toolPdfToText => 'PDF 轉文字';

  @override
  String get toolPdfToImages => 'PDF 轉圖片';

  @override
  String get toolSearchDocuments => '搜尋文件';

  @override
  String get toolMergeDocuments => '合併文件';

  @override
  String get toolSign => '簽名';

  @override
  String get toolEraser => '橡皮擦';

  @override
  String get toolRemoveInk => '去手寫';

  @override
  String get toolRemoveFingers => '去手指';

  @override
  String get toolCrop => '裁切';

  @override
  String get toolFilter => '濾鏡';

  @override
  String get toolAdjust => '調整';

  @override
  String get toolEditText => '編輯文字';

  @override
  String get toolReorderPages => '調整頁序';

  @override
  String get toolManagePages => '管理頁面';

  @override
  String get toolRename => '重新命名';

  @override
  String get toolsMoreTools => '更多工具';

  @override
  String get toolsQuickTools => '快捷工具';

  @override
  String get toolsEditQuickTools => '編輯快捷工具';

  @override
  String get toolsPreviewHeader => '預覽';

  @override
  String toolsInQuickToolsHeader(int count, int max) {
    return '已加入快捷工具（$count/$max）';
  }

  @override
  String get toolsOnlyMoreShown => '僅顯示「更多工具」。';

  @override
  String get toolsAddToQuickTools => '加入快捷工具';

  @override
  String get toolsQuickToolsFullNote => '快捷工具已滿，請先移除一個。';

  @override
  String get toolsQuickToolsFullSnack => '快捷工具已滿，請先移除一個。';

  @override
  String toolsAddedToQuick(String label) {
    return '已將「$label」加入快捷工具';
  }

  @override
  String toolsRemovedFromQuick(String label) {
    return '已將「$label」從快捷工具移除';
  }

  @override
  String toolsAddTooltip(String label) {
    return '將 $label 加入快捷工具';
  }

  @override
  String toolsRemoveTooltip(String label) {
    return '從快捷工具移除 $label';
  }

  @override
  String get chooseDocEmpty => '尚無文件';

  @override
  String chooseDocEmptyMinPages(int minPages) {
    return '沒有達到 $minPages 頁的文件';
  }

  @override
  String get chooseDocNoMatch => '沒有符合的文件';

  @override
  String chooseDocMergePosition(int position) {
    return '合併順序 $position';
  }

  @override
  String chooseDocMergeAction(int count) {
    return '合併 $count 份文件';
  }

  @override
  String get chooseDocPickTwoOrMore => '請選擇至少兩份';

  @override
  String get chooseDocFromDevice => '從裝置選擇檔案';

  @override
  String get widgetsScreenTitle => '主畫面小工具';

  @override
  String get widgetQuickScan => '快速掃描';

  @override
  String get widgetLibrary => '檔案庫';

  @override
  String get widgetRecentScans => '最近掃描';

  @override
  String widgetPinFailed(String appName) {
    return '無法開啟新增提示。請長按主畫面，選擇「小工具」，然後選擇 $appName。';
  }

  @override
  String get widgetOnHomeScreen => '已加入主畫面';

  @override
  String get widgetAdded => '已加入';

  @override
  String get widgetConfirming => '確認中';

  @override
  String get widgetAddToHome => '加入主畫面';

  @override
  String widgetIosNote(String appName) {
    return '新增小工具：長按主畫面，點擊 +，然後選擇 $appName。';
  }

  @override
  String widgetAndroidNote(String appName) {
    return '新增小工具：長按主畫面，選擇「小工具」，然後選擇 $appName。';
  }

  @override
  String get cameraAutoCapture => '自動拍攝';

  @override
  String get cameraAutoOn => '自動拍攝已開啟';

  @override
  String get cameraAutoOff => '自動拍攝已關閉';

  @override
  String get cameraFlashTooltip => '閃光燈';

  @override
  String get cameraOptionsTooltip => '相機選項';

  @override
  String get cameraQualityMaxSubtitle => '最清晰，邊框較慢';

  @override
  String cameraReviewPagesSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '檢視已拍的 $count 頁',
    );
    return '$_temp0';
  }

  @override
  String get cameraFinishingPages => '正在處理頁面…';

  @override
  String get cameraTakePhoto => '拍照';

  @override
  String get cameraNoCameraFound => '未在此裝置上偵測到相機。';

  @override
  String cameraProblemDenied(String appName) {
    return '$appName 的相機權限已關閉。請在系統設定中允許後返回掃描。';
  }

  @override
  String get cameraProblemRestricted =>
      '此裝置的相機存取受限（例如螢幕使用時間或工作設定檔）。請聯絡裝置管理員開啟權限。';

  @override
  String cameraProblemOpenFailed(String detail) {
    return '無法開啟相機：$detail';
  }

  @override
  String get cameraOpenSettings => '開啟設定';

  @override
  String cameraOpenSettingsFailed(String appName) {
    return '無法開啟系統設定，請手動前往設定允許 $appName 存取相機。';
  }

  @override
  String get cameraSteppedDown1080 => '已切換至 1080p 以保持邊框流暢，可在相機選單變更。';

  @override
  String get cameraSteppedDown4k => '已切換至 HD（4K）以保持邊框流暢，可在相機選單變更。';

  @override
  String cameraCaptureFailed(String error) {
    return '拍照失敗：$error';
  }

  @override
  String get cameraDiscardTitle => '捨棄已拍頁面？';

  @override
  String cameraDiscardMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已拍攝的 $count 頁將遺失。',
      one: '已拍攝的頁面將遺失。',
    );
    return '$_temp0';
  }

  @override
  String get cameraKeepScanning => '繼續掃描';

  @override
  String cameraHintIdPlace(String side) {
    return '$side：請將證件放入框內';
  }

  @override
  String cameraHintIdUnclear(String side) {
    return '$side：邊緣不夠清晰，點擊拍攝';
  }

  @override
  String cameraHintIdHold(String side) {
    return '$side：請保持穩定…';
  }

  @override
  String cameraHintIdDetectedAuto(String side) {
    return '$side：已辨識證件，保持穩定自動拍攝';
  }

  @override
  String cameraHintIdDetectedManual(String side) {
    return '$side：已辨識證件，點擊拍攝';
  }

  @override
  String get cameraHintDetectorOff => '自動偵測已關閉：對準頁面後點擊快門';

  @override
  String get cameraHintNoEdges => '找不到頁面邊緣：請換用純色對比背景';

  @override
  String get cameraHintLooking => '正在尋找頁面…';

  @override
  String get cameraHintUnclear => '邊緣不夠清晰：點擊拍攝';

  @override
  String get cameraHintHoldSteady => '請保持穩定…';

  @override
  String get cameraHintFoundAuto => '已找到頁面：保持穩定自動拍攝';

  @override
  String get cameraHintFoundManual => '已找到頁面：點擊拍攝';

  @override
  String get shotReviewPageRemoved => '已移除該頁';

  @override
  String get shotReviewEmpty => '尚無頁面';

  @override
  String get shotReviewNotCropped => '未裁切';

  @override
  String shotReviewDeletePage(int number) {
    return '刪除第 $number 頁';
  }

  @override
  String get cropDiscardMessage => '您剛剛調整的裁切將不會套用。';

  @override
  String get cropLoadError => '無法載入該圖片進行裁切。';

  @override
  String get cropAutoDetect => '自動辨識';

  @override
  String get cropFullImage => '全圖';

  @override
  String get cropOutlineCheck => '請檢查邊框，拖曳四角對齊頁面邊緣。';

  @override
  String get cropOutlineNotFound => '未偵測到頁面，請拖曳四角對齊邊緣。';

  @override
  String get filterOriginal => '原圖';

  @override
  String get filterNoShadow => '去陰影';

  @override
  String get filterBwShort => '黑白';

  @override
  String get filterBw => '黑白';

  @override
  String get filterGrayscale => '灰階';

  @override
  String get filterCustom => '自訂';

  @override
  String get adjustBrightness => '亮度';

  @override
  String get adjustBrightnessDesc => '整體變亮或變暗。';

  @override
  String get adjustContrast => '對比度';

  @override
  String get adjustContrastDesc => '增強文字與紙張背景的反差。';

  @override
  String get adjustSharpness => '銳利度';

  @override
  String get adjustSharpnessDesc => '使文字與線條邊緣更銳利。';

  @override
  String get adjustShadows => '陰影';

  @override
  String get adjustShadowsDesc => '均勻消除頁面陰影與明暗不均。';

  @override
  String get adjustGlare => '反光';

  @override
  String get adjustGlareDesc => '還原被強光反射沖淡的文字。';

  @override
  String get adjustShowThrough => '透印消除';

  @override
  String get adjustShowThroughDesc => '隱藏薄紙背面透出的文字。';

  @override
  String adjustResetToolTooltip(String tool) {
    return '重設$tool';
  }

  @override
  String filterSignedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '所選的 $count 頁包含簽名，更換濾鏡將移除簽名。',
      one: '所選的 1 頁包含簽名，更換濾鏡將移除簽名。',
    );
    return '$_temp0';
  }

  @override
  String get pageSelectTitle => '選擇頁面';

  @override
  String get pageSelectApplyTitle => '套用到頁面';

  @override
  String get enhanceNotInChosen => '不在所選頁面中';

  @override
  String get enhancePagesToApply => '套用範圍';

  @override
  String enhanceOpenPageFailed(String error) {
    return '無法開啟此頁面：$error';
  }

  @override
  String get eraserClearTitle => '清除所有擦除？';

  @override
  String get eraserClearBody => '先前的所有擦除操作將被復原。';

  @override
  String get eraserClearAll => '全部清除';

  @override
  String get eraserLookingFingers => '正在偵測手指…';

  @override
  String eraserRemovedFingers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已移除 $count 處手指',
    );
    return '$_temp0';
  }

  @override
  String get eraserNoFingersBorders => '頁面邊緣未偵測到手指';

  @override
  String get eraserNoFingersDetected => '未偵測到邊緣手指';

  @override
  String eraserRemoveFingersFailed(String error) {
    return '去除手指失敗：$error';
  }

  @override
  String get eraserRemovingPen => '正在去除筆跡…';

  @override
  String get eraserNoPenUnderBrush => '畫筆區域未發現筆跡，請塗抹在文字上方。';

  @override
  String eraserRemovePenFailed(String error) {
    return '去除筆跡失敗：$error';
  }

  @override
  String eraserSaveFailed(String error) {
    return '儲存失敗：$error';
  }

  @override
  String get eraserPanOnTooltip => '已開啟平移縮放，點擊繼續塗抹';

  @override
  String get eraserPanOffTooltip => '平移與縮放頁面';

  @override
  String get eraserBrushSize => '畫筆大小';

  @override
  String eraserBrushPx(int px) {
    return '$px px';
  }

  @override
  String eraserBrushSemantics(int px) {
    return '畫筆大小 $px 像素';
  }

  @override
  String get eraserPenHint => '塗抹在手寫字跡上，然後點擊「去筆跡」。畫筆外的表格線與印刷字會保留。';

  @override
  String get eraserPenOnly => '僅筆跡';

  @override
  String get eraserRemovePen => '去筆跡';

  @override
  String get eraserMatchPaper => '符合紙色';

  @override
  String get eraserPureWhite => '純白';

  @override
  String get eraserHintPan => '拖曳移動 · 雙指縮放';

  @override
  String get eraserHintDraw => '在需要擦除的區域塗抹';

  @override
  String docNeedsMinPages(int count) {
    return '此文件至少需要 $count 頁。';
  }

  @override
  String get docNoPages => '此文件沒有頁面。';

  @override
  String get docStillPreparing => '頁面仍在準備中，請稍後再試。';

  @override
  String get docOpenPdf => '開啟 PDF';

  @override
  String docOpenPdfFailed(String message) {
    return '無法開啟 PDF：$message';
  }

  @override
  String get docNoPdfAvailable => '此文件尚無可用的 PDF 檔案。';

  @override
  String get docBuildPdfFailed => '無法產生 PDF';

  @override
  String get docReorderMinPages => '至少需要 2 頁才能調整順序。';

  @override
  String get docManageMinPages => '至少需要 2 頁才能管理頁面。';

  @override
  String get docAddPages => '新增頁面';

  @override
  String get docScanMorePages => '繼續掃描頁面';

  @override
  String docAddPagesFailed(String error) {
    return '新增頁面失敗：$error';
  }

  @override
  String get docAddPagesFailedPrefix => '無法新增頁面';

  @override
  String docFilteringPage(int current, int total) {
    return '正在最佳化第 $current/$total 頁…';
  }

  @override
  String get docAddingPages => '正在新增頁面…';

  @override
  String docAddedPagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已新增 $count 頁',
    );
    return '$_temp0';
  }

  @override
  String get docDeletingPage => '正在刪除頁面…';

  @override
  String docDeletePageFailed(String error) {
    return '刪除頁面失敗：$error';
  }

  @override
  String docPageDeletedSingle(int number) {
    return '已刪除第 $number 頁';
  }

  @override
  String docPagesDeletedMulti(int count) {
    return '已刪除 $count 頁';
  }

  @override
  String get docUndoDeleteChanged => '文件已變更，無法復原刪除頁面。';

  @override
  String docRestorePageFailed(String error) {
    return '無法還原頁面：$error';
  }

  @override
  String docRenameFailed(String error) {
    return '重新命名失敗：$error';
  }

  @override
  String get docDeleteOnlyPageTitle => '刪除最後一頁？';

  @override
  String get docDeleteOnlyPageMsg => '這是最後一頁，刪除後整份文件也會被移除。您仍可立即復原。';

  @override
  String get docDeleteDocumentTitle => '刪除文件？';

  @override
  String get docDeleteDocumentMsg => '該文件及其 PDF 將從此裝置移除，您仍可立即復原。';

  @override
  String docEnhancingSubtitle(int ready, int total) {
    return '正在增強 $ready/$total 頁';
  }

  @override
  String get docEnhancingSemantics => '正在增強頁面';

  @override
  String get docEnhancingPill => '增強中…';

  @override
  String get docRemoveSignature => '移除簽名';

  @override
  String get docDeleteThisPage => '刪除此頁';

  @override
  String get docDeleteDocument => '刪除文件';

  @override
  String get docToolbarAdd => '新增';

  @override
  String get docToolbarToWord => '轉 Word';

  @override
  String get docEditTabImages => '影像';

  @override
  String get docEditTabMarkup => '標註';

  @override
  String get docEditTabPage => '頁面';

  @override
  String get docEditRemoveSign => '刪簽名';

  @override
  String get docEditReorder => '排序';

  @override
  String get docEditManage => '管理';

  @override
  String get docEditDeletePage => '刪頁';

  @override
  String get docReorderHintSnack => '新增第二頁後即可調整順序。';

  @override
  String get docManageHintSnack => '新增第二頁後即可管理頁面。';

  @override
  String get docNoImagesFound => '找不到圖片';

  @override
  String get docLoadingPage => '正在載入頁面';

  @override
  String get docRenameTitle => '重新命名文件';

  @override
  String get docRenameFieldLabel => '文件名稱';

  @override
  String get docCropConfirmTitle => '裁切此頁？';

  @override
  String get docCropConfirmSignature => '重新裁切會從原圖重新產生此頁，原有簽名將被移除。';

  @override
  String get docCropConfirmRetouched => '重新裁切會從原圖重新產生此頁，原有擦除或清理效果將被移除。';

  @override
  String get docCropConfirmFilter => '重新裁切會從原圖重新產生此頁，原有濾鏡調整將被移除。';

  @override
  String get docCropAnyway => '仍然裁切';

  @override
  String get docCroppingBusy => '裁切中…';

  @override
  String get docCropFailedPrefix => '無法裁切';

  @override
  String get docFilterNeedsOriginal => '此文件缺少原圖，無法使用濾鏡。請改用「調整」。';

  @override
  String get docDiscardEditsTitle => '捨棄頁面編輯？';

  @override
  String docDiscardEditsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '這將從原圖重新產生頁面，其中 $count 頁的簽名或擦除效果將被移除。',
      one: '這將從原圖重新產生頁面，原有簽名或擦除效果將被移除。',
    );
    return '$_temp0';
  }

  @override
  String get docApplyAnyway => '仍然套用';

  @override
  String docApplyingPage(int current, int total) {
    return '正在套用到第 $current/$total 頁…';
  }

  @override
  String get docFilterFailedPrefix => '無法套用濾鏡';

  @override
  String get docAdjustFailedPrefix => '無法套用變更';

  @override
  String get docAddingSigBusy => '正在加入簽名…';

  @override
  String get docAddSigFailedPrefix => '無法加入簽名';

  @override
  String docSigAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已加入 $count 個簽名',
      one: '已加入簽名',
    );
    return '$_temp0';
  }

  @override
  String get docRemoveSigTitle => '移除簽名？';

  @override
  String docRemoveSigRetouched(int number) {
    return '第 $number 頁上的所有簽名將被移除，之前擦除或清理的內容也會恢復。';
  }

  @override
  String docRemoveSigPlain(int number) {
    return '第 $number 頁上的所有簽名將被移除，其餘內容保持不變。';
  }

  @override
  String get docRemovingSigBusy => '正在移除簽名…';

  @override
  String get docRemoveSigFailedPrefix => '無法移除簽名';

  @override
  String get docUndoPageChanged => '頁面已變更，無法復原此操作。';

  @override
  String get docEditUndone => '已復原編輯';

  @override
  String docUndoFailed(String error) {
    return '復原失敗：$error';
  }

  @override
  String get docApplyingEraserBusy => '正在套用橡皮擦…';

  @override
  String get docApplyEraserFailedPrefix => '無法套用橡皮擦';

  @override
  String get docPageErased => '已套用擦除';

  @override
  String get docScanningFingersBusy => '正在掃描邊緣手指…';

  @override
  String docFingerRemovedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已去除 $count 處手指',
    );
    return '$_temp0';
  }

  @override
  String get docKeptPageAsWas => '已保留原頁面';

  @override
  String get docRemovingFingersBusy => '正在去除手指…';

  @override
  String get docRemoveFingersFailedPrefix => '無法去除手指';

  @override
  String get docRemovingInkBusy => '正在去除手寫…';

  @override
  String get docNoColoredInk => '此頁未偵測到彩色筆跡';

  @override
  String get docNoDarkInk => '此頁未偵測到深色筆跡';

  @override
  String get docInkRemoved => '已去除手寫';

  @override
  String get docRemoveInkFailedPrefix => '無法去除手寫';

  @override
  String docRemoveInkFailed(String error) {
    return '去除手寫失敗：$error';
  }

  @override
  String get inkSheetBrushTitle => '手動塗抹擦除';

  @override
  String get inkSheetBrushDesc => '僅清除畫筆覆蓋的手寫字跡，保留印刷文字。';

  @override
  String get inkSheetColorTitle => '自動去彩色筆跡';

  @override
  String get inkSheetColorDesc => '自動移除整頁的藍、紅、綠、紫等彩色筆跡。';

  @override
  String get inkSheetDarkTitle => '自動去全部深色字跡';

  @override
  String get inkSheetDarkDesc => '清除整頁包括印刷在內的所有深色筆跡，僅適合筆記本。';

  @override
  String get shareSaveToGallery => '儲存到相簿';

  @override
  String shareSavedFile(String name) {
    return '已儲存 $name';
  }

  @override
  String shareSaveFailed(String error) {
    return '儲存檔案失敗（$error），請改用「分享」。';
  }

  @override
  String shareFileFailed(String error) {
    return '分享檔案失敗（$error）。';
  }

  @override
  String get sharePdfLabel => 'PDF';

  @override
  String get sharePdfPrepareRetry => '無法準備 PDF，請重試。';

  @override
  String get shareImagesLabel => '圖片';

  @override
  String get sharePhotoPermission => '請允許存取相簿以儲存頁面。';

  @override
  String shareSavedToGallery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已儲存 $count 頁到相簿',
      one: '已儲存到相簿',
    );
    return '$_temp0';
  }

  @override
  String shareGalleryFailed(String error) {
    return '儲存到相簿失敗：$error';
  }

  @override
  String sharePicturesFailed(String error) {
    return '分享圖片失敗（$error）。';
  }

  @override
  String sharePrepareImagesFailed(String error) {
    return '無法準備圖片：$error';
  }

  @override
  String get shareWordDoc => 'Word 文件';

  @override
  String get shareWordPictures => 'Word 文件（圖片版）';

  @override
  String get shareExcelTable => 'Excel 試算表';

  @override
  String get shareTextFile => '文字檔';

  @override
  String shareReadingPage(int page, int total) {
    return '正在辨識第 $page/$total 頁…';
  }

  @override
  String shareExportFailed(String error) {
    return '匯出失敗：$error';
  }

  @override
  String get shareConvertToHeader => '轉換為';

  @override
  String get shareWordEditableRow => 'Word，可編輯文字（.docx）';

  @override
  String get shareWordPicturesRow => 'Word，頁面圖片（.docx）';

  @override
  String get shareExcelRow => 'Excel 試算表（.xlsx），測試版';

  @override
  String get shareTextRow => '文字檔（.txt）';

  @override
  String get ocrLangLatin => '英文 / 拉丁文';

  @override
  String ocrJoinPageHeader(int number) {
    return '— 第 $number 頁 —';
  }

  @override
  String get ocrTitle => '辨識文字';

  @override
  String get ocrRescanTooltip => '重新辨識文字';

  @override
  String get ocrDiscardTitle => '捨棄您的編輯？';

  @override
  String get ocrDiscardBody => '重新辨識將覆蓋您在此頁面編輯的內容。';

  @override
  String get ocrScanAgain => '重新辨識';

  @override
  String ocrFailed(String error) {
    return '文字辨識失敗。$error';
  }

  @override
  String get ocrSaveFailed => '無法儲存文字，請重試。';

  @override
  String get ocrTextCopied => '文字已複製';

  @override
  String get ocrNoTextToShare => '沒有可分享的文字';

  @override
  String get ocrShareFailed => '無法分享文字';

  @override
  String get ocrShareTextButton => '分享文字';

  @override
  String get ocrReadingText => '正在辨識文字…';

  @override
  String get ocrReadingDeviceNote => '本機裝置辨識，不會上傳任何內容。';

  @override
  String get ocrReadingSemantics => '正在辨識文字';

  @override
  String get ocrCouldNotRead => '無法辨識文字';

  @override
  String get ocrNoTextFound => '未辨識到文字';

  @override
  String get ocrNoTextHint =>
      '請嘗試黑白濾鏡，或拍攝更清晰、光線更充足的頁面。若是中文頁面，請在上方切換辨識語言。不支援手寫辨識。';

  @override
  String ocrStats(int words, int chars) {
    return '$words 詞 · $chars 字元 · 點擊編輯';
  }

  @override
  String get pageManagerTitle => '管理頁面';

  @override
  String get pageManagerHint => '點擊選擇頁面，然後拆分或刪除。';

  @override
  String get pageManagerSplitToNew => '拆分新文件';

  @override
  String get pageManagerSplitFailed => '拆分失敗';

  @override
  String get pageManagerDeleteFailed => '刪除失敗';

  @override
  String pageManagerDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '刪除 $count 頁？',
    );
    return '$_temp0';
  }

  @override
  String get pageManagerCannotUndo => '此操作無法復原。';

  @override
  String get pageReorderTitle => '調整頁序';

  @override
  String get pageReorderHint => '長按並拖曳頁面以調整順序。';

  @override
  String pageReorderSaveFailed(String error) {
    return '無法儲存順序：$error';
  }

  @override
  String get pageReorderDiscardMsg => '新的頁面順序將不會儲存。';

  @override
  String get idCardScreenTitle => '證件與護照';

  @override
  String get idCardScreenIntro => '掃描正反面並依真實尺寸排版到同一張 A4 頁面，隨時列印或傳送 PDF。';

  @override
  String get idTemplateIdCard => '身分證';

  @override
  String get idTemplateDrivers => '駕照';

  @override
  String get idTemplatePassport => '護照';

  @override
  String get idTemplateBankCard => '銀行卡';

  @override
  String get idTemplateBusinessCard => '名片';

  @override
  String get idSideFront => '正面';

  @override
  String get idSideBack => '背面';

  @override
  String get idSidePhotoPage => '資料頁';

  @override
  String idHintOneSide(int width, int height) {
    return '$width × $height 毫米 · 單面';
  }

  @override
  String idHintTwoSides(int width, int height) {
    return '$width × $height 毫米 · 正反面';
  }

  @override
  String get idCropAutoFailed => '未能自動裁切，請點擊圖片手動調整四角。';

  @override
  String idOnlyOneSideCaptured(int count) {
    return '僅拍攝了 $count 面，請在下方掃描另一面。';
  }

  @override
  String idOpenGalleryFailed(String error) {
    return '無法開啟相簿：$error';
  }

  @override
  String get idEdgesNotFound => '未能辨識卡片邊緣，請點擊圖片調整裁切。';

  @override
  String idCropSideFailed(String error) {
    return '裁切失敗：$error';
  }

  @override
  String idRotateFailed(String error) {
    return '旋轉失敗：$error';
  }

  @override
  String idCreatePageFailed(String error) {
    return '無法產生頁面：$error';
  }

  @override
  String idCroppingSide(String side) {
    return '正在裁切$side…';
  }

  @override
  String get idBuildingPage => '正在產生頁面…';

  @override
  String get idDiscardMessage => '已拍攝的證件正反面將被捨棄。';

  @override
  String get idScanBothSides => '一次連拍正反面';

  @override
  String get idEnhanceColors => '增強色彩';

  @override
  String get idEnhanceColorsDesc => '去除陰影與反光';

  @override
  String get idPreviewLabel => 'PDF 頁面預覽';

  @override
  String get idCreatePdf => '產生 PDF';

  @override
  String idCaptureMoreSides(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '還需拍攝 $count 面',
    );
    return '$_temp0';
  }

  @override
  String get idPlaceCardPlaceholder => '請將證件平放在深色背景上';

  @override
  String get idTapToCrop => '點擊裁切';

  @override
  String get idTurnUpsideDown => '旋轉 180°';

  @override
  String get watermarkTitle => '防盜用浮水印';

  @override
  String get watermarkSubtitleOn => '已蓋印到每張證件';

  @override
  String get watermarkSubtitleOff => '防止證件影本被他人冒用';

  @override
  String watermarkEditSemantics(String text) {
    return '編輯浮水印文字：$text';
  }

  @override
  String get watermarkSheetTitle => '浮水印文字';

  @override
  String get watermarkSheetDesc => '寫明此影本的用途與對象，可大幅降低被冒用的風險。';

  @override
  String get watermarkFieldLabel => '浮水印內容（僅限英文字母）';

  @override
  String get watermarkAddDate => '加入今日日期';

  @override
  String get watermarkApply => '套用浮水印';

  @override
  String get sigDrawTitle => '手寫簽名';

  @override
  String get sigDrawHint => '請用手指或觸控筆在框內簽名。只需一次，將儲存在本機供所有頁面使用。';

  @override
  String get sigDrawingAreaSemantics => '簽名繪製區域';

  @override
  String get sigSignHere => '×  在此簽名';

  @override
  String get sigInkLabel => '墨色';

  @override
  String sigInkColorSemantics(String color) {
    return '$color墨水';
  }

  @override
  String get sigInkBlack => '黑色';

  @override
  String get sigInkBlue => '藍色';

  @override
  String get sigInkRed => '紅色';

  @override
  String get sigUndoStrokeTooltip => '復原上一筆';

  @override
  String get sigSaveButton => '儲存簽名';

  @override
  String get sigDrawFirstSnack => '請先完成簽名繪製。';

  @override
  String sigSaveFailed(String error) {
    return '儲存簽名失敗：$error';
  }

  @override
  String get sigDiscardDrawMsg => '您繪製的簽名將不會儲存。';

  @override
  String get sigMaxLimitSnack => '最多可儲存 6 個簽名，請先刪除一個。';

  @override
  String get sigDeleteTitle => '刪除此簽名？';

  @override
  String get sigDeleteBody => '該簽名將從此裝置及目前頁面移除，已儲存簽署的頁面不受影響。';

  @override
  String get sigPageTitle => '簽名';

  @override
  String sigPageTitleCount(int count) {
    return '簽名（$count）';
  }

  @override
  String get sigDiscardPlacedMsg => '已放置的簽名將不會被加入。';

  @override
  String get sigStraighten => '擺正';

  @override
  String get sigHintTapToEdit => '點擊簽名進行調整';

  @override
  String get sigHintDragResize => '拖曳移動 · 雙指或拖曳角點縮放';

  @override
  String get sigSizeLabel => '大小';

  @override
  String sigSizeSemantics(int percent) {
    return '簽名大小佔頁面寬度的 $percent%';
  }

  @override
  String get sigDeleteFromPageSemantics => '從頁面刪除此簽名';

  @override
  String get sigResizeRotateSemantics => '調整大小與旋轉簽名';

  @override
  String get sigDrawNewSemantics => '繪製新簽名';

  @override
  String get sigSavedSemantics => '已儲存的簽名';

  @override
  String get sigDeleteTooltip => '刪除簽名';

  @override
  String serviceDefaultScanTitle(String timestamp) {
    return '掃描 $timestamp';
  }

  @override
  String serviceDefaultMergedTitle(String timestamp) {
    return '合併 $timestamp';
  }

  @override
  String serviceDefaultSplitTitle(String title) {
    return '$title（拆分）';
  }

  @override
  String get serviceStillProcessing => '頁面仍在增強中，請稍後再試。';

  @override
  String get serviceDocNotFound => '此文件已不存在。';

  @override
  String get servicePhotosUnreadable => '無法讀取這些照片。';

  @override
  String get serviceNothingToAdd => '沒有可加入文件的內容。';

  @override
  String get serviceNoOriginalsToFilter => '此文件沒有可用於重新套用濾鏡的原圖。';

  @override
  String get serviceNoOriginalToRestore => '此頁沒有可還原的原圖。';

  @override
  String get serviceNoPagesCaptured => '未拍攝任何頁面。';

  @override
  String get serviceNeedAtLeastOnePage => '文件至少需要保留一頁。';

  @override
  String get serviceNothingToMerge => '沒有可合併的內容。';

  @override
  String get serviceSplitSelectionInvalid => '請選擇部分（而非全部）頁面進行拆分。';

  @override
  String get serviceDeleteWholeDocInstead => '請直接刪除整份文件。';

  @override
  String get serviceBackupUnavailable => '備份已失效。';

  @override
  String get exportNoTextWord => '未辨識到文字。請嘗試黑白濾鏡，或改用「Word（頁面圖片）」。';

  @override
  String get exportNoTextExcel => '這些頁面未辨識到表格或文字。';

  @override
  String get exportNoTextPlain => '未辨識到文字。';

  @override
  String exportExcelSheetName(int number) {
    return '第$number頁';
  }

  @override
  String get importFileNoData => '此檔案沒有資料。';

  @override
  String get importEnhancingImage => '正在增強影像…';

  @override
  String importOldOfficeUnsupported(String ext, String newExt) {
    return '暫不支援舊版 .$ext 檔案，請先在對應應用程式中另存為 .$newExt。';
  }

  @override
  String importUnsupportedExt(String ext) {
    return '暫不支援 .$ext 檔案。';
  }

  @override
  String get importFileEmpty => '此檔案為空。';

  @override
  String get importConvertingPdf => '正在轉換為 PDF…';

  @override
  String get importPdfNoPages => '此 PDF 沒有頁面。';

  @override
  String importPdfTooManyPages(int count, int max) {
    return '此 PDF 共 $count 頁，超過上限 $max 頁，請先拆分為更小的檔案。';
  }

  @override
  String importReadingPdfPage(int current, int total) {
    return '正在讀取第 $current/$total 頁…';
  }

  @override
  String importPdfPageFailed(int number) {
    return '無法讀取 PDF 第 $number 頁。';
  }

  @override
  String incomingOldOffice(String name, String ext, String newExt) {
    return '「$name」是舊版 .$ext 檔案，請另存為 .$newExt 後再開啟。';
  }

  @override
  String incomingUnsupportedType(String name, String appName) {
    return '$appName 無法開啟「$name」這種檔案類型。';
  }

  @override
  String get officeEmptySlide => '（此投影片無文字）';

  @override
  String officePartOfTotal(String name, int part, int total) {
    return '$name（第 $part/$total 部分）';
  }

  @override
  String officeRowsTruncated(int max) {
    return '… 第 $max 列之後未顯示';
  }

  @override
  String officeDefaultSheetName(int number) {
    return '工作表 $number';
  }

  @override
  String get officeFileTooLarge => '此檔案過大，無法在裝置上轉換。';

  @override
  String get officePartDamaged => '檔案的部分內容已損壞或過大，無法讀取。';

  @override
  String officePackageEmpty(String kind) {
    return '此 $kind 檔案為空或已損壞。';
  }

  @override
  String officePasswordProtected(String kind) {
    return '此 $kind 檔案已加密或為舊格式。請移除密碼或另存為新格式後重試。';
  }

  @override
  String officeInvalidFile(String kind) {
    return '這不是有效的 $kind 檔案。';
  }

  @override
  String officeDamagedFile(String kind) {
    return '此 $kind 檔案已損壞，無法讀取。';
  }

  @override
  String get officeNoSlides => '此簡報中找不到投影片。';

  @override
  String officeTooManySlides(int count, int max) {
    return '此簡報共 $count 頁，超過上限 $max 頁。';
  }

  @override
  String get officeNoSlideText => '投影片中找不到文字，可能僅包含圖片。';

  @override
  String get officeInvalidExcel => '這不是有效的 Excel 檔案。';

  @override
  String get officeNoWorkbookData => '此活頁簿中沒有資料。';

  @override
  String privacyTitle(String appName) {
    return '$appName 隱私權政策';
  }

  @override
  String privacyIntro(String appName) {
    return '$appName（「本應用程式」）是一款完全在您裝置上執行的文件掃描應用程式，由馬來西亞個人開發者 Neoh Kai Zhi（「我們」）發布。簡言之：無帳號、無廣告、無分析、無追蹤，也沒有任何接收您文件的伺服器。';
  }

  @override
  String get privacyS1Title => '保留在您裝置上的資料';

  @override
  String privacyS1L1(String appName) {
    return '$appName 在您手機的私有應用程式儲存空間中儲存以下內容：';
  }

  @override
  String get privacyS1L2 => '• 您掃描或匯入的照片和頁面，包括證件、合約等任意內容。';

  @override
  String get privacyS1L3 => '• 從頁面辨識出的文字（OCR）以及據此建立的搜尋索引。';

  @override
  String get privacyS1L4 => '• 您繪製的簽名。';

  @override
  String get privacyS1L5 => '• 文件標題、收藏狀態以及主題、相機選項、排序方式等設定。';

  @override
  String get privacyS1L6 =>
      '• 您接受條款與政策的版本及時間、年滿 13 歲的確認（僅記錄「是」，絕不記錄年齡或出生日期）以及是否完成介紹。';

  @override
  String get privacyS1L7 => '我們無法檢視、接收或恢復上述任何內容。';

  @override
  String get privacyS2Title => '應用程式權限';

  @override
  String get privacyS2L1 => '• **相機：** 僅用於掃描文件，不錄製音訊。';

  @override
  String get privacyS2L2 =>
      '• **照片與檔案：** 僅在您匯入照片/檔案或主動儲存到相簿時使用。在 Android 9 及更早版本上，僅在「儲存到相簿」時請求寫入權限。';

  @override
  String get privacyS2L3 => '本應用程式不會存取您的位置、聯絡人或麥克風。';

  @override
  String get privacyS3Title => '無帳號、廣告、分析或追蹤';

  @override
  String privacyS3L1(String appName) {
    return '$appName 沒有帳號或登入系統，不顯示廣告，不包含任何廣告、分析、當機回報或歸因元件，也不會建立使用者輪廓或跨應用程式追蹤。';
  }

  @override
  String get privacyS4Title => '第三方元件';

  @override
  String privacyS4L1(String appName) {
    return '• **Google ML Kit 文字辨識** 使用內建模型在本機辨識文字。$appName 不會向 Google 或任何第三方傳送您的圖片或辨識文字。';
  }

  @override
  String get privacyS4L2 =>
      '• **診斷資訊：** Google 文件說明 ML Kit SDK 可能透過 HTTPS 傳送裝置型號、系統版本、應用程式套件名稱、效能指標及非個人識別的安裝識別碼。這些不包含您的文件內容。';

  @override
  String privacyS4L3(String appName) {
    return '• **Android：** $appName 正式版不請求網路權限，因此無法傳送上述診斷流量。';
  }

  @override
  String get privacyS4L4 =>
      '• **iPhone 與 iPad：** 作業系統不允許應用程式關閉網路存取，因此 ML Kit 可能傳送上述診斷資訊。詳情請參閱 developers.google.com/ml-kit/ios-data-disclosure 與 developers.google.com/ml-kit/android-data-disclosure。';

  @override
  String get privacyS4L5 => '我們不會收到上述任何資訊。';

  @override
  String get privacyS5Title => '主畫面小工具';

  @override
  String get privacyS5L1 =>
      '小工具會顯示文件總數、收藏數與上次掃描日期。「最近掃描」小工具還會在主畫面顯示最新文件的標題與頁數，旁人可能看到。若標題涉及隱私，請重新命名文件或勿新增該小工具。';

  @override
  String privacyS5L2(String appName) {
    return '小工具資料僅保留在您的裝置上，僅在 $appName 與其自身小工具之間共享。';
  }

  @override
  String get privacyS6Title => '分享與匯出';

  @override
  String privacyS6L1(String appName) {
    return '除非您主動匯出或分享，否則任何內容都不會離開您的裝置。分享時檔案將交給您在系統分享面板中選擇的應用程式，並適用該應用程式的隱私權政策，$appName 無法得知去向。';
  }

  @override
  String get privacyS6L2 => '點擊應用程式內的郵件按鈕僅會開啟您的郵件應用程式並預填聯絡信箱，在您親自寄出前不會發出任何內容。';

  @override
  String get privacyS7Title => '備份、保留與刪除';

  @override
  String get privacyS7L1 =>
      '• 文件將保留至您主動刪除或解除安裝應用程式。刪除文件後會移除其檔案；為支援「復原」，暫存目錄中可能保留數小時並隨後自動清理。';

  @override
  String get privacyS7L2 => '• 解除安裝本應用程式將刪除其儲存的所有資料。';

  @override
  String get privacyS7L3 =>
      '• 本應用程式資料已排除在 Android 與 iOS 的雲端及裝置備份之外。若遺失、重設、更換手機或解除安裝應用程式，掃描檔無法恢復。請及時匯出重要副本。';

  @override
  String get privacyS7L4 => '• 在「設定」中點擊「刪除我的所有資料」將立即清除所有文件、簽名、設定及條款同意紀錄，且無法復原。';

  @override
  String get privacyS7L5 => '• 由於我們不在任何伺服器上儲存您的資料，您可直接在應用程式內自行存取、修改或刪除所有資料。';

  @override
  String get privacyS8Title => '安全性';

  @override
  String privacyS8L1(String appName) {
    return '您的文件儲存在應用程式的私有儲存空間中，受手機作業系統、螢幕鎖定及裝置加密保護。$appName 不額外新增自建加密層。';
  }

  @override
  String get privacyS8L2 =>
      '證件等文件較為敏感，請開啟螢幕鎖定並謹慎分享匯出副本。沒有任何儲存方式絕對安全，我們無法保證絕對安全。';

  @override
  String get privacyS9Title => '兒童隱私';

  @override
  String privacyS9L1(String appName) {
    return '$appName 不面向 13 歲以下兒童，我們也不會刻意收集任何人的個人資訊。年滿 13 歲的確認屬使用者自行聲明，本應用程式僅記錄「是」，不收集年齡或出生日期。';
  }

  @override
  String get privacyS10Title => '本政策的變更';

  @override
  String get privacyS10L1 =>
      '若應用程式行為發生影響本政策的變更（例如新增上傳資料的功能），我們將於發布前更新本政策及「最後更新」日期；如有重大變更，將要求您重新同意。';

  @override
  String get privacyS11Title => '聯絡方式';

  @override
  String get privacyS11L1 => '如您對本隱私權政策有任何疑問，請聯絡我們：';

  @override
  String get privacyS11L2 => '• **發布者：** Neoh Kai Zhi（個人開發者）';

  @override
  String privacyS11L3(String email) {
    return '• **信箱：** $email';
  }

  @override
  String get privacyS11L4 => '請勿透過郵件寄送掃描檔或其他個人敏感資訊。';

  @override
  String termsTitle(String appName) {
    return '$appName 服務條款';
  }

  @override
  String termsIntro(String appName) {
    return '歡迎使用 $appName。$appName 由馬來西亞個人開發者 Neoh Kai Zhi（「我們」）發布。使用前請仔細閱讀本服務條款（「條款」）。下載、存取或使用 $appName 即表示您已閱讀並理解本條款。如不同意，請勿使用本應用程式。';
  }

  @override
  String get termsS1Title => '關於本應用程式';

  @override
  String termsS1L1(String appName) {
    return '$appName 是一款完全在裝置端執行的文件掃描應用程式，支援邊緣偵測、矯正增強、文字辨識、簽名及匯出 PDF 等功能，無帳號、無雲端服務，由個人開發者 Neoh Kai Zhi 發布。';
  }

  @override
  String get termsS2Title => '使用資格';

  @override
  String termsS2L1(String appName) {
    return '您須年滿 13 歲方可使用 $appName。該確認由您自行聲明且不作核驗，應用程式僅記錄「是」，不儲存年齡或出生日期。';
  }

  @override
  String get termsS3Title => '您的內容';

  @override
  String termsS3L1(String appName) {
    return '您擁有自己文件的全部權利。$appName 不會上傳文件，我們不會取得副本，也不主張任何權利。您須對所掃描、儲存和分享的內容自行負責。';
  }

  @override
  String get termsS4Title => '合理使用';

  @override
  String termsS4L1(String appName) {
    return '您同意不將 $appName 用於以下行為：';
  }

  @override
  String get termsS4L2 => '• 掃描、複製或竄改無權複製的文件，或偽造證件、證書及官方紀錄。';

  @override
  String get termsS4L3 => '• 侵犯他人的著作權、隱私權或其他合法權益。';

  @override
  String get termsS4L4 => '• 違反任何適用的法律法規。';

  @override
  String get termsS4L5 => '證件模式僅適用於製作您有權製作的影本。分享證件副本時，建議加入浮水印並僅傳送給必要對象。';

  @override
  String get termsS5Title => '您對資料的責任';

  @override
  String termsS5L1(String appName) {
    return '$appName 僅在裝置端儲存文件且排除在備份之外（詳見隱私權政策）。如遺失、重設、更換手機或解除安裝應用程式，資料將無法恢復，請自行匯出備份。';
  }

  @override
  String get termsS5L2 => '您也應負責妥善保護自己的裝置（例如設定螢幕鎖定密碼）。';

  @override
  String get termsS6Title => '掃描與文字辨識準確性';

  @override
  String get termsS6L1 =>
      '邊緣偵測、影像增強與文字辨識均為自動處理，可能存在誤差。用於法律、財務或醫療等重要場合前，請務必人工核對。';

  @override
  String termsS6L2(String appName) {
    return '掃描檔是否被視作有效副本由接收機構決定，而非 $appName。';
  }

  @override
  String get termsS7Title => '授權與所有權';

  @override
  String termsS7L1(String appName) {
    return '您可在個人或商業用途範圍內安裝並使用 $appName。除適用法律允許外，不得複製、轉售、再分發本應用程式或移除版權聲明。';
  }

  @override
  String termsS7L2(String appName) {
    return '$appName 包含第三方開源元件，其各自授權條款可在「設定 > 開源授權」中檢視。';
  }

  @override
  String get termsS8Title => '免責聲明';

  @override
  String termsS8L1(String appName) {
    return '在適用法律允許的最大範圍內，$appName 按**「現狀」**及**「可用」**基礎提供。';
  }

  @override
  String get termsS8L2 => '我們不保證：';

  @override
  String get termsS8L3 => '• 本應用程式能滿足您的特定需求。';

  @override
  String get termsS8L4 => '• 本應用程式始終可用、不中斷、絕對安全或無錯誤。';

  @override
  String get termsS8L5 => '• 掃描、增強、匯出或文字辨識結果始終完整、準確或適用於特定用途。';

  @override
  String get termsS9Title => '責任限制';

  @override
  String termsS9L1(String appName) {
    return '在適用法律允許的最大範圍內，我們不對因使用或無法使用本應用程式而產生的任何損失或損害承擔責任。';
  }

  @override
  String get termsS9L2 => '在法律允許範圍內，這包括但不限於以下原因造成的後果：';

  @override
  String get termsS9L3 => '• 因裝置遺失、重設或更換導致的文件遺失或無法恢復。';

  @override
  String get termsS9L4 => '• 依賴不準確或不完整的掃描檔或辨識文字。';

  @override
  String get termsS9L5 => '• 將文件分享給其他應用程式或他人。';

  @override
  String get termsS9L6 => '• 超出我們控制範圍的裝置、系統或儲存問題。';

  @override
  String get termsS9L7 => '本條款無意排除或限制任何依法不得排除或限制的責任或法定權利。';

  @override
  String get termsS10Title => '應用程式變更與停止服務';

  @override
  String termsS10L1(String appName) {
    return '我們可隨時修改、更新、暫停、限制或停止 $appName 的任何功能，無義務永久維護特定功能。';
  }

  @override
  String get termsS11Title => '條款變更';

  @override
  String get termsS11L1 => '我們可能不時更新本條款。更新後將在應用程式內展示並修訂「最後更新」日期。';

  @override
  String get termsS11L2 => '若條款有重大變更，應用程式將在您繼續使用前請求重新同意，並記錄所接受的版本。';

  @override
  String termsS11L3(String appName) {
    return '在適用法律允許範圍內，更新後繼續使用 $appName 即受新版條款約束。';
  }

  @override
  String get termsS12Title => '準據法';

  @override
  String get termsS12L2 =>
      '本條款及隱私權政策的譯文僅為方便閱讀而提供。若譯文與英文版本不一致，以英文版本為準，但您居住地法律另有規定者除外。';

  @override
  String get termsS12L1 =>
      '本條款受馬來西亞法律管轄，但您所在國家/地區的強制性消費者保護法律優先適用並賦予您額外權利的情況除外。';

  @override
  String get termsS13Title => '聯絡方式';

  @override
  String termsS13L1(String appName) {
    return '如您對本服務條款或 $appName 有任何疑問或回饋，請聯絡我們：';
  }

  @override
  String get termsS13L2 => '• **發布者：** Neoh Kai Zhi（個人開發者）';

  @override
  String termsS13L3(String email) {
    return '• **信箱：** $email';
  }

  @override
  String get commonOk => '確定';

  @override
  String errorWidgetDebug(String detail) {
    return '此部分畫面無法顯示。\n\n$detail';
  }

  @override
  String get errorWidgetRelease => '此部分畫面無法顯示，請返回重試。';

  @override
  String errorWithReason(String prefix, String reason) {
    return '$prefix：$reason';
  }

  @override
  String docMetaSubtitle(String pages, String filter, String date) {
    return '$pages，$filter，$date';
  }

  @override
  String idDefaultDocTitle(String template, String date, String time) {
    return '$template $date $time';
  }

  @override
  String aboutDevTapCountdown(int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '再點擊 $remaining 次即可切換開發者選項。',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsResetSnack => '已重設選項';

  @override
  String get devTurnOffSubtitle => '關閉後將重設所有選項。';

  @override
  String get devSectionDetection => '邊緣偵測';

  @override
  String get devLearnedModelTitle => '機器學習頁面模型';

  @override
  String get devLearnedModelSubtitle => '優先辨識頁面，傳統偵測器作為後備。';

  @override
  String get devModelThreads => '模型執行緒數';

  @override
  String get devLiveModelTitle => '即時預覽啟用模型';

  @override
  String get devLiveModelSubtitle => '相機即時邊框使用同一模型。';

  @override
  String get devWorkersTitle => '並行工作執行緒';

  @override
  String devWorkersAutoHint(int count) {
    return '自動 = $count';
  }

  @override
  String get devNativeCodecTitle => '原生影像編解碼';

  @override
  String get devNativeCodecSubtitle => '由系統解碼與編碼照片（Android）。';

  @override
  String get devNativeWarpTitle => '原生頁面透視裁切';

  @override
  String get devNativeWarpSubtitle => '由系統直接從原圖裁出頁面。';

  @override
  String get devTimingTitle => '耗時摘要';

  @override
  String get devTimingSubtitle => '匯入完成後顯示各階段耗時。';

  @override
  String get devDetectorBenchmarkTitle => '偵測器基準測試';

  @override
  String get devDetectorBenchmarkSubtitle => '標註照片並測量各偵測器';

  @override
  String get devModelSpeedTitle => '模型速度';

  @override
  String get devCheckingModel => '正在檢查模型檔案…';

  @override
  String get devNoModelFile => '無模型檔案';

  @override
  String devModelFileSize(String mb) {
    return '模型檔案 · $mb MB';
  }

  @override
  String get devModelFileUnreadable => '模型檔案無法讀取';

  @override
  String get devReloadModelTitle => '重新載入模型';

  @override
  String get devReloadModelSubtitle => '立即載入最新內建或覆寫模型';

  @override
  String get devLoadingModel => '正在載入模型…';

  @override
  String get devMeasuring => '正在測試速度…';

  @override
  String get devModelOpenFailed => '無法開啟模型（缺失、損壞或此裝置不支援）。';

  @override
  String devMeasureFailed(String error) {
    return '測試失敗：$error';
  }

  @override
  String incomingTooManyFiles(int count) {
    return '僅開啟了前 $count 個檔案。';
  }

  @override
  String incomingNotSharedAsFile(String name) {
    return '「$name」並非以檔案形式分享，無法開啟。';
  }

  @override
  String incomingFileTooLarge(String name) {
    return '「$name」超過 100 MB。';
  }

  @override
  String incomingShareTooLarge(String name) {
    return '「$name」將超出單次分享 300 MB 的上限。';
  }

  @override
  String incomingCouldNotRead(String name) {
    return '無法讀取「$name」。';
  }

  @override
  String get incomingSharedTextFailed => '無法開啟分享的文字。';

  @override
  String get incomingSharedTextName => '分享文字';

  @override
  String get errorNotEnoughSpace => '儲存空間不足';

  @override
  String get errorNoAppToOpen => '找不到可開啟此檔案的應用程式';

  @override
  String get errorFileNotFound => '找不到該檔案';

  @override
  String get errorPermissionDenied => '權限遭拒';

  @override
  String get errorNoFilePicker => '無法開啟系統檔案選擇器';

  @override
  String get defaultDocumentFileName => '文件';

  @override
  String get consentPointNoTrackingIos =>
      '無帳號、廣告或追蹤。在 iOS 上，Google ML Kit 文字辨識可能會向 Google 傳送基本診斷資訊（絕不包含您的文件）。';

  @override
  String get pageManagerDeleteUndoNote => '所選頁面將從此文件中移除。完成後可立即復原。';

  @override
  String get commonSelect => '選取';

  @override
  String get commonCancelling => '正在取消…';

  @override
  String get homeImportCancelled => '已取消匯入';

  @override
  String get cameraFlashOff => '閃光燈：關';

  @override
  String get cameraFlashAuto => '閃光燈：自動';

  @override
  String get cameraFlashOn => '閃光燈：開';

  @override
  String get cropCornerTopLeft => '左上角';

  @override
  String get cropCornerTopRight => '右上角';

  @override
  String get cropCornerBottomRight => '右下角';

  @override
  String get cropCornerBottomLeft => '左下角';

  @override
  String cropCornerSemantics(String corner, int x, int y) {
    return '$corner，距左側 $x%，距頂部 $y%';
  }

  @override
  String get cropMoveLeft => '向左移動';

  @override
  String get cropMoveRight => '向右移動';

  @override
  String get cropMoveUp => '向上移動';

  @override
  String get cropMoveDown => '向下移動';
}

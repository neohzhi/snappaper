import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/documents/domain/document_action.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Every tool that can be started from the library screen.
enum ToolId {
  scan,
  idCard,
  imagesToPdf,
  importFile,
  wordToPdf,
  powerpointToPdf,
  excelToPdf,
  textToPdf,
  pdfToWord,
  pdfToExcel,
  pdfToText,
  pdfToImages,
  searchDocuments,
  mergeDocuments,
  sign,
  eraser,
  removeInk,
  removeFingers,
  crop,
  filter,
  adjust,
  editText,
  reorderPages,
  managePages,
  rename,
}

/// The groups on the More tools screen, in the order they are shown.
enum ToolSection {
  scan('Scan'),
  importing('Import'),
  convert('Convert'),
  edit('Edit'),
  utilities('Utilities');

  const ToolSection(this.label);
  final String label;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    ToolSection.scan => l10n.toolSectionScan,
    ToolSection.importing => l10n.toolSectionImport,
    ToolSection.convert => l10n.toolSectionConvert,
    ToolSection.edit => l10n.toolSectionEdit,
    ToolSection.utilities => l10n.toolSectionUtilities,
  };
}

@immutable
class AppTool {
  const AppTool({
    required this.id,
    required this.icon,
    required this.label,
    required this.section,
    this.documentAction,
  });

  final ToolId id;
  final IconData icon;
  final String label;
  final ToolSection section;

  /// Set for tools that work on one document: the library asks which
  /// document, opens it on its first page and starts this action.
  final DocumentAction? documentAction;

  String localizedLabel(AppLocalizations l10n) => switch (id) {
    ToolId.scan => l10n.toolScanDocument,
    ToolId.idCard => l10n.toolIdCard,
    ToolId.imagesToPdf => l10n.toolImportImages,
    ToolId.importFile => l10n.toolImportFile,
    ToolId.wordToPdf => l10n.toolWordToPdf,
    ToolId.powerpointToPdf => l10n.toolPowerpointToPdf,
    ToolId.excelToPdf => l10n.toolExcelToPdf,
    ToolId.textToPdf => l10n.toolTextToPdf,
    ToolId.pdfToWord => l10n.toolPdfToWord,
    ToolId.pdfToExcel => l10n.toolPdfToExcel,
    ToolId.pdfToText => l10n.toolPdfToText,
    ToolId.pdfToImages => l10n.toolPdfToImages,
    ToolId.searchDocuments => l10n.toolSearchDocuments,
    ToolId.mergeDocuments => l10n.toolMergeDocuments,
    ToolId.sign => l10n.toolSign,
    ToolId.eraser => l10n.toolEraser,
    ToolId.removeInk => l10n.toolRemoveInk,
    ToolId.removeFingers => l10n.toolRemoveFingers,
    ToolId.crop => l10n.toolCrop,
    ToolId.filter => l10n.toolFilter,
    ToolId.adjust => l10n.toolAdjust,
    ToolId.editText => l10n.toolEditText,
    ToolId.reorderPages => l10n.toolReorderPages,
    ToolId.managePages => l10n.toolManagePages,
    ToolId.rename => l10n.toolRename,
  };
}

/// The one list of tools. The home grid and the More tools screen both read
/// it, so a tool added here shows up in both and cannot drift apart.
abstract final class AppTools {
  /// The shortcuts on the library screen are round icons, [gridColumns] to a
  /// row and at most [gridMaxRows] rows (8 in all: up to [maxPinned] tools
  /// and More tools, which is always last). The default row is one line of
  /// four, so the documents list stays high on the screen; extra rows only
  /// appear when the person adds more shortcuts.
  static const gridColumns = 4;
  static const gridMaxRows = 2;
  static const maxPinned = gridColumns * gridMaxRows - 1;

  static const all = <AppTool>[
    AppTool(
      id: ToolId.scan,
      icon: Icons.document_scanner_outlined,
      label: 'Scan document',
      section: ToolSection.scan,
    ),
    AppTool(
      id: ToolId.idCard,
      icon: Icons.badge_outlined,
      label: 'ID card',
      section: ToolSection.scan,
    ),
    AppTool(
      id: ToolId.imagesToPdf,
      icon: Icons.photo_library_outlined,
      label: 'Import images',
      section: ToolSection.importing,
    ),
    AppTool(
      id: ToolId.importFile,
      icon: Icons.upload_file_outlined,
      label: 'Import file',
      section: ToolSection.importing,
    ),
    AppTool(
      id: ToolId.wordToPdf,
      icon: Icons.description_outlined,
      label: 'Word to PDF',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.powerpointToPdf,
      icon: Icons.slideshow_outlined,
      label: 'PowerPoint to PDF',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.excelToPdf,
      icon: Icons.table_chart_outlined,
      label: 'Excel to PDF',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.textToPdf,
      icon: Icons.text_snippet_outlined,
      label: 'Text to PDF',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.pdfToWord,
      icon: Icons.article_outlined,
      label: 'PDF to Word',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.pdfToExcel,
      icon: Icons.grid_on_outlined,
      label: 'PDF to Excel',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.pdfToText,
      icon: Icons.notes_outlined,
      label: 'PDF to text',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.pdfToImages,
      icon: Icons.photo_outlined,
      label: 'PDF to images',
      section: ToolSection.convert,
    ),
    AppTool(
      id: ToolId.searchDocuments,
      icon: Icons.search,
      label: 'Search documents',
      section: ToolSection.utilities,
    ),
    AppTool(
      id: ToolId.mergeDocuments,
      icon: Icons.merge_type,
      label: 'Merge documents',
      section: ToolSection.edit,
    ),
    AppTool(
      id: ToolId.sign,
      icon: Icons.draw_outlined,
      label: 'Sign',
      section: ToolSection.edit,
      documentAction: DocumentAction.sign,
    ),
    AppTool(
      id: ToolId.eraser,
      icon: Icons.auto_fix_normal_outlined,
      label: 'Eraser',
      section: ToolSection.edit,
      documentAction: DocumentAction.eraser,
    ),
    AppTool(
      id: ToolId.removeInk,
      icon: Icons.edit_off_outlined,
      label: 'Remove ink',
      section: ToolSection.edit,
      documentAction: DocumentAction.removeInk,
    ),
    AppTool(
      id: ToolId.removeFingers,
      icon: Icons.back_hand_outlined,
      label: 'No fingers',
      section: ToolSection.edit,
      documentAction: DocumentAction.removeFingers,
    ),
    AppTool(
      id: ToolId.crop,
      icon: Icons.crop_rounded,
      label: 'Crop',
      section: ToolSection.edit,
      documentAction: DocumentAction.crop,
    ),
    AppTool(
      id: ToolId.filter,
      icon: Icons.auto_fix_high,
      label: 'Filter',
      section: ToolSection.edit,
      documentAction: DocumentAction.filter,
    ),
    AppTool(
      id: ToolId.adjust,
      icon: Icons.tune_rounded,
      label: 'Adjust',
      section: ToolSection.edit,
      documentAction: DocumentAction.adjust,
    ),
    AppTool(
      id: ToolId.editText,
      icon: Icons.text_fields_rounded,
      label: 'Edit text',
      section: ToolSection.edit,
      documentAction: DocumentAction.editText,
    ),
    AppTool(
      id: ToolId.reorderPages,
      icon: Icons.swap_vert_rounded,
      label: 'Reorder pages',
      section: ToolSection.edit,
      documentAction: DocumentAction.reorderPages,
    ),
    AppTool(
      id: ToolId.managePages,
      icon: Icons.grid_view_rounded,
      label: 'Manage pages',
      section: ToolSection.edit,
      documentAction: DocumentAction.managePages,
    ),
    AppTool(
      id: ToolId.rename,
      icon: Icons.drive_file_rename_outline,
      label: 'Rename',
      section: ToolSection.edit,
      documentAction: DocumentAction.rename,
    ),
  ];

  /// The shortcut row until the person changes it (More tools is added after
  /// these).
  static const defaultPinned = <ToolId>[
    ToolId.importFile,
    ToolId.imagesToPdf,
    ToolId.idCard,
  ];

  static AppTool byId(ToolId id) => all.firstWhere((t) => t.id == id);

  /// The tools for a saved shortcut row (never more than [maxPinned]).
  static List<AppTool> toolsFor(Iterable<ToolId> ids) => [
    for (final id in ids.take(maxPinned)) byId(id),
  ];

  /// The default row as tools.
  static List<AppTool> get gridTools => toolsFor(defaultPinned);

  static List<AppTool> inSection(ToolSection section) => [
    for (final t in all)
      if (t.section == section) t,
  ];
}

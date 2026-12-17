import 'package:material_ui/material_ui.dart';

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
}

/// The groups on the More tools screen, in the order they are shown.
enum ToolSection {
  scanCapture('Scan & capture'),
  importConvert('Import & convert to PDF'),
  convertFromPdf('Convert from PDF');

  const ToolSection(this.label);
  final String label;
}

@immutable
class AppTool {
  const AppTool({
    required this.id,
    required this.icon,
    required this.label,
    required this.section,
  });

  final ToolId id;
  final IconData icon;
  final String label;
  final ToolSection section;
}

/// The one list of tools. The home grid and the More tools screen both read
/// it, so a tool added here shows up in both and cannot drift apart.
abstract final class AppTools {
  /// The grid on the library screen is [gridColumns] wide and grows to at
  /// most [gridMaxRows] rows; the last slot is always the More tools tile.
  static const gridColumns = 3;
  static const gridMaxRows = 2;
  static const maxPinned = gridColumns * gridMaxRows - 1;

  static const all = <AppTool>[
    AppTool(
      id: ToolId.scan,
      icon: Icons.document_scanner_outlined,
      label: 'Scan document',
      section: ToolSection.scanCapture,
    ),
    AppTool(
      id: ToolId.idCard,
      icon: Icons.badge_outlined,
      label: 'ID card',
      section: ToolSection.scanCapture,
    ),
    AppTool(
      id: ToolId.imagesToPdf,
      icon: Icons.photo_library_outlined,
      label: 'Images to PDF',
      section: ToolSection.scanCapture,
    ),
    AppTool(
      id: ToolId.importFile,
      icon: Icons.upload_file_outlined,
      label: 'Import file',
      section: ToolSection.importConvert,
    ),
    AppTool(
      id: ToolId.wordToPdf,
      icon: Icons.description_outlined,
      label: 'Word to PDF',
      section: ToolSection.importConvert,
    ),
    AppTool(
      id: ToolId.powerpointToPdf,
      icon: Icons.slideshow_outlined,
      label: 'PowerPoint to PDF',
      section: ToolSection.importConvert,
    ),
    AppTool(
      id: ToolId.excelToPdf,
      icon: Icons.table_chart_outlined,
      label: 'Excel to PDF',
      section: ToolSection.importConvert,
    ),
    AppTool(
      id: ToolId.textToPdf,
      icon: Icons.text_snippet_outlined,
      label: 'Text to PDF',
      section: ToolSection.importConvert,
    ),
    AppTool(
      id: ToolId.pdfToWord,
      icon: Icons.article_outlined,
      label: 'PDF to Word',
      section: ToolSection.convertFromPdf,
    ),
    AppTool(
      id: ToolId.pdfToExcel,
      icon: Icons.grid_on_outlined,
      label: 'PDF to Excel',
      section: ToolSection.convertFromPdf,
    ),
    AppTool(
      id: ToolId.pdfToText,
      icon: Icons.notes_outlined,
      label: 'PDF to text',
      section: ToolSection.convertFromPdf,
    ),
    AppTool(
      id: ToolId.pdfToImages,
      icon: Icons.photo_outlined,
      label: 'PDF to images',
      section: ToolSection.convertFromPdf,
    ),
  ];

  /// Shown on the grid, in this order (More tools is added after them).
  static const pinned = <ToolId>[
    ToolId.importFile,
    ToolId.imagesToPdf,
    ToolId.idCard,
    ToolId.wordToPdf,
    ToolId.pdfToWord,
  ];

  static AppTool byId(ToolId id) => all.firstWhere((t) => t.id == id);

  static List<AppTool> get gridTools => [
    for (final id in pinned.take(maxPinned)) byId(id),
  ];

  static List<AppTool> inSection(ToolSection section) => [
    for (final t in all)
      if (t.section == section) t,
  ];
}

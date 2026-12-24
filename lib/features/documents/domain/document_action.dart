/// Something to start as soon as a document opens. Used by the tools on the
/// library screen ("PDF to Word" imports the PDF, opens it and begins the
/// export; "Crop" lets you pick a document and opens it on its first page)
/// so they share the document screen's own flows, progress labels and OCR
/// caching instead of repeating them.
enum DocumentAction {
  // Exports
  exportWord,
  exportExcel,
  exportText,
  exportImages,

  // Page tools (they act on the first page, the page the screen opens on)
  crop,
  filter,
  adjust,
  editText,
  sign,
  eraser,
  removeFingers,
  removeInk,

  // Document tools
  reorderPages,
  managePages,
  rename,
}

extension DocumentActionRules on DocumentAction {
  /// Pages a document needs before this tool makes sense.
  int get minPages => switch (this) {
    DocumentAction.reorderPages || DocumentAction.managePages => 2,
    DocumentAction.rename => 0,
    _ => 1,
  };

  /// Page tools open the editor view so their progress and result show.
  bool get opensEditor => switch (this) {
    DocumentAction.crop ||
    DocumentAction.filter ||
    DocumentAction.adjust ||
    DocumentAction.sign ||
    DocumentAction.eraser ||
    DocumentAction.removeFingers ||
    DocumentAction.removeInk ||
    DocumentAction.reorderPages ||
    DocumentAction.managePages => true,
    _ => false,
  };
}

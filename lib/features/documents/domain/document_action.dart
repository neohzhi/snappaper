/// Something to start as soon as a document opens. Used by the tools on the
/// library screen ("PDF to Word" imports the PDF, opens it and begins the
/// export) so they share the document screen's save / share choice, progress
/// label and OCR-text caching instead of repeating them.
enum DocumentAction { exportWord, exportExcel, exportText, exportImages }

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// "Which document?" for tools that work on one document. Each row shows the
/// first page as a small picture; a filter field appears for long libraries.
class DocumentPickerSheet extends StatefulWidget {
  const DocumentPickerSheet({
    super.key,
    required this.documents,
    required this.title,
  });
  final List<ScannedDocument> documents;
  final String title;

  /// Libraries longer than this get a filter field.
  static const filterThreshold = 8;

  static Future<ScannedDocument?> show(
    BuildContext context,
    List<ScannedDocument> documents, {
    required String title,
  }) => showModalBottomSheet<ScannedDocument>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DocumentPickerSheet(documents: documents, title: title),
  );

  @override
  State<DocumentPickerSheet> createState() => _DocumentPickerSheetState();
}

class _DocumentPickerSheetState extends State<DocumentPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final d in widget.documents)
        if (q.isEmpty || d.title.toLowerCase().contains(q)) d,
    ];
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Semantics(
                  header: true,
                  child: Text(widget.title, style: theme.textTheme.titleLarge),
                ),
              ),
              if (widget.documents.length > DocumentPickerSheet.filterThreshold)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search documents',
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
              Flexible(
                child: shown.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No matching documents',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final doc = shown[i];
                          return ListTile(
                            key: ValueKey('pick-${doc.id}'),
                            leading: _Thumb(doc),
                            title: Text(
                              doc.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.of(context).pop(doc),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb(this.doc);
  final ScannedDocument doc;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget fallback() => Icon(
      Icons.description_outlined,
      color: scheme.onSurfaceVariant,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 40,
        height: 52,
        child: ColoredBox(
          color: scheme.surfaceContainerHighest,
          child: doc.imagePaths.isEmpty
              ? fallback()
              : Image.file(
                  File(doc.imagePaths.first),
                  fit: BoxFit.cover,
                  cacheWidth: 120,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) => fallback(),
                ),
        ),
      ),
    );
  }
}

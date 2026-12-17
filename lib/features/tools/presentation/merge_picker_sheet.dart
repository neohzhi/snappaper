import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// Choose two or more documents to merge. The order they are ticked in is
/// the order of their pages in the result, and each tick shows its number.
/// Returns the chosen document ids in that order.
class MergePickerSheet extends StatefulWidget {
  const MergePickerSheet({super.key, required this.documents});
  final List<ScannedDocument> documents;

  static Future<List<String>?> show(
    BuildContext context,
    List<ScannedDocument> documents,
  ) => showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => MergePickerSheet(documents: documents),
  );

  @override
  State<MergePickerSheet> createState() => _MergePickerSheetState();
}

class _MergePickerSheetState extends State<MergePickerSheet> {
  final List<String> _picked = [];

  void _toggle(String id) => setState(() {
    if (!_picked.remove(id)) _picked.add(id);
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canMerge = _picked.length >= 2;
    return SafeArea(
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
                child: Text(
                  'Merge documents',
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.documents.length,
                itemBuilder: (context, i) {
                  final doc = widget.documents[i];
                  final order = _picked.indexOf(doc.id);
                  final checked = order >= 0;
                  return CheckboxListTile(
                    key: ValueKey('merge-${doc.id}'),
                    value: checked,
                    onChanged: (_) => _toggle(doc.id),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      doc.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    secondary: checked
                        ? Semantics(
                            label: 'Merge position ${order + 1}',
                            excludeSemantics: true,
                            child: CircleAvatar(
                              radius: 14,
                              backgroundColor: theme.colorScheme.primary,
                              foregroundColor: theme.colorScheme.onPrimary,
                              child: Text('${order + 1}'),
                            ),
                          )
                        : null,
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.merge_type),
                  label: Text(
                    canMerge ? 'Merge ${_picked.length}' : 'Pick two or more',
                  ),
                  onPressed: canMerge
                      ? () =>
                            Navigator.of(context).pop(List<String>.of(_picked))
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

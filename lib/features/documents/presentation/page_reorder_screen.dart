import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Drag pages into a new order. Pops `true` once the new order is saved.
class PageReorderScreen extends ConsumerStatefulWidget {
  final ScannedDocument document;

  const PageReorderScreen({super.key, required this.document});

  @override
  ConsumerState<PageReorderScreen> createState() => _PageReorderScreenState();
}

class _PageReorderScreenState extends ConsumerState<PageReorderScreen> {
  late final StorageService _storage = ref.read(storageServiceProvider);
  late final List<int> _order;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _order = List<int>.generate(widget.document.imagePaths.length, (i) => i);
  }

  bool get _changed {
    for (var i = 0; i < _order.length; i++) {
      if (_order[i] != i) return true;
    }
    return false;
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await _storage.replacePages(widget.document, List<int>.of(_order));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnack.show(context, 'Could not save order: ${friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) => DiscardGuard(
    dirty: _changed,
    busy: _busy,
    message: 'The new page order will not be saved.',
    child: _buildScreen(context),
  );

  Widget _buildScreen(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final paths = widget.document.imagePaths;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reorder pages'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: _changed && !_busy ? _save : null,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(minHeight: 3),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Press and drag a page to move it.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              buildDefaultDragHandles: false,
              itemCount: _order.length,
              proxyDecorator: (child, _, animation) => Material(
                color: Colors.transparent,
                elevation: 8,
                borderRadius: BorderRadius.circular(20),
                child: child,
              ),
              onReorderStart: (_) => HapticFeedback.mediumImpact(),
              // onReorderItem already accounts for the removed item, so newIndex
              // can be used as-is.
              onReorderItem: _busy
                  ? (_, _) {}
                  : (oldIndex, newIndex) {
                      setState(() {
                        _order.insert(newIndex, _order.removeAt(oldIndex));
                      });
                    },
              itemBuilder: (context, position) {
                final original = _order[position];
                return Padding(
                  key: ValueKey(original),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ReorderableDelayedDragStartListener(
                    index: position,
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 48,
                            height: 64,
                            child: DocThumbnail(
                              path: paths[original],
                              cacheWidth: 200,
                            ),
                          ),
                        ),
                        title: Text(
                          'Page ${position + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: position != original
                            ? Text('was page ${original + 1}')
                            : null,
                        trailing: Icon(
                          Icons.drag_indicator,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

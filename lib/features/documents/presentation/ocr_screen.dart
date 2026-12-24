import 'dart:async';

import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/features/ocr/application/ocr_language_controller.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/skeleton.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/core/utils/friendly_error.dart';

/// Shows (and lets the user edit) the text recognised in a document.
/// Pops `true` when text was saved so the caller can refresh.
class OcrScreen extends ConsumerStatefulWidget {
  const OcrScreen({super.key, required this.document});
  final ScannedDocument document;

  @override
  ConsumerState<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends ConsumerState<OcrScreen> {
  late final OcrService _ocr = ref.read(ocrServiceProvider);
  late final StorageService _storage = ref.read(storageServiceProvider);
  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<({int words, int chars})> _counts = ValueNotifier((
    words: 0,
    chars: 0,
  ));
  String _lastText = '';

  /// Shared, remembered choice; build() watches it.
  OcrLanguage get _language => ref.read(ocrLanguageProvider);

  bool _running = false;
  bool _dirty = false;
  bool _popping = false;
  String? _error;
  int _page = 0;
  int _total = 0;

  void _updateCounts() {
    final text = _controller.text;
    if (text == _lastText) return;
    _lastText = text;
    final words = text.isEmpty
        ? 0
        : text.trim().isEmpty
        ? 0
        : text.trim().split(RegExp(r'\s+')).length;
    _counts.value = (words: words, chars: text.length);
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.document.ocrText;
    if (existing != null) _controller.text = existing;
    _updateCounts();
    if (existing == null) {
      // Not during initState: _run() calls setState.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _run();
      });
    }
    _controller.addListener(_updateCounts);
  }

  @override
  void dispose() {
    _controller.removeListener(_updateCounts);
    _controller.dispose();
    _counts.dispose();
    super.dispose();
  }

  Future<bool> _confirmDiscardEdits() async {
    if (!_dirty) return true;
    final ok = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Discard your edits?'),
        content: const Text(
          'Scanning again replaces the text you edited on this screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Scan again'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _popSafely() async {
    if (_popping) return;
    _popping = true;
    try {
      if (_dirty && !await _save()) return;
      if (mounted) Navigator.pop(context);
    } finally {
      _popping = false;
    }
  }

  Future<void> _run({bool confirm = false}) async {
    if (_running || _popping) return;
    if (confirm && !await _confirmDiscardEdits()) return;
    if (!mounted) return;
    setState(() {
      _running = true;
      _error = null;
      _page = 0;
      _total = widget.document.imagePaths.length;
    });
    try {
      final text = await _ocr.recognize(
        widget.document.imagePaths,
        language: _language,
        onProgress: (page, total) {
          if (!mounted) return;
          setState(() {
            _page = page;
            _total = total;
          });
        },
      );
      if (!mounted) return;
      await _storage.saveOcrText(widget.document.id, text);
      if (!mounted) return;
      setState(() {
        _controller.text = text;
        _dirty = false;
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = 'Text recognition failed. ${friendlyError(e)}';
      });
    }
  }

  /// False, with a notice, when the text could not be saved: the screen then
  /// stays open so the edits are not lost.
  Future<bool> _save() async {
    try {
      await _storage.saveOcrText(widget.document.id, _controller.text);
    } catch (e) {
      if (mounted) {
        AppSnack.show(context, 'Could not save the text. Please try again.');
      }
      return false;
    }
    _dirty = false;
    return true;
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _controller.text));
    if (!mounted) return;
    AppSnack.show(context, 'Text copied');
  }

  Future<void> _share() async {
    try {
      final ok = await FileShare.shareText(
        _controller.text,
        subject: widget.document.title,
      );
      if (!ok && mounted) AppSnack.show(context, 'There is no text to share');
    } catch (e) {
      if (mounted) AppSnack.show(context, 'Could not share the text');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(ocrLanguageProvider); // rebuild when the language changes
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasText = _controller.text.trim().isNotEmpty;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _popSafely();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Extracted text'),
          leading: BackButton(onPressed: _popSafely),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Scan text again',
              onPressed: _running ? null : () => _run(confirm: true),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          // The bottom bar (when shown) already clears the system bar.
          bottom: !(hasText && !_running),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SegmentedButton<OcrLanguage>(
                  showSelectedIcon: false,
                  segments: [
                    for (final l in OcrLanguage.values)
                      ButtonSegment(value: l, label: Text(l.label)),
                  ],
                  selected: {_language},
                  onSelectionChanged: _running
                      ? null
                      : (sel) async {
                          final next = sel.first;
                          if (next == _language) return;
                          if (!await _confirmDiscardEdits() || !mounted) return;
                          ref.read(ocrLanguageProvider.notifier).select(next);
                          unawaited(_run());
                        },
                ),
              ),
              Expanded(child: _buildBody(theme, scheme, hasText)),
            ],
          ),
        ),
        bottomNavigationBar: hasText && !_running
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _copy,
                          icon: const Icon(Icons.copy_rounded),
                          label: const Text('Copy'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _share,
                          icon: const Icon(Icons.ios_share),
                          label: const Text('Share text'),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildBody(ThemeData theme, ColorScheme scheme, bool hasText) {
    if (_running) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _total > 1 ? 'Reading page $_page of $_total…' : 'Reading text…',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Done on your device, nothing is uploaded.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            const SkeletonGroup(
              delay: Duration.zero,
              semanticsLabel: 'Reading text',
              child: SkeletonLines(count: 8),
            ),
          ],
        ),
      );
    }
    if (_error != null) {
      return _message(Icons.error_outline, 'Could not read text', _error!);
    }
    if (!hasText && !_dirty) {
      return _message(
        Icons.text_fields,
        'No text found',
        'Try the Black & white filter or a sharper, better-lit scan. If the '
            'page is in Chinese, switch the language above. Handwriting is '
            'not supported.',
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ValueListenableBuilder<({int words, int chars})>(
                valueListenable: _counts,
                builder: (_, c, _) => Text(
                  '${c.words} words · ${c.chars} characters · tap to edit',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (_) => _dirty = true,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              decoration: InputDecoration(
                filled: true,
                fillColor: scheme.surfaceContainerLow,
                contentPadding: const EdgeInsets.all(16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(IconData icon, String title, String body) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _run,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

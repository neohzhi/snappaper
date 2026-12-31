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
import 'package:snappaper/l10n/app_localizations.dart';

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
  Object? _error;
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
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx);
        return AlertDialog.adaptive(
          title: Text(l10n.ocrDiscardTitle),
          content: Text(l10n.ocrDiscardBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.commonKeepEditing),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.ocrScanAgain),
            ),
          ],
        );
      },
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
      final l10n = AppLocalizations.of(context);
      final text = await _ocr.recognize(
        widget.document.imagePaths,
        language: _language,
        pageHeader: (n) => l10n.ocrJoinPageHeader(n),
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
        _error = e;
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
        AppSnack.show(context, AppLocalizations.of(context).ocrSaveFailed);
      }
      return false;
    }
    _dirty = false;
    return true;
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _controller.text));
    if (!mounted) return;
    AppSnack.show(context, AppLocalizations.of(context).ocrTextCopied);
  }

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    try {
      final ok = await FileShare.shareText(
        _controller.text,
        subject: widget.document.title,
      );
      if (!ok && mounted) AppSnack.show(context, l10n.ocrNoTextToShare);
    } catch (e) {
      if (mounted) AppSnack.show(context, l10n.ocrShareFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
          title: Text(l10n.ocrTitle),
          leading: BackButton(onPressed: _popSafely),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: l10n.ocrRescanTooltip,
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
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: box.maxWidth),
                      child: SegmentedButton<OcrLanguage>(
                        showSelectedIcon: false,
                        segments: [
                          for (final l in OcrLanguage.values)
                            ButtonSegment(
                              value: l,
                              label: Text(
                                l.localizedLabel(l10n),
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                        ],
                        selected: {_language},
                        onSelectionChanged: _running
                            ? null
                            : (sel) async {
                                final next = sel.first;
                                if (next == _language) return;
                                if (!await _confirmDiscardEdits() || !mounted) {
                                  return;
                                }
                                ref
                                    .read(ocrLanguageProvider.notifier)
                                    .select(next);
                                unawaited(_run());
                              },
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: _buildBody(l10n, theme, scheme, hasText)),
            ],
          ),
        ),
        bottomNavigationBar: hasText && !_running
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
                  child: Builder(
                    builder: (context) {
                      final stackButtons =
                          MediaQuery.textScalerOf(context).scale(1) > 1.5;
                      final copyBtn = FilledButton.tonalIcon(
                        onPressed: _copy,
                        icon: const Icon(Icons.copy_rounded),
                        label: Text(
                          l10n.commonCopy,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                      final shareBtn = FilledButton.icon(
                        onPressed: _share,
                        icon: Icon(Icons.adaptive.share),
                        label: Text(
                          l10n.ocrShareTextButton,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                      if (stackButtons) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            shareBtn,
                            const SizedBox(height: 8),
                            copyBtn,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: copyBtn),
                          const SizedBox(width: 12),
                          Expanded(child: shareBtn),
                        ],
                      );
                    },
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildBody(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme scheme,
    bool hasText,
  ) {
    if (_running) {
      return SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 28, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _total > 1
                  ? l10n.shareReadingPage(_page, _total)
                  : l10n.ocrReadingText,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.ocrReadingDeviceNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            SkeletonGroup(
              delay: Duration.zero,
              semanticsLabel: l10n.ocrReadingSemantics,
              child: const SkeletonLines(count: 8),
            ),
          ],
        ),
      );
    }
    if (_error != null) {
      return _message(
        l10n,
        Icons.error_outline,
        l10n.ocrCouldNotRead,
        l10n.ocrFailed(friendlyErrorFor(_error!, l10n: l10n)),
      );
    }
    if (!hasText && !_dirty) {
      return _message(
        l10n,
        Icons.text_fields,
        l10n.ocrNoTextFound,
        l10n.ocrNoTextHint,
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 8),
              child: ValueListenableBuilder<({int words, int chars})>(
                valueListenable: _counts,
                builder: (_, c, _) => Text(
                  l10n.ocrStats(c.words, c.chars),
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

  Widget _message(
    AppLocalizations l10n,
    IconData icon,
    String title,
    String body,
  ) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(32),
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
              label: Text(l10n.commonTryAgain),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'dart:ui' as ui;

import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/features/adjust/domain/enhance_page.dart';
import 'package:snappaper/features/adjust/application/page_preview_controller.dart';
import 'package:snappaper/features/adjust/presentation/page_select_screen.dart';
import 'package:snappaper/features/adjust/presentation/widgets/enhance_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// What the Filter screen hands back when the user taps the tick.
class FilterResult {
  const FilterResult(this.look, this.pages);

  final String look;

  /// Indices of the pages the look is applied to.
  final Set<int> pages;
}

const _looks = <String>[
  ImageFilters.original,
  ImageFilters.auto,
  ImageFilters.bw,
  ImageFilters.gray,
];

String _lookLabel(AppLocalizations l10n, String id) => switch (id) {
  ImageFilters.auto => l10n.filterNoShadow,
  ImageFilters.bw => l10n.filterBwShort,
  ImageFilters.gray => l10n.filterGrayscale,
  _ => l10n.filterOriginal,
};

/// Pick a look (Original, No shadow, B&W, Grayscale) and the pages it goes
/// on. Every look is drawn on the page you are viewing, so you choose by
/// seeing it. Brightness, contrast and the rest live in the Adjust screen and
/// are kept when the look changes.
class FilterScreen extends ConsumerStatefulWidget {
  const FilterScreen({
    super.key,
    required this.pages,
    required this.initialIndex,
  });

  final List<EnhancePage> pages;
  final int initialIndex;

  @override
  ConsumerState<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends ConsumerState<FilterScreen> {
  /// Key of this screen's live preview (see [pagePreviewProvider]).
  late final PreviewPaths _previewKey = PreviewPaths([
    for (final p in widget.pages) p.basePath,
  ]);
  late int _index = widget.initialIndex.clamp(0, widget.pages.length - 1);
  late Set<int> _scope = {for (var i = 0; i < widget.pages.length; i++) i};

  /// Look the user tapped; null until they do.
  String? _picked;

  final Map<String, ui.Image> _thumbs = {};
  int _thumbToken = 0;

  EnhancePage get _page => widget.pages[_index];
  String get _shownLook => _picked ?? _page.current.look;

  @override
  void initState() {
    super.initState();
    // Keeps the auto-disposed preview alive for the life of this screen.
    ref.listenManual(pagePreviewProvider(_previewKey), (_, _) {});
    // Providers must not change while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
    _loadThumbs();
  }

  @override
  void dispose() {
    _thumbToken++;
    for (final t in _thumbs.values) {
      t.dispose();
    }
    super.dispose();
  }

  /// What page [i] will look like: the new look on pages that are chosen, as
  /// it is now on the others.
  PageAdjust _previewAdjust(int i) {
    final current = widget.pages[i].current;
    final picked = _picked;
    return picked != null && _scope.contains(i)
        ? current.withLook(picked)
        : current;
  }

  void _refresh() => ref
      .read(pagePreviewProvider(_previewKey).notifier)
      .request(_index, _previewAdjust(_index));

  Future<void> _loadThumbs() async {
    final token = ++_thumbToken;
    final page = _page;
    final made = <ui.Image>[];
    try {
      final base = await PageAdjuster.loadPreviewBase(
        page.basePath,
        maxSide: 320,
      );
      final next = <String, ui.Image>{};
      for (final id in _looks) {
        if (!mounted || token != _thumbToken) throw const _Stale();
        final rgba = await PageAdjuster.previewRgba(
          base,
          page.current.withLook(id),
        );
        final image = await _toImage(rgba, base.width, base.height);
        made.add(image);
        next[id] = image;
      }
      if (!mounted || token != _thumbToken) throw const _Stale();
      final old = _thumbs.values.toList();
      setState(() {
        _thumbs
          ..clear()
          ..addAll(next);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final t in old) {
          t.dispose();
        }
      });
    } catch (_) {
      // Thumbnails are decoration: on failure the tiles stay plain and the
      // big preview still works.
      for (final m in made) {
        if (!_thumbs.containsValue(m)) m.dispose();
      }
    }
  }

  static Future<ui.Image> _toImage(Uint8List rgba, int w, int h) {
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, c.complete);
    return c.future;
  }

  void _goTo(int index) {
    setState(() => _index = index);
    _refresh();
    _loadThumbs();
  }

  void _pick(String look) {
    HapticFeedback.selectionClick();
    setState(() => _picked = look);
    _refresh();
  }

  void _selectAll() {
    setState(() => _scope = {for (var i = 0; i < widget.pages.length; i++) i});
    _refresh();
  }

  Future<void> _pickPages() async {
    final chosen = await pickPages(
      context,
      thumbPaths: [for (final p in widget.pages) p.thumbPath],
      initial: _scope,
    );
    if (chosen == null || !mounted) return;
    setState(() => _scope = chosen);
    _refresh();
  }

  String? _notice(AppLocalizations l10n) {
    if (_picked == null) return null;
    final signed = _scope.where((i) => widget.pages[i].signed).length;
    if (signed == 0) return null;
    return l10n.filterSignedWarning(signed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EnhanceScaffold(
      title: l10n.commonFilter,
      preview: _previewKey,
      pageIndex: _index,
      pageCount: widget.pages.length,
      onPageChanged: _goTo,
      scopeSize: _scope.length,
      onSelectAll: _selectAll,
      onPickPages: _pickPages,
      pageIncluded: _scope.contains(_index),
      notice: _notice(l10n),
      dirty: _picked != null,
      onConfirm: () => Navigator.pop(context, FilterResult(_picked!, _scope)),
      panel: [
        SizedBox(
          height: 118 + MediaQuery.textScalerOf(context).scale(22),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 8),
            children: [
              for (final id in _looks)
                _LookTile(
                  label: _lookLabel(l10n, id),
                  image: _thumbs[id],
                  selected: _shownLook == id,
                  onTap: () => _pick(id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stale implements Exception {
  const _Stale();
}

class _LookTile extends StatelessWidget {
  const _LookTile({
    required this.label,
    required this.image,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final ui.Image? image;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 84, maxWidth: 120),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 72,
                  height: 92,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? scheme.primary : scheme.outlineVariant,
                      width: selected ? 3 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: image == null
                      ? null
                      // The whole page, as in the big preview (not a zoomed crop).
                      : ColoredBox(
                          color: Colors.white,
                          child: RawImage(
                            image: image,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

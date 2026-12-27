import 'package:snappaper/core/widgets/editor_components.dart';

import 'dart:ui' as ui;

import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/features/adjust/domain/adjust_change.dart';
import 'package:snappaper/features/adjust/domain/enhance_page.dart';
import 'package:snappaper/features/adjust/application/page_preview_controller.dart';
import 'package:snappaper/features/adjust/presentation/page_select_screen.dart';
import 'package:snappaper/features/adjust/presentation/widgets/enhance_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// What the Adjust screen hands back when the user taps the tick.
class AdjustResult {
  const AdjustResult(this.change, this.pages);

  /// Only the sliders that were moved.
  final AdjustChange change;

  /// Indices of the pages the change is applied to.
  final Set<int> pages;
}

class _ToolSpec {
  const _ToolSpec(this.tool, this.icon, {this.bipolar = false});

  final AdjustTool tool;
  final IconData icon;

  /// Runs from -100 to +100 (centre = untouched) instead of 0 to 100.
  final bool bipolar;

  String label(AppLocalizations l10n) => switch (tool) {
    AdjustTool.brightness => l10n.adjustBrightness,
    AdjustTool.contrast => l10n.adjustContrast,
    AdjustTool.sharpness => l10n.adjustSharpness,
    AdjustTool.shadow => l10n.adjustShadows,
    AdjustTool.glare => l10n.adjustGlare,
    AdjustTool.showThrough => l10n.adjustShowThrough,
  };

  String hint(AppLocalizations l10n) => switch (tool) {
    AdjustTool.brightness => l10n.adjustBrightnessDesc,
    AdjustTool.contrast => l10n.adjustContrastDesc,
    AdjustTool.sharpness => l10n.adjustSharpnessDesc,
    AdjustTool.shadow => l10n.adjustShadowsDesc,
    AdjustTool.glare => l10n.adjustGlareDesc,
    AdjustTool.showThrough => l10n.adjustShowThroughDesc,
  };
}

const _specs = <_ToolSpec>[
  _ToolSpec(AdjustTool.brightness, Icons.light_mode_outlined, bipolar: true),
  _ToolSpec(AdjustTool.contrast, Icons.contrast, bipolar: true),
  _ToolSpec(AdjustTool.sharpness, Icons.deblur),
  _ToolSpec(AdjustTool.shadow, Icons.tonality),
  _ToolSpec(AdjustTool.glare, Icons.flare),
  _ToolSpec(AdjustTool.showThrough, Icons.layers_outlined),
];

/// Tone sliders for the chosen pages: brightness, contrast, sharpness and
/// shadow / glare / show-through removal. A page keeps its own filter; only
/// the sliders you move are written to the chosen pages. The preview is
/// rendered on a downscaled copy in the background, so sliders stay smooth.
class AdjustScreen extends ConsumerStatefulWidget {
  const AdjustScreen({
    super.key,
    required this.pages,
    required this.initialIndex,
  });

  final List<EnhancePage> pages;
  final int initialIndex;

  @override
  ConsumerState<AdjustScreen> createState() => _AdjustScreenState();
}

class _AdjustScreenState extends ConsumerState<AdjustScreen> {
  /// Key of this screen's live preview (see [pagePreviewProvider]).
  late final PreviewPaths _previewKey = PreviewPaths([
    for (final p in widget.pages) p.basePath,
  ]);
  late int _index = widget.initialIndex.clamp(0, widget.pages.length - 1);
  late Set<int> _scope = {for (var i = 0; i < widget.pages.length; i++) i};
  AdjustTool _tool = AdjustTool.brightness;

  /// Sliders the user moved, with their value.
  final Map<AdjustTool, double> _moved = {};

  EnhancePage get _page => widget.pages[_index];
  _ToolSpec get _spec => _specs.firstWhere((s) => s.tool == _tool);

  @override
  void initState() {
    super.initState();
    // Keeps the auto-disposed preview alive for the life of this screen.
    ref.listenManual(pagePreviewProvider(_previewKey), (_, _) {});
    // Providers must not change while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  PageAdjust _previewAdjust(int i) {
    final current = widget.pages[i].current;
    return _moved.isNotEmpty && _scope.contains(i)
        ? AdjustChange(_moved).applyTo(current)
        : current;
  }

  void _refresh() => ref
      .read(pagePreviewProvider(_previewKey).notifier)
      .request(
        _index,
        _previewAdjust(_index),
        // Compare shows the page as it is now (filter included), not the raw
        // photo, so the effect of the sliders alone is what changes.
        baseline: _page.current,
      );

  double _valueOf(AdjustTool t) =>
      _moved[t] ?? AdjustChange.read(_page.current, t);

  /// Where a slider rests when it is "off" on the page being viewed.
  double _defaultOf(AdjustTool t) => t == AdjustTool.shadow
      ? PageAdjust.forLook(_page.current.look).shadow
      : 0;

  String _label(_ToolSpec s, double v) {
    final n = (v * 100).round();
    if (!s.bipolar) return '$n%';
    return n > 0 ? '+$n' : '$n';
  }

  void _set(AdjustTool t, double v) {
    final spec = _specs.firstWhere((s) => s.tool == t);
    if (spec.bipolar && v.abs() < 0.03) v = 0; // easy to land back on centre
    setState(() => _moved[t] = v);
    _refresh();
  }

  void _resetAll() {
    setState(_moved.clear);
    _refresh();
  }

  void _goTo(int index) {
    setState(() => _index = index);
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final spec = _spec;
    final specLabel = spec.label(l10n);
    final value = _valueOf(_tool);

    return EnhanceScaffold(
      title: l10n.commonAdjust,
      preview: _previewKey,
      pageIndex: _index,
      pageCount: widget.pages.length,
      onPageChanged: _goTo,
      scopeSize: _scope.length,
      onSelectAll: _selectAll,
      onPickPages: _pickPages,
      pageIncluded: _scope.contains(_index),
      dirty: _moved.isNotEmpty,
      // What the selected adjustment does: shown briefly, then fades away.
      hint: spec.hint(l10n),
      hintKey: _tool,
      onConfirm: () =>
          Navigator.pop(context, AdjustResult(AdjustChange(_moved), _scope)),
      extraAction: _moved.isEmpty
          ? null
          : EditorActionPill(
              icon: Icons.restart_alt,
              label: l10n.commonReset,
              onTap: _resetAll,
            ),
      panel: [
        SizedBox(
          height: 78,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
            children: [
              for (final s in _specs)
                _ToolChip(
                  spec: s,
                  label: s.label(l10n),
                  selected: s.tool == _tool,
                  changed: _moved.containsKey(s.tool),
                  onTap: () => setState(() => _tool = s.tool),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 12, 0),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  specLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge,
                ),
              ),
              const Spacer(),
              Text(
                _label(spec, value),
                style: text.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.adjustResetToolTooltip(specLabel),
                icon: const Icon(Icons.restart_alt, size: 20),
                onPressed: value == _defaultOf(_tool)
                    ? null
                    : () => _set(_tool, _defaultOf(_tool)),
              ),
            ],
          ),
        ),
        Slider(
          value: value.clamp(spec.bipolar ? -1.0 : 0.0, 1.0),
          min: spec.bipolar ? -1 : 0,
          max: 1,
          semanticFormatterCallback: (v) => '$specLabel ${_label(spec, v)}',
          onChanged: (v) => _set(_tool, v),
        ),
      ],
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.spec,
    required this.label,
    required this.selected,
    required this.changed,
    required this.onTap,
  });

  final _ToolSpec spec;
  final String label;
  final bool selected;
  final bool changed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 84, maxWidth: 120),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 46,
                      height: 36,
                      decoration: BoxDecoration(
                        color: selected
                            ? scheme.primaryContainer
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        spec.icon,
                        size: 22,
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    if (changed)
                      PositionedDirectional(
                        end: 4,
                        top: 2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: scheme.surface,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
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

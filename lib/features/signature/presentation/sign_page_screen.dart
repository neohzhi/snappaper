import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:snappaper/core/imaging/processing/signature_stamper.dart';
import 'package:snappaper/features/signature/data/signature_store.dart';
import 'package:snappaper/features/signature/presentation/signature_pad_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Place a saved signature on a page: drag to move, pinch (or drag the corner
/// handle) to resize and rotate. Pops with a list of [SignaturePlacement]s (one per
/// signature on the page), or null when cancelled. Several can be added. The page is only changed by whoever receives the placement.
class SignPageScreen extends ConsumerStatefulWidget {
  const SignPageScreen({super.key, required this.pagePath});

  final String pagePath;

  @override
  ConsumerState<SignPageScreen> createState() => _SignPageScreenState();
}

/// One signature laid on the page. Position, size and rotation are relative
/// to the page, like [SignaturePlacement].
class _Placed {
  _Placed({
    required this.id,
    required this.signature,
    required this.aspect,
    required this.cx,
    required this.cy,
    required this.width,
  });

  final int id;
  final SavedSignature signature;

  /// Width / height of the signature picture.
  final double aspect;
  double cx, cy, width;
  double rotation = 0;
}

class _SignPageScreenState extends ConsumerState<SignPageScreen> {
  static const double _minWidth = 0.08, _maxWidth = 0.8;
  static const double _touchPad = 18;

  late final SignatureStore _store = ref.read(signatureStoreProvider);
  final GlobalKey _pageKey = GlobalKey();

  List<SavedSignature> _sigs = const [];
  final Map<String, double> _aspects = {};
  bool _loading = true;
  double _pageAspect = 210 / 297;

  /// Every signature on the page, in the order it was added.
  final List<_Placed> _placed = [];
  int _nextId = 0;

  /// The user changed something after the first signature was dropped in, so
  /// closing asks first.
  bool _edited = false;

  /// The one showing its outline, delete cross and resize dot; null when the
  /// user tapped empty space.
  int? _activeId;

  _Placed? get _active {
    for (final p in _placed) {
      if (p.id == _activeId) return p;
    }
    return null;
  }

  // Snapshots taken when a gesture starts.
  double _startWidth = 0, _startRotation = 0;
  Offset _handleCenter = Offset.zero;
  double _handleStartLength = 1, _handleStartAngle = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      buffer = await ui.ImmutableBuffer.fromFilePath(widget.pagePath);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width > 0 && descriptor.height > 0) {
        _pageAspect = descriptor.width / descriptor.height;
      }
    } catch (_) {
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }
    final sigs = await _store.list();
    if (!mounted) return;
    setState(() {
      _sigs = sigs;
      _loading = false;
    });
    if (sigs.isEmpty) {
      await _createNew(first: true);
    } else {
      await _addPlacement(sigs.first, initial: true);
    }
  }

  Future<double> _aspectOf(SavedSignature s) async {
    final known = _aspects[s.path];
    if (known != null) return known;
    var aspect = 3.0;
    try {
      final image = await decodeImageFromList(await File(s.path).readAsBytes());
      if (image.height > 0) aspect = image.width / image.height;
      image.dispose();
    } catch (_) {}
    return _aspects[s.path] = aspect;
  }

  /// Puts another copy of [s] on the page and makes it the active one.
  /// Tapping the same saved signature again adds one more.
  Future<void> _addPlacement(SavedSignature s, {bool initial = false}) async {
    final aspect = await _aspectOf(s);
    if (!mounted) return;
    final n = _placed.length;
    setState(() {
      final placed = _Placed(
        id: _nextId++,
        signature: s,
        aspect: aspect,
        // Each new one lands a little higher so it never hides the last one.
        cx: 0.70,
        cy: (0.86 - 0.09 * (n % 8)).clamp(0.1, 0.9),
        width: _active?.width ?? 0.34,
      );
      _placed.add(placed);
      _activeId = placed.id;
      if (!initial) _edited = true;
    });
  }

  void _removePlacement(_Placed p) {
    setState(() {
      _placed.remove(p);
      if (_activeId == p.id) _activeId = null;
      _edited = true;
    });
  }

  void _deactivate() {
    if (_activeId != null) setState(() => _activeId = null);
  }

  Future<void> _reloadSignatures() async {
    final sigs = await _store.list();
    if (mounted) setState(() => _sigs = sigs);
  }

  bool _modalOpen = false;

  Future<void> _createNew({bool first = false}) async {
    if (_modalOpen) return;
    if (_sigs.length >= SignatureStore.maxSignatures) {
      AppSnack.show(context, AppLocalizations.of(context).sigMaxLimitSnack);
      return;
    }
    _modalOpen = true;
    try {
      final saved = await Navigator.of(context).push<SavedSignature>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const SignaturePadScreen(),
        ),
      );
      if (!mounted) return;
      if (saved == null) {
        if (first && _sigs.isEmpty) Navigator.pop(context); // nothing to place
        return;
      }
      await _reloadSignatures();
      await _addPlacement(saved);
    } finally {
      _modalOpen = false;
    }
  }

  Future<void> _delete(SavedSignature s) async {
    if (_modalOpen) return;
    _modalOpen = true;
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final l10n = AppLocalizations.of(ctx);
          return AlertDialog(
            title: Text(l10n.sigDeleteTitle),
            content: Text(l10n.sigDeleteBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.commonDelete),
              ),
            ],
          );
        },
      );
      if (ok != true) return;
      await _store.delete(s);
      await _reloadSignatures();
      if (!mounted) return;
      setState(() {
        // The file is gone, so copies of it can't be stamped any more.
        _placed.removeWhere((p) => p.signature.path == s.path);
        if (_active == null) _activeId = null;
        _edited = true;
      });
    } finally {
      _modalOpen = false;
    }
  }

  void _done() {
    if (_placed.isEmpty) return;
    Navigator.pop(context, [
      for (final p in _placed)
        SignaturePlacement(
          signaturePath: p.signature.path,
          cx: p.cx,
          cy: p.cy,
          width: p.width,
          rotation: p.rotation,
        ),
    ]);
  }

  double _wrap(double a) {
    while (a > math.pi) {
      a -= 2 * math.pi;
    }
    while (a < -math.pi) {
      a += 2 * math.pi;
    }
    return a;
  }

  /// Snaps to upright when the signature is nearly level.
  double _snap(double a) {
    final w = _wrap(a);
    return w.abs() < 0.05 ? 0 : w;
  }

  void _onBodyStart(_Placed p) {
    // Touching a signature selects it, so it can be dragged straight away.
    if (_activeId != p.id) setState(() => _activeId = p.id);
    _startWidth = p.width;
    _startRotation = p.rotation;
  }

  void _onBodyUpdate(_Placed p, ScaleUpdateDetails d, double w, double h) {
    setState(() {
      _edited = true;
      p.cx = (p.cx + d.focalPointDelta.dx / w).clamp(0.0, 1.0);
      p.cy = (p.cy + d.focalPointDelta.dy / h).clamp(0.0, 1.0);
      // A single finger only moves; two fingers also resize and rotate.
      if (d.scale != 1.0 || d.rotation != 0.0) {
        p.width = (_startWidth * d.scale).clamp(_minWidth, _maxWidth);
        p.rotation = _snap(_startRotation + d.rotation);
      }
    });
  }

  void _onHandleStart(_Placed p, Offset global) {
    final box = _pageKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    _handleCenter = box.localToGlobal(
      Offset(p.cx * box.size.width, p.cy * box.size.height),
    );
    final v = global - _handleCenter;
    _handleStartLength = math.max(1.0, v.distance);
    _handleStartAngle = v.direction;
    _startWidth = p.width;
    _startRotation = p.rotation;
  }

  void _onHandleUpdate(_Placed p, Offset global) {
    final v = global - _handleCenter;
    setState(() {
      _edited = true;
      p.width = (_startWidth * v.distance / _handleStartLength).clamp(
        _minWidth,
        _maxWidth,
      );
      p.rotation = _snap(_startRotation + (v.direction - _handleStartAngle));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final active = _active;
    if (_loading) {
      return Scaffold(
        backgroundColor: EditorColors.of(context).stage,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return EditorScaffold(
      title: _placed.length > 1
          ? l10n.sigPageTitleCount(_placed.length)
          : l10n.sigPageTitle,
      dirty: _edited && _placed.isNotEmpty,
      discardMessage: l10n.sigDiscardPlacedMsg,
      onConfirm: _placed.isEmpty ? null : _done,
      leading: [
        EditorActionPill(
          icon: Icons.straighten,
          label: l10n.sigStraighten,
          onTap: active != null && active.rotation != 0
              ? () => setState(() {
                  active.rotation = 0;
                  _edited = true;
                })
              : null,
        ),
      ],
      trailing: [
        EditorActionPill(
          icon: Icons.delete_outline,
          label: l10n.commonRemove,
          onTap: active == null ? null : () => _removePlacement(active),
        ),
      ],
      stage: GestureDetector(
        // Tapping anywhere that is not a signature hides the outlines.
        // Signatures sit inside and win their own taps.
        behavior: HitTestBehavior.opaque,
        onTap: _deactivate,
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                // Bottom room so the page rests above the floating pill row.
                padding: const EdgeInsets.fromLTRB(
                  12,
                  8,
                  12,
                  4 + EditorScaffold.pillRowHeight,
                ),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _pageAspect,
                    child: _buildPaper(scheme),
                  ),
                ),
              ),
            ),
            // Shows briefly, then fades away so it never sits on top of the
            // page. It returns, again briefly, when the hint changes (a
            // signature gets selected / deselected).
            EditorStageHint(
              text: active == null
                  ? l10n.sigHintTapToEdit
                  : l10n.sigHintDragResize,
            ),
          ],
        ),
      ),
      sheet: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 0),
          child: SizedBox(
            height: math.max(
              64.0,
              40 + MediaQuery.textScalerOf(context).scale(16) * 1.4,
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _NewTile(onTap: _createNew),
                for (final s in _sigs)
                  _SignatureTile(
                    signature: s,
                    selected: active?.signature.path == s.path,
                    onTap: () => _addPlacement(s),
                    onDelete: () => _delete(s),
                  ),
              ],
            ),
          ),
        ),
        EditorSliderHeader(
          label: l10n.sigSizeLabel,
          value: '${(((active?.width ?? 0.34)) * 100).round()}%',
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 4),
          child: Slider(
            value: (active?.width ?? 0.34).clamp(_minWidth, _maxWidth),
            min: _minWidth,
            max: _maxWidth,
            semanticFormatterCallback: (v) =>
                l10n.sigSizeSemantics((v * 100).round()),
            // Disabled until a signature is selected.
            onChanged: active == null
                ? null
                : (v) => setState(() {
                    active.width = v;
                    _edited = true;
                  }),
          ),
        ),
      ],
    );
  }

  Widget _buildPaper(ColorScheme scheme) {
    // The active one is drawn last so its cross and dot are never covered.
    final ordered = [
      ..._placed.where((p) => p.id != _activeId),
      ..._placed.where((p) => p.id == _activeId),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth, h = c.maxHeight;
          return Stack(
            key: _pageKey,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Image.file(
                  File(widget.pagePath),
                  fit: BoxFit.fill,
                  cacheWidth: 1800,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) =>
                      const Center(child: Icon(Icons.broken_image_outlined)),
                ),
              ),
              for (final p in ordered)
                _buildSignature(scheme, p, p.id == _activeId, w, h),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSignature(
    ColorScheme scheme,
    _Placed p,
    bool active,
    double w,
    double h,
  ) {
    final sigW = p.width * w;
    final sigH = sigW / p.aspect;
    const handleBox = 48.0, handleDot = 26.0;
    return Positioned(
      key: ValueKey(p.id),
      left: p.cx * w - sigW / 2 - _touchPad,
      top: p.cy * h - sigH / 2 - _touchPad,
      width: sigW + 2 * _touchPad,
      height: sigH + 2 * _touchPad,
      child: Transform.rotate(
        angle: p.rotation,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (!active) setState(() => _activeId = p.id);
                },
                onScaleStart: (_) => _onBodyStart(p),
                onScaleUpdate: (d) => _onBodyUpdate(p, d, w, h),
                child: Padding(
                  padding: const EdgeInsets.all(_touchPad),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: active ? scheme.primary : Colors.transparent,
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Image.file(
                      File(p.signature.path),
                      fit: BoxFit.contain,
                      cacheWidth: 600,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ),
            ),
            if (active) ...[
              // Cross, top right: takes this signature off the page.
              Positioned(
                right: _touchPad - handleBox / 2,
                top: _touchPad - handleBox / 2,
                width: handleBox,
                height: handleBox,
                child: Semantics(
                  button: true,
                  label: AppLocalizations.of(context)
                      .sigDeleteFromPageSemantics,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _removePlacement(p),
                    child: Center(
                      child: Container(
                        width: handleDot,
                        height: handleDot,
                        decoration: BoxDecoration(
                          color: scheme.error,
                          shape: BoxShape.circle,
                          border: Border.all(color: scheme.onError, width: 2),
                        ),
                        child: Icon(
                          Icons.close,
                          size: 14,
                          color: scheme.onError,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Corner handle: drag to resize and rotate around the centre.
              Positioned(
                right: _touchPad - handleBox / 2,
                bottom: _touchPad - handleBox / 2,
                width: handleBox,
                height: handleBox,
                child: Semantics(
                  label: AppLocalizations.of(context).sigResizeRotateSemantics,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (d) => _onHandleStart(p, d.globalPosition),
                    onPanUpdate: (d) => _onHandleUpdate(p, d.globalPosition),
                    child: Center(
                      child: Container(
                        width: handleDot,
                        height: handleDot,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: scheme.onPrimary, width: 2),
                        ),
                        child: Icon(
                          Icons.open_in_full,
                          size: 13,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NewTile extends StatelessWidget {
  const _NewTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Semantics(
        button: true,
        label: l10n.sigDrawNewSemantics,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 84,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outline),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.draw_outlined, color: scheme.primary),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.commonNew,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: scheme.primary),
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

class _SignatureTile extends StatelessWidget {
  const _SignatureTile({
    required this.signature,
    required this.selected,
    required this.onTap,
    required this.onDelete,
  });

  final SavedSignature signature;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Semantics(
        button: true,
        selected: selected,
        label: l10n.sigSavedSemantics,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              Container(
                width: 112,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? scheme.primary : scheme.outlineVariant,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: Image.file(
                  File(signature.path),
                  fit: BoxFit.contain,
                  cacheWidth: 300,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: InkResponse(
                  onTap: onDelete,
                  radius: 24,
                  child: Tooltip(
                    message: l10n.sigDeleteTooltip,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          width: 22,
                          height: 22,
                          margin: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

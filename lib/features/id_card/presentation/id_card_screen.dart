import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';
import 'dart:io';

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/features/crop/presentation/crop_screen.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/id_card/domain/id_card.dart';
import 'package:snappaper/features/id_card/presentation/widgets/watermark_band.dart';
import 'package:snappaper/features/id_card/presentation/widgets/watermark_card.dart';
import 'package:snappaper/features/id_card/presentation/widgets/watermark_sheet.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/scan/presentation/camera_scan_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Step 1: pick a card type. Pops the finished [ScannedDocument].
class IdCardScreen extends StatefulWidget {
  const IdCardScreen({super.key});

  @override
  State<IdCardScreen> createState() => _IdCardScreenState();
}

class _IdCardScreenState extends State<IdCardScreen> {
  bool _opening = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.idCardScreenTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 24),
        children: [
          Text(
            l10n.idCardScreenIntro,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          for (final t in IdTemplate.all)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(t.icon, color: scheme.onPrimaryContainer),
                  ),
                  title: Text(
                    t.localizedName(l10n),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    t.sides.length == 1
                        ? l10n.idHintOneSide(
                            t.widthMm.round(),
                            t.heightMm.round(),
                          )
                        : l10n.idHintTwoSides(
                            t.widthMm.round(),
                            t.heightMm.round(),
                          ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _opening
                      ? null
                      : () async {
                          _opening = true;
                          try {
                            final doc = await Navigator.of(context)
                                .push<ScannedDocument>(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        IdCaptureScreen(template: t),
                                  ),
                                );
                            if (doc != null && context.mounted) {
                              Navigator.pop(context, doc);
                            }
                          } finally {
                            _opening = false;
                          }
                        },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Step 2: capture every side, preview the page, create the document.
class IdCaptureScreen extends ConsumerStatefulWidget {
  const IdCaptureScreen({super.key, required this.template});
  final IdTemplate template;

  @override
  ConsumerState<IdCaptureScreen> createState() => _IdCaptureScreenState();
}

class _IdCaptureScreenState extends ConsumerState<IdCaptureScreen> {
  late final CaptureService _capture = ref.read(captureServiceProvider);
  late final StorageService _storage = ref.read(storageServiceProvider);

  late final List<String?> _sides = List<String?>.filled(
    widget.template.sides.length,
    null,
  );
  late final List<String?> _rawSources = List<String?>.filled(
    widget.template.sides.length,
    null,
  );
  late final List<Quad?> _quads = List<Quad?>.filled(
    widget.template.sides.length,
    null,
  );
  bool _enhance = true;
  bool _watermark = false;
  String _watermarkText = IdWatermark.suggestions.first;
  bool _busy = false;
  bool _modalOpen = false;
  String? _busyLabel;

  IdTemplate get _t => widget.template;
  AppLocalizations get _l10n => AppLocalizations.of(context);
  List<String> _sidesLoc(AppLocalizations l10n) => _t.localizedSides(l10n);
  bool get _complete => _sides.every((s) => s != null);

  void _snack(String m) {
    if (!mounted) return;
    AppSnack.show(context, m);
  }

  /// Our own camera: card-shaped frame, live outline, automatic crop to the
  /// card. Fills [sideIndexes] in order.
  Future<void> _openCamera(List<int> sideIndexes) async {
    if (_busy || _modalOpen) return;
    _modalOpen = true;
    Object? result;
    final sides = _sidesLoc(_l10n);
    try {
      result = await Navigator.of(context).push<Object?>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => CameraScanScreen(
            mode: ScanMode.idCard,
            pageLimit: sideIndexes.length,
            sideLabels: [for (final i in sideIndexes) sides[i]],
            guideAspect: _t.widthMm / _t.heightMm,
          ),
        ),
      );
    } finally {
      _modalOpen = false;
    }
    if (!mounted || result == null) return;
    if (result is List<ProcessedPage>) {
      final pages = result;
      setState(() {
        for (var k = 0; k < sideIndexes.length && k < pages.length; k++) {
          final idx = sideIndexes[k];
          final page = pages[k];
          // The cropped, unfiltered card: it is enhanced once, in _create.
          _sides[idx] = page.original;
          _rawSources[idx] = page.source ?? page.original;
          _quads[idx] = page.quad;
        }
      });
      if (pages.any((p) => p.quad == null)) {
        _snack(_l10n.idCropAutoFailed);
      }
      if (result.length < sideIndexes.length) {
        _snack(_l10n.idOnlyOneSideCaptured(result.length));
      }
    } else if (result == CameraScanExit.gallery) {
      await _gallery(sideIndexes.first);
    }
  }

  Future<void> _scan(int i) => _openCamera([i]);

  Future<void> _scanBoth() =>
      _openCamera([for (var i = 0; i < _t.sides.length; i++) i]);

  Future<void> _gallery(int i) async {
    if (_busy || _modalOpen) return;
    _modalOpen = true;
    try {
      final paths = await _capture.pickFromGallery();
      if (paths.isEmpty) return;
      // Same as the camera: find the card and crop it right away. The user
      // can still fine-tune by tapping the picture.
      await _cropAndStore(i, paths.first);
    } catch (e) {
      if (mounted) {
        _snack(_l10n.idOpenGalleryFailed(friendlyErrorFor(e, l10n: _l10n)));
      }
    } finally {
      _modalOpen = false;
    }
  }

  /// Opens the crop editor for side [i] (tap on the picture). Always starts
  /// from the untouched photo, with the previous frame pre-selected, so the
  /// crop is non-destructive.
  Future<void> _editCrop(int i) async {
    if (_busy || _modalOpen) return;
    final raw = _rawSources[i] ?? _sides[i];
    if (raw == null) return;
    _modalOpen = true;
    Quad? q;
    try {
      q = await Navigator.of(context).push<Quad>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => CropScreen(
            imagePath: raw,
            initialQuad: _quads[i],
            isCard: true,
            expectedAspect: _t.widthMm / _t.heightMm,
          ),
        ),
      );
    } finally {
      _modalOpen = false;
    }
    if (q == null || !mounted) return;
    await _cropAndStore(i, raw, quad: q);
  }

  /// Crops [raw] for side [i] and stores the result plus the untouched photo
  /// and the frame used. Without [quad] the card is found automatically.
  Future<void> _cropAndStore(int i, String raw, {Quad? quad}) async {
    final l10n = _l10n;
    setState(() {
      _busy = true;
      _busyLabel = l10n.idCroppingSide(_sidesLoc(l10n)[i]);
    });
    try {
      final tmp = await getTemporaryDirectory();
      final id = DateTime.now().microsecondsSinceEpoch;
      final orig = '${tmp.path}/id_side_${i}_${id}_o.jpg';
      final page = '${tmp.path}/id_side_${i}_${id}_p.jpg';
      final r = await ScanPipeline.process(
        rawPath: raw,
        originalOut: orig,
        pageOut: page,
        quad: quad,
        autoDetect: quad == null,
        filter: ImageFilters.original, // enhanced once, in _create
        isCard: true,
        expectedAspect: _t.widthMm / _t.heightMm,
      );
      if (!mounted) return;
      setState(() {
        _sides[i] = orig;
        _rawSources[i] = raw;
        _quads[i] = r.quad;
      });
      if (quad == null && !r.detected) {
        _snack(l10n.idEdgesNotFound);
      }
    } catch (e) {
      if (mounted) {
        _snack(l10n.idCropSideFailed(friendlyErrorFor(e, l10n: l10n)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _rotate(int i) async {
    if (_busy || _modalOpen) return;
    final src = _sides[i];
    if (src == null) return;
    setState(() => _busy = true);
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final out = '${tmp.path}/idside_$stamp.jpg';
      await ImageTransforms.rotate(src, out, 2);
      // The untouched photo turns with it, so tapping the card to re-crop
      // reopens the picture the right way up with the frame where it was.
      String? rawOut;
      final raw = _rawSources[i];
      if (raw != null && raw != src) {
        rawOut = '${tmp.path}/idraw_$stamp.jpg';
        await ImageTransforms.rotate(raw, rawOut, 2);
      }
      if (mounted) {
        setState(() {
          _sides[i] = out;
          if (rawOut != null) {
            _rawSources[i] = rawOut;
            final q = _quads[i];
            if (q != null) {
              // 180 degrees: every corner moves to the opposite one.
              ({double x, double y}) flip(({double x, double y}) p) =>
                  (x: 1 - p.x, y: 1 - p.y);
              _quads[i] = [flip(q[2]), flip(q[3]), flip(q[0]), flip(q[1])];
            }
          } else {
            _rawSources[i] = out;
            _quads[i] = null;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        _snack(_l10n.idRotateFailed(friendlyErrorFor(e, l10n: _l10n)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    if (!_complete || _busy) return;
    final l10n = _l10n;
    final locale = Localizations.localeOf(context);
    setState(() {
      _busy = true;
      _busyLabel = l10n.idBuildingPage;
    });
    final tmp = await getTemporaryDirectory();
    final work = Directory(
      '${tmp.path}/idcard_${DateTime.now().microsecondsSinceEpoch}',
    );
    try {
      await work.create(recursive: true);
      final sources = <String>[];
      for (var i = 0; i < _sides.length; i++) {
        var path = _sides[i]!;
        if (_enhance) {
          final out = '${work.path}/side_$i.jpg';
          try {
            await ImageFilters.apply(path, out, ImageFilters.idCard);
            path = out;
          } catch (_) {
            // Fall back to the untouched scan.
          }
        }
        sources.add(path);
      }
      final composed = await IdCardComposer.compose(
        sidePaths: sources,
        template: _t,
        outPath: '${work.path}/composed.jpg',
        watermarkText: _watermark ? _watermarkText : null,
      );
      final dateTag = safeDateLocale(locale);
      final now = DateTime.now();
      final title = l10n.idDefaultDocTitle(
        _t.localizedName(l10n),
        DateFormat.MMMd(dateTag).format(now),
        DateFormat.Hm(dateTag).format(now),
      );
      final doc = await _storage.persistNewScan(
        tempImagePaths: [composed],
        title: title,
      );
      unawaited(HapticFeedback.mediumImpact());
      if (mounted) Navigator.pop(context, doc);
    } catch (e) {
      if (mounted) {
        _snack(l10n.idCreatePageFailed(friendlyErrorFor(e, l10n: l10n)));
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    } finally {
      try {
        await work.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<void> _editWatermarkText() async {
    if (_busy || _modalOpen) return;
    _modalOpen = true;
    try {
      final text = await showWatermarkSheet(
        context,
        initial: _watermarkText,
        cardAspect: _t.widthMm / _t.heightMm,
        previewImagePath: _sides.firstWhere(
          (p) => p != null,
          orElse: () => null,
        ),
      );
      if (text != null && text.isNotEmpty && mounted) {
        setState(() {
          _watermarkText = text;
          _watermark = true;
        });
      }
    } finally {
      _modalOpen = false;
    }
  }

  void _setWatermark(bool on) {
    HapticFeedback.selectionClick();
    setState(() => _watermark = on);
  }

  @override
  Widget build(BuildContext context) => DiscardGuard(
    dirty: _sides.any((s) => s != null),
    busy: _busy,
    message: AppLocalizations.of(context).idDiscardMessage,
    child: _buildScreen(context),
  );

  Widget _buildScreen(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final remaining = _sides.where((s) => s == null).length;

    return Scaffold(
      appBar: AppBar(title: Text(_t.localizedName(l10n))),
      body: Column(
        children: [
          if (_busy)
            LinearProgressIndicator(minHeight: 3, semanticsLabel: _busyLabel),
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 16),
              children: [
                if (_t.sides.length > 1 && _sides.every((x) => x == null))
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 12),
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _scanBoth,
                      icon: const Icon(Icons.flip_outlined),
                      label: Text(l10n.idScanBothSides),
                    ),
                  ),
                for (var i = 0; i < _t.sides.length; i++) _sideCard(l10n, i),
                SwitchListTile(
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 4,
                  ),
                  value: _enhance,
                  onChanged: _busy ? null : (v) => setState(() => _enhance = v),
                  title: Text(l10n.idEnhanceColors),
                  subtitle: Text(l10n.idEnhanceColorsDesc),
                ),
                const SizedBox(height: 8),
                WatermarkCard(
                  enabled: _watermark,
                  text: _watermarkText,
                  disabled: _busy,
                  onChanged: _setWatermark,
                  onEdit: _editWatermarkText,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.idPreviewLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Center(child: SizedBox(width: 250, child: _preview(l10n))),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(12),
          child: FilledButton.icon(
            onPressed: _complete && !_busy ? _create : null,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              _complete ? l10n.idCreatePdf : l10n.idCaptureMoreSides(remaining),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sideCard(AppLocalizations l10n, int i) {
    final sides = _sidesLoc(l10n);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final path = _sides[i];
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: path == null
                        ? scheme.surfaceContainerHighest
                        : scheme.primary,
                    child: path == null
                        ? Text('${i + 1}', style: theme.textTheme.labelMedium)
                        : Icon(Icons.check, size: 16, color: scheme.onPrimary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      sides[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: path == null || _busy ? null : () => _editCrop(i),
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: _t.widthMm / _t.heightMm,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (path == null)
                          Container(
                            color: scheme.surfaceContainerHighest,
                            padding: const EdgeInsetsDirectional.all(12),
                            child: Center(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _t.icon,
                                      size: 36,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      l10n.idPlaceCardPlaceholder,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else ...[
                          Image.file(
                            File(path),
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            cacheWidth: 900,
                          ),
                          if (_watermark)
                            IgnorePointer(
                              child: CustomPaint(
                                painter: WatermarkBandPainter(
                                  text: _watermarkText,
                                ),
                              ),
                            ),
                          PositionedDirectional(
                            start: 8,
                            end: 8,
                            bottom: 8,
                            child: Align(
                              alignment: AlignmentDirectional.bottomEnd,
                              child: Container(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.crop,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        l10n.idTapToCrop,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _busy ? null : () => _scan(i),
                      icon: Icon(
                        path == null
                            ? Icons.document_scanner_outlined
                            : Icons.refresh,
                      ),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          path == null ? l10n.commonScan : l10n.commonRetake,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _gallery(i),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(l10n.commonGallery, maxLines: 1),
                      ),
                    ),
                  ),
                  if (path != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: l10n.idTurnUpsideDown,
                      onPressed: _busy ? null : () => _rotate(i),
                      icon: const Icon(Icons.rotate_right_rounded),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A4 mock-up built from the same slots the real composition uses.
  Widget _preview(AppLocalizations l10n) {
    final sides = _sidesLoc(l10n);
    final scheme = Theme.of(context).colorScheme;
    final slots = IdLayout.slots(_t);
    return AspectRatio(
      aspectRatio: IdLayout.pageW / IdLayout.pageH,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final sx = c.maxWidth / IdLayout.pageW;
            final sy = c.maxHeight / IdLayout.pageH;
            return Stack(
              children: [
                for (var i = 0; i < slots.length; i++)
                  Positioned(
                    left: slots[i][0] * sx,
                    top: slots[i][1] * sy,
                    width: slots[i][2] * sx,
                    height: slots[i][3] * sy,
                    child: WatermarkOverlay(
                      enabled: _watermark && _sides[i] != null,
                      text: _watermarkText,
                      child: _sides[i] == null
                          ? Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsetsDirectional.all(4),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  sides[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            )
                          : _CardPreview(
                              path: _sides[i]!,
                              trim: _t.trim,
                              radius:
                                  slots[i][2] *
                                  sx *
                                  _t.cornerRadiusMm /
                                  _t.widthMm,
                            ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One side as it will sit on the page: same trim and corners as
/// [IdCardComposer].
class _CardPreview extends StatelessWidget {
  const _CardPreview({
    required this.path,
    required this.trim,
    required this.radius,
  });

  final String path;
  final double trim;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: corners,
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: Transform.scale(
          scale: trim,
          child: Image.file(
            File(path),
            fit: BoxFit.cover,
            cacheWidth: 600,
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}

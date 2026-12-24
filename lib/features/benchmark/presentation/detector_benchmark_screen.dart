import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/quad_detector.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/benchmark/data/benchmark_runner.dart';
import 'package:snappaper/features/benchmark/data/benchmark_store.dart';
import 'package:snappaper/features/benchmark/data/detector_comparison.dart';
import 'package:snappaper/features/crop/presentation/crop_screen.dart';

/// Developer screen: runs every [QuadDetector] over a set of photos and scores
/// them against corners set by hand.
///
/// 1. Add the photos the detector gets wrong.
/// 2. Tap a photo and drag the corners onto the real page edges (Done saves).
/// 3. Run. Each detector is scored on corner error (as a share of the image
///    diagonal), overlap with your quad, misses and time.
class DetectorBenchmarkScreen extends StatefulWidget {
  const DetectorBenchmarkScreen({super.key});

  @override
  State<DetectorBenchmarkScreen> createState() =>
      _DetectorBenchmarkScreenState();
}

class _DetectorBenchmarkScreenState extends State<DetectorBenchmarkScreen> {
  // The run lives in [BenchmarkRunner] (it goes on when this screen is left).
  BenchmarkRunner get _r => BenchmarkRunner.instance;
  BenchmarkStore? get _store => _r.store;
  Map<BenchmarkCase, Map<String, DetectorOutcome>> get _outcomes => _r.outcomes;
  bool get _running => _r.running;
  bool _exporting = false;
  bool _importing = false;
  String? _exportProgress;

  // Browsing: filter, sort and the detector that "failed" is judged on.
  _Filter _filter = _Filter.all;
  _Sort _sort = _Sort.order;
  String? _focusId;
  final ScrollController _scroll = ScrollController();

  /// Fixed row height, so "go to photo N" can scroll to an exact offset.
  static const double _rowH = 76;
  static const double _summaryH = 132;
  static const double _barH = 104;

  String get _focus {
    final id = _focusId;
    if (id != null) return id;
    return QuadDetectors.all.any((d) => d.id == 'photo-model-first')
        ? 'photo-model-first'
        : QuadDetectors.all.first.id;
  }

  @override
  void dispose() {
    _r.removeListener(_onRunner);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _r.addListener(_onRunner);
    _r.ensureOpen();
  }

  void _onRunner() {
    if (mounted) setState(() {});
  }

  Future<void> _add() async {
    final store = _store;
    if (store == null) return;
    final files = await ImagePicker().pickMultiImage(); // full resolution
    if (files.isEmpty) return;
    await store.addPhotos([for (final f in files) f.path]);
    if (mounted) setState(() {});
  }

  /// Restores photos and hand-set corners from a zip made by Export (photos
  /// included), e.g. after the benchmark was cleared or on a new phone.
  Future<void> _importZip() async {
    final store = _store;
    if (store == null || _importing || _running) return;
    PlatformFile? picked;
    try {
      picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['zip'],
      );
    } catch (e) {
      if (mounted) AppSnack.show(context, 'Could not open the file picker: $e');
      return;
    }
    if (picked == null) return;
    final path = picked.path;
    if (path == null) {
      if (mounted) AppSnack.show(context, 'Could not read that file.');
      return;
    }
    setState(() => _importing = true);
    try {
      final n = await store.importZip(path);
      if (!mounted) return;
      AppSnack.show(
        context,
        n == 0
            ? 'Nothing to add: the zip has no new labelled photos (a '
                  'results-only export has none).'
            : 'Added $n photo${n == 1 ? '' : 's'} with their corners.',
      );
    } catch (e) {
      if (mounted) AppSnack.show(context, 'Could not import: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _label(BenchmarkCase c) async {
    final q = await Navigator.of(context).push<Quad>(
      MaterialPageRoute(
        builder: (_) => CropScreen(
          imagePath: c.path,
          initialQuad: c.truth,
          isCard: c.isCard,
          expectedAspect: c.isCard ? 1.586 : null,
        ),
      ),
    );
    if (q == null || !mounted) return;
    c.truth = q;
    _outcomes.remove(c); // old scores belong to the old corners
    await _store!.save();
    if (mounted) setState(() {});
  }

  /// Zips the corners and the last results, with the photos shrunk to 1600 px
  /// unless [mode] says otherwise, and opens the share sheet.
  Future<void> _export(ExportMode mode) async {
    final store = _store;
    if (store == null || _exporting) return;
    if (!store.cases.any((c) => c.truth != null)) {
      AppSnack.show(context, 'Set the corners on at least one photo first.');
      return;
    }
    setState(() {
      _exporting = true;
      _exportProgress = null;
    });
    try {
      final file = await store.exportZip(
        _outcomes,
        mode: mode,
        runNote: _outcomes.isEmpty
            ? null
            : (_r.accurateTiming
                  ? 'one photo at a time'
                  : 'photos in parallel (times indicative)'),
        onProgress: (done, total) {
          if (mounted) {
            setState(() => _exportProgress = 'Preparing $done / $total');
          }
        },
      );
      final mb = (await file.length()) / 1e6;
      if (!mounted) return;
      AppSnack.show(context, 'Export ready: ${mb.toStringAsFixed(1)} MB');
      await FileShare.share([
        ShareItem(file.path, 'detector_benchmark.zip', 'application/zip'),
      ], subject: 'Detector benchmark');
    } catch (e) {
      if (mounted) AppSnack.show(context, 'Could not export: $e');
    } finally {
      if (mounted) {
        setState(() {
          _exporting = false;
          _exportProgress = null;
        });
      }
    }
  }

  /// Asks how many of the oldest photos to remove (the first ones added are
  /// the ones the model was trained on) and removes them with their results.
  Future<void> _removeFirst() async {
    final store = _store;
    if (store == null) return;
    if (_running) {
      AppSnack.show(context, 'Stop the run first.');
      return;
    }
    final total = store.cases.length;
    final field = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove the oldest photos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Photos are numbered in the order they were added (1 to $total). Photos 1 to N are removed '
              'with their corners and results. This cannot be undone.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: field,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'N (how many)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, int.tryParse(field.text.trim())),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    field.dispose();
    if (n == null || n <= 0 || !mounted) return;
    final removed = await _r.removeFirst(n);
    if (mounted) {
      AppSnack.show(
        context,
        removed == null
            ? 'Stop the run first.'
            : 'Removed $removed photo${removed == 1 ? '' : 's'}.',
      );
      setState(() {});
    }
  }

  Future<void> _deleteAll() async {
    final store = _store;
    if (store == null) return;
    if (_running) {
      AppSnack.show(context, 'Stop the run first.');
      return;
    }
    final total = store.cases.length;
    if (total == 0) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_forever_outlined),
        title: const Text('Delete all photos?'),
        content: Text(
          'All $total photos, their corners and results are deleted from the benchmark. '
          'This cannot be undone: export first if you want to keep them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final removed = await _r.removeFirst(total);
    if (mounted) {
      AppSnack.show(
        context,
        removed == null ? 'Stop the run first.' : 'Deleted $removed photos.',
      );
      setState(() {});
    }
  }

  /// Runs every labelled photo (in [BenchmarkRunner], so it continues when
  /// this screen is left). Photos whose file, corners, card flag and the
  /// detector version are unchanged keep their saved results (unless [force]),
  /// so after fixing one label only that photo is run again.
  Future<void> _runAll({bool force = false}) async {
    final store = _store;
    if (store == null || _running) return;
    if (!store.cases.any((c) => c.truth != null)) {
      AppSnack.show(context, 'Set the corners on at least one photo first.');
      return;
    }
    final total = store.cases.where((c) => c.truth != null).length;
    final reused = await _r.start(force: force);
    if (mounted && reused != null && reused > 0) {
      AppSnack.show(context, '$reused of $total reused from the last run');
    }
  }

  String _pct(double? v) =>
      v == null ? '-' : '${(v * 100).toStringAsFixed(2)}%';

  /// The error classes behind the coloured dots: good (within
  /// [DetectorOutcome.passError]), near (up to 5 %), bad, missed, not run.
  Color _dotColor(DetectorOutcome? o, ColorScheme s) {
    if (o == null) return s.outlineVariant;
    if (!o.found) return Colors.blueGrey.shade700;
    final e = o.error ?? 1;
    if (e <= DetectorOutcome.passError) return Colors.green.shade600;
    if (e <= 0.05) return Colors.orange.shade700;
    return Colors.red.shade600;
  }

  String _errText(DetectorOutcome? o) =>
      o == null ? 'not run' : (o.found ? _pct(o.error) : 'missed');

  /// Higher = worse, for "worst first" (a miss is the worst, not run is last).
  double _severity(BenchmarkCase c) {
    final o = _outcomes[c]?[_focus];
    if (o == null) return -1;
    if (!o.found) return 1e9;
    return o.error ?? -1;
  }

  bool _keeps(BenchmarkCase c, _Filter f) {
    final o = _outcomes[c]?[_focus];
    return switch (f) {
      _Filter.all => true,
      _Filter.failed => o != null && !o.pass,
      _Filter.good => o != null && o.pass,
      _Filter.unlabelled => c.truth == null,
      _Filter.cards => c.isCard,
    };
  }

  /// (position in the whole set, case) of what the current filter shows.
  List<(int, BenchmarkCase)> _visible(BenchmarkStore store) {
    final out = <(int, BenchmarkCase)>[
      for (var i = 0; i < store.cases.length; i++)
        if (_keeps(store.cases[i], _filter)) (i, store.cases[i]),
    ];
    if (_sort == _Sort.worst) {
      out.sort((a, b) => _severity(b.$2).compareTo(_severity(a.$2)));
    }
    return out;
  }

  String _filterLabel(_Filter f) => switch (f) {
    _Filter.all => 'All',
    _Filter.failed => 'Failed',
    _Filter.good => 'Good',
    _Filter.unlabelled => 'No corners',
    _Filter.cards => 'ID cards',
  };

  /// The pairs shown by [_showSnapEffect]: the model's outline without and with
  /// the step that moves its sides onto the real page edges.
  static const _snapPairs = [
    (
      'Edges fitted (what the app uses)',
      'photo-model-lines',
      'photo-model-lines-snap',
    ),
    ('Hull corners', 'photo-model-zoom', 'photo-model-zoom-snap'),
  ];

  /// Whether the step after the model (snapping the outline to the edges of the
  /// page) made the outline better or worse, on the labelled photos.
  Future<void> _showSnapEffect(BenchmarkStore store) async {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    String pct(double? v) =>
        v == null ? '-' : '${(v * 100).toStringAsFixed(2)}%';
    String signed(double v) =>
        '${v > 0 ? '+' : ''}${(v * 100).toStringAsFixed(2)}%';
    final sections = <Widget>[];
    for (final (label, before, after) in _snapPairs) {
      final r = DetectorComparison.compare(
        store.cases,
        _outcomes,
        before,
        after,
      );
      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.titleSmall),
              const SizedBox(height: 4),
              if (r == null)
                Text(
                  'No results for both yet. Run the benchmark '
                  '(Re-run everything if the results are old).',
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else ...[
                Text(
                  r.verdict,
                  style: text.titleMedium?.copyWith(
                    color: r.verdict == 'It helps'
                        ? scheme.primary
                        : r.verdict == 'It makes things worse'
                        ? scheme.error
                        : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${r.compared} photos compared. Snap helped ${r.helped}, '
                  'worse on ${r.worse}, same on ${r.same}.',
                ),
                Text(
                  'Good (within 1.5 %): ${r.passedBefore} → ${r.passedAfter} '
                  '(${r.rescued} rescued, ${r.lost} lost).',
                ),
                Text(
                  'Mean error: ${pct(r.meanBefore)} → ${pct(r.meanAfter)}'
                  '${r.meanChange == null ? '' : ' (${signed(r.meanChange!)})'}.',
                ),
                if (r.worst.isNotEmpty)
                  Text(
                    'Hurt most: ${[for (final w in r.worst) '#${w.number} ${signed(w.change)}'].join(', ')}',
                  ),
                if (r.best.isNotEmpty)
                  Text(
                    'Helped most: ${[for (final b in r.best) '#${b.number} ${signed(b.change)}'].join(', ')}',
                  ),
              ],
            ],
          ),
        ),
      );
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Does snapping help?'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: sections,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _goTo(BenchmarkStore store) async {
    final ctl = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Go to photo'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: '1 - ${store.cases.length}'),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctl.text)),
            child: const Text('Go'),
          ),
        ],
      ),
    );
    if (n == null || n < 1 || n > store.cases.length || !mounted) return;
    var vis = _visible(store);
    var k = vis.indexWhere((e) => e.$1 == n - 1);
    if (k < 0) {
      setState(() => _filter = _Filter.all); // hidden by the filter: show all
      vis = _visible(store);
      k = vis.indexWhere((e) => e.$1 == n - 1);
    }
    if (k < 0 || !_scroll.hasClients) return;
    final summaryH = _outcomes.isEmpty ? 0.0 : _summaryH;
    final target = (summaryH + k * _rowH).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    await _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _details(BenchmarkCase c, int index, BenchmarkStore store) {
    final out = _outcomes[c];
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Photo ${index + 1}  -  ${c.truth == null ? 'corners not set' : 'corners set'}',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (out == null)
                const Text('Not run yet.')
              else
                for (final d in QuadDetectors.all)
                  if (out[d.id] != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Icon(
                            Icons.circle,
                            size: 12,
                            color: _dotColor(out[d.id], scheme),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(d.label)),
                          Text(
                            '${_errText(out[d.id])}'
                            '${out[d.id]!.confidence == null ? '' : '   conf ${out[d.id]!.confidence!.toStringAsFixed(2)}'}',
                          ),
                        ],
                      ),
                    ),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('ID card'),
                value: c.isCard,
                onChanged: (v) async {
                  Navigator.pop(ctx);
                  c.isCard = v;
                  _outcomes.remove(c); // scored with the other mode: stale
                  await store.save();
                  if (mounted) setState(() {});
                },
              ),
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _label(c);
                    },
                    icon: const Icon(Icons.crop_free_rounded),
                    label: const Text('Set corners'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final sure = await showDialog<bool>(
                        context: ctx,
                        builder: (d) => AlertDialog(
                          title: const Text('Remove this photo?'),
                          content: const Text(
                            'Its corners and results are deleted from the benchmark.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(d, false),
                              child: const Text('Keep'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(d, true),
                              child: const Text('Remove'),
                            ),
                          ],
                        ),
                      );
                      if (sure != true) return;
                      if (ctx.mounted) Navigator.pop(ctx);
                      await store.remove(c);
                      _outcomes.remove(c);
                      if (mounted) setState(() {});
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    final scheme = Theme.of(context).colorScheme;
    final summaries = BenchmarkStore.summarise(_outcomes);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _exporting && _exportProgress != null
              ? _exportProgress!
              : 'Detector benchmark',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.compare_arrows_rounded),
            tooltip: 'Does snapping to the edges help?',
            onPressed: store == null ? null : () => _showSnapEffect(store),
          ),
          IconButton(
            icon: const Icon(Icons.pin_outlined),
            tooltip: 'Go to photo number',
            onPressed: store == null || store.cases.isEmpty
                ? null
                : () => _goTo(store),
          ),
          PopupMenuButton<ExportMode>(
            enabled: !_exporting,
            tooltip: 'Export photos and corners',
            icon: _exporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share_rounded),
            onSelected: _export,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: ExportMode.thumbnails,
                child: Text('Photos 1600 px + results (small)'),
              ),
              PopupMenuItem(
                value: ExportMode.resultsOnly,
                child: Text('Results only (tiny, no photos)'),
              ),
              PopupMenuItem(
                value: ExportMode.originals,
                child: Text('Original photos (very large)'),
              ),
            ],
          ),
          PopupMenuButton<String>(
            tooltip: 'Run options',
            onSelected: (v) {
              if (v == 'force') _runAll(force: true);
              if (v == 'timing') _r.setAccurateTiming(!_r.accurateTiming);
              if (v == 'fast') _r.setFast(!_r.fast);
              if (v == 'import') _importZip();
              if (v == 'removeFirst') _removeFirst();
              if (v == 'deleteAll') _deleteAll();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'force',
                child: Text('Re-run everything (ignore saved results)'),
              ),
              CheckedPopupMenuItem(
                value: 'fast',
                checked: _r.fast,
                child: const Text(
                  'Fast mode (1600 px copies, light on memory)',
                ),
              ),
              CheckedPopupMenuItem(
                value: 'timing',
                checked: _r.accurateTiming,
                child: const Text('Accurate timing (one photo at a time)'),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'import',
                enabled: !_importing && !_running,
                child: const Text('Import an export zip (photos + corners)…'),
              ),
              const PopupMenuItem(
                value: 'removeFirst',
                child: Text('Remove the oldest photos…'),
              ),
              const PopupMenuItem(
                value: 'deleteAll',
                child: Text('Delete all photos…'),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.add_photo_alternate_outlined),
            tooltip: 'Add photos',
            onPressed: _add,
          ),
        ],
        bottom: _running
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _r.progressValue),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _running ? _r.stop : _runAll,
        icon: _running
            ? const Icon(Icons.stop_rounded)
            : const Icon(Icons.play_arrow_rounded),
        label: Text(_running ? 'Stop ${_r.progress ?? ''}' : 'Run'),
      ),
      body: store == null
          ? const Center(child: CircularProgressIndicator())
          : _body(store, summaries, scheme),
    );
  }

  Widget _body(
    BenchmarkStore store,
    List<DetectorSummary> summaries,
    ColorScheme scheme,
  ) {
    final vis = _visible(store);
    final counts = {
      for (final f in _Filter.values)
        f: store.cases.where((c) => _keeps(c, f)).length,
    };
    return Scrollbar(
      controller: _scroll,
      interactive: true,
      thickness: 8,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          if (summaries.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: _summaryH,
                child: Column(
                  children: [
                    SizedBox(
                      height: 104,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        itemCount: summaries.length,
                        itemBuilder: (context, i) {
                          final s = summaries[i];
                          final on = s.id == _focus;
                          return SizedBox(
                            width: 176,
                            child: Card(
                              color: on ? scheme.primaryContainer : null,
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => setState(() => _focusId = s.id),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.label,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium,
                                      ),
                                      const Spacer(),
                                      Text(
                                        'Good ${s.passed}/${s.cases}   Missed ${s.missed}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      Text(
                                        'Mean ${_pct(s.meanError)}  ${s.meanMillis.toStringAsFixed(0)} ms',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        height: 28,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Tap a card to judge photos on that detector. Good = within '
                            '${(DetectorOutcome.passError * 100).toStringAsFixed(1)}% of the diagonal.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedBar(
              height: _barH,
              child: Material(
                color: scheme.surface,
                elevation: 1,
                child: Column(
                  children: [
                    SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (final f in _Filter.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Center(
                                child: ChoiceChip(
                                  label: Text(
                                    '${_filterLabel(f)} ${counts[f]}',
                                  ),
                                  selected: _filter == f,
                                  onSelected: (_) =>
                                      setState(() => _filter = f),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 52,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: DropdownButton<String>(
                                value: _focus,
                                isExpanded: true,
                                isDense: true,
                                underline: const SizedBox.shrink(),
                                items: [
                                  for (final d in QuadDetectors.all)
                                    DropdownMenuItem(
                                      value: d.id,
                                      child: Text(
                                        'Judge on: ${d.label}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (v) => setState(() => _focusId = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SegmentedButton<_Sort>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                visualDensity: VisualDensity.compact,
                              ),
                              segments: const [
                                ButtonSegment(
                                  value: _Sort.order,
                                  label: Text('Order'),
                                ),
                                ButtonSegment(
                                  value: _Sort.worst,
                                  label: Text('Worst'),
                                ),
                              ],
                              selected: {_sort},
                              onSelectionChanged: (v) =>
                                  setState(() => _sort = v.first),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (store.cases.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Add the photos where detection fails, then tap each one '
                  'and drag the corners onto the real page edges.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else if (vis.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _outcomes.isEmpty &&
                          (_filter == _Filter.failed || _filter == _Filter.good)
                      ? 'Run the benchmark first: Failed and Good need results.'
                      : 'No photo matches this filter.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            SliverFixedExtentList(
              itemExtent: _rowH,
              delegate: SliverChildBuilderDelegate(
                (context, k) => _row(vis[k].$2, vis[k].$1, store, scheme),
                childCount: vis.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  /// One compact, fixed-height row: tap sets the corners, long-press or the
  /// info button opens every detector's result.
  Widget _row(
    BenchmarkCase c,
    int index,
    BenchmarkStore store,
    ColorScheme scheme,
  ) {
    final out = _outcomes[c];
    final focus = out?[_focus];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _label(c),
          onLongPress: () => _details(c, index, store),
          child: Row(
            children: [
              SizedBox(
                width: _rowH - 6,
                height: _rowH - 6,
                child: Image.file(
                  File(c.path),
                  fit: BoxFit.cover,
                  cacheWidth: 160,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${index + 1}${c.isCard ? '  ID card' : ''}${c.truth == null ? '  - corners not set' : ''}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 12,
                          color: _dotColor(focus, scheme),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _errText(focus),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        for (final d in QuadDetectors.all)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.circle,
                              size: 8,
                              color: _dotColor(out?[d.id], scheme),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.info_outline),
                tooltip: 'All detectors, ID card, remove',
                onPressed: () => _details(c, index, store),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Filter { all, failed, good, unlabelled, cards }

enum _Sort { order, worst }

/// Fixed-height pinned header (filters + sort) that stays on top while the
/// photo rows scroll under it.
class _PinnedBar extends SliverPersistentHeaderDelegate {
  _PinnedBar({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(covariant _PinnedBar oldDelegate) => true;
}

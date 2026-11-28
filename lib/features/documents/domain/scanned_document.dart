import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/features/documents/domain/page_edit.dart';

const Object _unset = Object();

/// The untouched photo a page was cut from, and the cut that was made on it.
///
/// This is what makes cropping non-destructive: the crop editor always opens
/// [path] (never the already-cropped page) with [quad] pre-selected, so the
/// user can widen the frame again and get back anything that was cut off.
class PageSource {
  const PageSource({required this.path, required this.quad, this.pageFilter});

  factory PageSource.fromQuad(String path, Quad quad, {String? pageFilter}) =>
      PageSource(
        path: path,
        quad: [
          for (final p in quad) ...[p.x, p.y],
        ],
        pageFilter: pageFilter,
      );

  /// Full, uncropped photo. Never modified once saved.
  final String path;

  /// x0,y0,..,x3,y3 normalised 0..1 on the upright photo. Vertex 0 is the
  /// corner that ends up top-left on the page, so the vertex order also
  /// records how the page is rotated.
  final List<double> quad;

  /// Filter this page had when it was merged into a mixed-filter ('custom')
  /// document; lets it be re-cropped without losing its look. Null otherwise.
  final String? pageFilter;

  Quad get cropQuad => [
    for (var i = 0; i < 8; i += 2) (x: quad[i], y: quad[i + 1]),
  ];

  /// The same cut after the finished page was rotated clockwise by
  /// [quarterTurns]: only the vertex order changes, the frame stays put.
  PageSource rotated(int quarterTurns) {
    final k = ((quarterTurns % 4) + 4) % 4;
    if (k == 0) return this;
    final out = <double>[];
    for (var i = 0; i < 4; i++) {
      final from = (((i - k) % 4) + 4) % 4;
      out
        ..add(quad[from * 2])
        ..add(quad[from * 2 + 1]);
    }
    return copyWith(quad: out);
  }

  PageSource copyWith({
    String? path,
    List<double>? quad,
    Object? pageFilter = _unset,
  }) => PageSource(
    path: path ?? this.path,
    quad: quad ?? this.quad,
    pageFilter: identical(pageFilter, _unset)
        ? this.pageFilter
        : pageFilter as String?,
  );

  Map<String, dynamic> toJson() => {
    'path': path,
    'quad': quad,
    if (pageFilter != null) 'pageFilter': pageFilter,
  };

  static PageSource? fromJson(Object? json) {
    if (json is! Map) return null;
    final path = json['path'];
    final quad = json['quad'];
    if (path is! String || quad is! List || quad.length != 8) return null;
    return PageSource(
      path: path,
      quad: [for (final v in quad) (v as num).toDouble()],
      pageFilter: json['pageFilter'] as String?,
    );
  }
}

class ScannedDocument {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Pages as displayed / exported (after the current filter).
  final List<String> imagePaths;

  /// Unfiltered source pages, aligned 1:1 with [imagePaths]. Empty for
  /// documents created before filters existed.
  final List<String> originalPaths;

  /// Untouched photos the pages were cropped from, aligned 1:1 with
  /// [imagePaths] (null where a page has none, e.g. documents scanned before
  /// this existed). Empty when no page has one.
  final List<PageSource?> sources;
  final String? pdfPath;

  /// 'original' | 'auto' | 'bw' | 'gray' | 'custom'
  final String filter;

  final bool favorite;

  /// Text extracted by OCR (null until the user runs "Extract text").
  final String? ocrText;

  /// Enhance settings and signatures burned into a page, keyed by that page's
  /// file path. A page that is re-rendered or copied gets a new path, so stale
  /// entries are simply never looked up.
  final Map<String, PageEdit> edits;

  /// Pages still being cut, flattened and enhanced in the background, by the
  /// path they have in [imagePaths] right now: the untouched photo, which also
  /// serves as the page until its finished version replaces it. Saved with the
  /// document so an interrupted import is finished at the next start.
  final List<String> pendingPages;

  ScannedDocument({
    required this.id,
    required this.title,
    required this.createdAt,
    DateTime? updatedAt,
    required this.imagePaths,
    this.originalPaths = const [],
    this.sources = const [],
    this.pdfPath,
    this.filter = 'original',
    this.favorite = false,
    this.ocrText,
    this.edits = const {},
    this.pendingPages = const [],
  }) : updatedAt = updatedAt ?? createdAt;

  int get pageCount => imagePaths.length;

  /// True while some pages are not enhanced yet.
  bool get isProcessing => pendingPages.isNotEmpty;

  /// Whether page [index] is still waiting for its enhanced version.
  bool isPending(int index) =>
      index >= 0 &&
      index < imagePaths.length &&
      pendingPages.contains(imagePaths[index]);

  /// Pages already enhanced.
  int get readyCount => imagePaths.length - pendingPages.length;

  bool get hasOriginals =>
      originalPaths.isNotEmpty && originalPaths.length == imagePaths.length;

  /// The untouched photo behind page [index], if one was kept.
  PageSource? sourceOf(int index) =>
      index >= 0 && index < sources.length ? sources[index] : null;

  bool get hasText => ocrText != null && ocrText!.trim().isNotEmpty;

  /// What was done to page [index] beyond its filter, if anything.
  PageEdit? editOf(int index) =>
      index >= 0 && index < imagePaths.length ? edits[imagePaths[index]] : null;

  ScannedDocument copyWith({
    String? title,
    DateTime? updatedAt,
    List<String>? imagePaths,
    List<String>? originalPaths,
    List<PageSource?>? sources,
    Object? pdfPath = _unset,
    String? filter,
    bool? favorite,
    Object? ocrText = _unset,
    Map<String, PageEdit>? edits,
    List<String>? pendingPages,
  }) {
    // A page that left the document can no longer be pending.
    final paths = imagePaths ?? this.imagePaths;
    var pending = pendingPages ?? this.pendingPages;
    if (imagePaths != null && pending.isNotEmpty) {
      final alive = paths.toSet();
      pending = [
        for (final p in pending)
          if (alive.contains(p)) p,
      ];
    }
    return ScannedDocument(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imagePaths: imagePaths ?? this.imagePaths,
      originalPaths: originalPaths ?? this.originalPaths,
      sources: sources ?? this.sources,
      pdfPath: identical(pdfPath, _unset) ? this.pdfPath : pdfPath as String?,
      filter: filter ?? this.filter,
      favorite: favorite ?? this.favorite,
      ocrText: identical(ocrText, _unset) ? this.ocrText : ocrText as String?,
      edits: edits ?? this.edits,
      pendingPages: pending,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'imagePaths': imagePaths,
    'originalPaths': originalPaths,
    'sources': [for (final s in sources) s?.toJson()],
    'pdfPath': pdfPath,
    'filter': filter,
    'favorite': favorite,
    'ocrText': ocrText,
    if (edits.isNotEmpty)
      'edits': {for (final e in edits.entries) e.key: e.value.toJson()},
    if (pendingPages.isNotEmpty) 'pendingPages': pendingPages,
  };

  factory ScannedDocument.fromJson(Map<String, dynamic> json) {
    final created = DateTime.parse(json['createdAt'] as String);
    return ScannedDocument(
      id: json['id'] as String,
      title: json['title'] as String,
      createdAt: created,
      updatedAt: json['updatedAt'] == null
          ? created
          : DateTime.parse(json['updatedAt'] as String),
      imagePaths: List<String>.from(json['imagePaths'] as List),
      originalPaths: json['originalPaths'] == null
          ? const []
          : List<String>.from(json['originalPaths'] as List),
      sources: json['sources'] == null
          ? const []
          : [for (final s in json['sources'] as List) PageSource.fromJson(s)],
      pdfPath: json['pdfPath'] as String?,
      filter: (json['filter'] as String?) ?? 'original',
      favorite: json['favorite'] == true,
      ocrText: json['ocrText'] as String?,
      edits: _editsFromJson(json['edits']),
      pendingPages: json['pendingPages'] is List
          ? [for (final p in json['pendingPages'] as List) p as String]
          : const [],
    );
  }

  static Map<String, PageEdit> _editsFromJson(Object? json) {
    if (json is! Map) return const {};
    final out = <String, PageEdit>{};
    for (final e in json.entries) {
      final edit = PageEdit.fromJson(e.value);
      if (e.key is String && edit != null) out[e.key as String] = edit;
    }
    return out;
  }
}

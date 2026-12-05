import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// The small summary of the library that the home screen widgets draw.
///
/// Privacy rule, enforced here and again on the Android side: document titles
/// leave the app only when [showRecent] is on. With it off, [recent] is empty
/// and nothing but counts and the time of the last scan is sent.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.total,
    required this.favorites,
    required this.lastScanAt,
    required this.showRecent,
    required this.recent,
  });

  static const int maxRecent = 3;
  static const int maxTitleLength = 40;
  static const String untitled = 'Untitled scan';

  final int total;
  final int favorites;
  final DateTime? lastScanAt;
  final bool showRecent;
  final List<WidgetRecent> recent;

  factory WidgetSnapshot.fromDocuments(
    List<ScannedDocument> docs, {
    required bool showRecent,
  }) {
    DateTime? last;
    var favorites = 0;
    for (final d in docs) {
      if (last == null || d.createdAt.isAfter(last)) last = d.createdAt;
      if (d.favorite) favorites++;
    }
    final recent = <WidgetRecent>[];
    if (showRecent) {
      final sorted = [...docs]
        ..sort((a, b) {
          final c = b.updatedAt.compareTo(a.updatedAt);
          return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
        });
      for (final d in sorted.take(maxRecent)) {
        recent.add(
          WidgetRecent(
            id: d.id,
            title: cleanTitle(d.title),
            pages: d.pageCount,
            updatedAt: d.updatedAt,
          ),
        );
      }
    }
    return WidgetSnapshot(
      total: docs.length,
      favorites: favorites,
      lastScanAt: last,
      showRecent: showRecent,
      recent: recent,
    );
  }

  /// One line, no stray whitespace, never empty, never longer than
  /// [maxTitleLength] characters (counted in code points, not UTF-16 units).
  static String cleanTitle(String raw) {
    final flat = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.isEmpty) return untitled;
    final runes = flat.runes.toList();
    if (runes.length <= maxTitleLength) return flat;
    return '${String.fromCharCodes(runes.take(maxTitleLength - 1)).trimRight()}\u2026';
  }

  Map<String, Object?> toJson() => {
    'total': total,
    'favorites': favorites,
    if (lastScanAt != null) 'lastScanAt': lastScanAt!.millisecondsSinceEpoch,
    'showRecent': showRecent,
    'recent': [for (final r in recent) r.toJson()],
  };
}

class WidgetRecent {
  const WidgetRecent({
    required this.id,
    required this.title,
    required this.pages,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final int pages;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'pages': pages,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
  };
}

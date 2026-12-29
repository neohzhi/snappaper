import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// The small summary of the library that the home screen widgets draw.
///
/// Titles are sent only while the Recent scans widget is on a home screen, and
/// only that widget ever draws one; Library and Quick scan never do. With no
/// Recent scans widget, [recent] is empty and [recentShared] is false, so a
/// widget added later can tell "withheld" from "nothing scanned yet".
///
/// [maxRecent] is only a ceiling on what is sent. How many rows the Android
/// widget really draws is decided from its size (RecentPlan.kt); keep the two
/// ceilings equal.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.total,
    required this.favorites,
    required this.lastScanAt,
    required this.recent,
    this.recentShared = true,
    this.localeTag,
  });

  static const int maxRecent = 10;
  static const int maxTitleLength = 40;
  static const String untitled = 'Untitled scan';

  final int total;
  final int favorites;
  final DateTime? lastScanAt;
  final List<WidgetRecent> recent;

  /// False when titles were left out on purpose (no Recent scans widget placed).
  final bool recentShared;

  /// Canonical BCP-47 tag when the user selected an explicit in-app language,
  /// or `null` when following System Default.
  final String? localeTag;

  factory WidgetSnapshot.fromDocuments(
    List<ScannedDocument> docs, {
    bool includeRecent = true,
    String untitled = WidgetSnapshot.untitled,
    String? localeTag,
  }) {
    DateTime? last;
    var favorites = 0;
    for (final d in docs) {
      if (last == null || d.createdAt.isAfter(last)) last = d.createdAt;
      if (d.favorite) favorites++;
    }
    final sorted = [...docs]
      ..sort((a, b) {
        final c = b.updatedAt.compareTo(a.updatedAt);
        return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
      });
    final recent = [
      if (includeRecent)
        for (final d in sorted.take(maxRecent))
          WidgetRecent(
            id: d.id,
            title: cleanTitle(d.title, untitled: untitled),
            pages: d.pageCount,
            updatedAt: d.updatedAt,
          ),
    ];
    return WidgetSnapshot(
      total: docs.length,
      favorites: favorites,
      lastScanAt: last,
      recent: recent,
      recentShared: includeRecent,
      localeTag: localeTag,
    );
  }

  /// One line, no stray whitespace, never empty, never longer than
  /// [maxTitleLength] characters (counted in code points, not UTF-16 units).
  static String cleanTitle(
    String raw, {
    String untitled = WidgetSnapshot.untitled,
  }) {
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
    'recentShared': recentShared,
    if (localeTag != null) 'locale': localeTag,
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

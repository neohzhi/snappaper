/// Small in-memory text search used by every searchable list in the app.
///
/// Pure Dart (no `dart:ui`) so it can be unit-tested without a Flutter binding.
///
/// What it gives you over `name.toLowerCase().contains(query)`:
/// - punctuation and spacing are ignored ("peanut-butter" == "peanut butter"),
/// - accents are ignored ("jalapeno" finds "Jalapeño"),
/// - words can be typed in any order ("butter peanut"),
/// - results are ranked: exact > starts-with > word-start > substring,
/// - "pfi1" finds "PFI 1" (spacing-insensitive fallback),
/// - the same rules drive both filtering and highlighting, so a row is never
///   shown without a visible reason.
library;

/// A half-open `[start, end)` range of UTF-16 code units inside a string.
typedef TextMatchRange = ({int start, int end});

final RegExp _marks = RegExp(r'\p{M}', unicode: true);
final RegExp _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final RegExp _nonWordChar = RegExp(r'[^\p{L}\p{N}]', unicode: true);

/// Lower-case letters mapped to the accented forms folded onto them. Every
/// entry is a single UTF-16 code unit, so folding never changes a string's
/// length (highlight offsets stay valid).
const Map<String, String> _foldGroups = {
  'a': 'àáâãäåāăą',
  'c': 'çćĉċč',
  'd': 'ďđ',
  'e': 'èéêëēĕėęě',
  'g': 'ĝğġģ',
  'h': 'ĥħ',
  'i': 'ìíîïĩīĭįı',
  'j': 'ĵ',
  'k': 'ķ',
  'l': 'ĺļľł',
  'n': 'ñńņň',
  'o': 'òóôõöøōŏő',
  'r': 'ŕŗř',
  's': 'śŝşš',
  't': 'ţťŧ',
  'u': 'ùúûüũūŭůűų',
  'w': 'ŵ',
  'y': 'ýÿŷ',
  'z': 'źżž',
};

final Map<String, String> _fold = {
  for (final group in _foldGroups.entries)
    for (final accented in group.value.split('')) accented: group.key,
};

/// Replaces accented Latin letters with their plain form. Length-preserving.
String _foldAccents(String lower) {
  final out = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    out.write(_fold[ch] ?? ch);
  }
  return out.toString();
}

/// Lower-cases [input], strips accents and combining marks, and turns every
/// run of punctuation or whitespace into a single space.
String normalizeSearchText(String input) =>
    _foldAccents(input.toLowerCase())
        .replaceAll(_marks, '')
        .replaceAll(_nonWord, ' ')
        .trim();

class _Name {
  _Name._(this.normalized)
    : words = normalized.split(' '),
      compact = normalized.replaceAll(' ', '');

  /// Null when [text] has nothing searchable in it.
  static _Name? from(String text) {
    final normalized = normalizeSearchText(text);
    return normalized.isEmpty ? null : _Name._(normalized);
  }

  final String normalized;
  final List<String> words;
  final String compact;
}

class _Entry<T> {
  _Entry(this.item, this.order, this.names, this.secondary);

  final T item;
  final int order;
  final List<_Name> names;
  final List<_Name> secondary;
}

/// Keeps the prepared form of each text between rebuilds of an index, so a
/// rebuild only pays for text that changed. Preparing long scanned text is by
/// far the most expensive part of building one.
class TextSearchCache {
  Map<String, _Name?> _last = {};

  /// How many texts are held: only those of the latest index.
  int get length => _last.length;
}

List<_Name> _namesOf(Iterable<String> texts, _Name? Function(String) prepare) {
  final seen = <String>{};
  final names = <_Name>[];
  for (final text in texts) {
    final name = prepare(text);
    if (name != null && seen.add(name.normalized)) names.add(name);
  }
  return names;
}

/// Search index over a list of items. Build it once per data change, then call
/// [search] on every keystroke.
class TextSearchIndex<T> {
  /// [names] are the primary searchable texts of an item (e.g. a food's name).
  /// [secondaryNames] (e.g. its category) only match when no primary text does,
  /// and always rank below any primary match.
  TextSearchIndex(
    Iterable<T> items, {
    required Iterable<String> Function(T item) names,
    Iterable<String> Function(T item)? secondaryNames,
    TextSearchCache? cache,
  }) {
    final used = <String, _Name?>{};
    _Name? prepare(String text) => used.putIfAbsent(text, () {
      final last = cache?._last;
      return last != null && last.containsKey(text)
          ? last[text]
          : _Name.from(text);
    });
    var order = 0;
    for (final item in items) {
      _entries.add(
        _Entry<T>(
          item,
          order++,
          _namesOf(names(item), prepare),
          secondaryNames == null
              ? const []
              : _namesOf(secondaryNames(item), prepare),
        ),
      );
    }
    cache?._last = used;
  }

  final List<_Entry<T>> _entries = [];

  int get length => _entries.length;

  /// Items matching [query], best match first; equal matches keep the order the
  /// items were indexed in. An empty (or punctuation-only) query returns every
  /// item in its original order, so callers need no special case.
  List<T> search(String query) {
    final normalized = normalizeSearchText(query);
    if (normalized.isEmpty) {
      return [for (final entry in _entries) entry.item];
    }

    final tokens = normalized.split(' ');
    final compactQuery = normalized.replaceAll(' ', '');

    final scored = <({_Entry<T> entry, int score})>[];
    for (final entry in _entries) {
      var best = 0;
      for (final name in entry.names) {
        final score = _scoreName(name, normalized, tokens, compactQuery);
        if (score > best) best = score;
      }
      if (best == 0) {
        for (final name in entry.secondary) {
          if (_matchesAllTokens(name, tokens) > 0) {
            best = 1;
            break;
          }
        }
      }
      if (best > 0) scored.add((entry: entry, score: best));
    }

    scored.sort((a, b) {
      if (a.score != b.score) return b.score - a.score;
      return a.entry.order - b.entry.order;
    });

    return [for (final s in scored) s.entry.item];
  }

  static int _tokenScore(_Name name, String token) {
    if (name.words.any((word) => word.startsWith(token))) return 3;
    if (token.length > 1 && name.normalized.contains(token)) return 1;
    return 0;
  }

  static int _matchesAllTokens(_Name name, List<String> tokens) {
    var total = 0;
    for (final token in tokens) {
      final score = _tokenScore(name, token);
      if (score == 0) return 0;
      total += score;
    }
    return total;
  }

  static int _scoreName(
    _Name name,
    String normalizedQuery,
    List<String> tokens,
    String compactQuery,
  ) {
    var score = _matchesAllTokens(name, tokens);
    if (score > 0) {
      if (name.normalized == normalizedQuery) {
        score += 20;
      } else if (name.normalized.startsWith(normalizedQuery)) {
        score += 6;
      }
      return score;
    }
    if (compactQuery.length > 1 && name.compact.contains(compactQuery)) {
      return 1;
    }
    return 0;
  }
}

/// Character ranges of [text] to emphasise for [query]: each typed word where
/// it appears, or the whole run when the query matches across spaces or
/// punctuation ("pfi1" in "PFI 1"). Ranges are sorted and never overlap.
/// Empty when nothing visible matches (e.g. the hit came from a secondary
/// text such as a category).
List<TextMatchRange> searchHighlightRanges(String text, String query) {
  final normalized = normalizeSearchText(query);
  if (normalized.isEmpty) return const [];

  final lower = _foldAccents(text.toLowerCase());
  // Some characters change length when lower-cased; offsets would be wrong.
  if (lower.length != text.length) return const [];

  final ranges = <TextMatchRange>[];
  for (final token in normalized.split(' ')) {
    final start = _findWordStart(lower, token);
    if (start != -1) ranges.add((start: start, end: start + token.length));
  }

  if (ranges.isEmpty) {
    final compactQuery = normalized.replaceAll(' ', '');
    if (compactQuery.length > 1) {
      final indices = <int>[];
      final compact = StringBuffer();
      for (var i = 0; i < lower.length; i++) {
        if (!_nonWordChar.hasMatch(lower[i])) {
          indices.add(i);
          compact.write(lower[i]);
        }
      }
      final at = compact.toString().indexOf(compactQuery);
      if (at != -1) {
        ranges.add((
          start: indices[at],
          end: indices[at + compactQuery.length - 1] + 1,
        ));
      }
    }
  }

  if (ranges.isEmpty) return const [];

  ranges.sort((a, b) => a.start - b.start);
  final merged = <TextMatchRange>[ranges.first];
  for (final range in ranges.skip(1)) {
    final last = merged.last;
    if (range.start <= last.end) {
      merged[merged.length - 1] = (
        start: last.start,
        end: range.end > last.end ? range.end : last.end,
      );
    } else {
      merged.add(range);
    }
  }
  return merged;
}

/// Index of the first occurrence of [token] that starts a word; falls back to
/// the first occurrence anywhere for tokens of two or more characters.
int _findWordStart(String lower, String token) {
  var from = 0;
  var firstAnywhere = -1;
  while (true) {
    final at = lower.indexOf(token, from);
    if (at == -1) break;
    if (firstAnywhere == -1) firstAnywhere = at;
    if (at == 0 || _nonWordChar.hasMatch(lower[at - 1])) return at;
    from = at + 1;
  }
  return token.length > 1 ? firstAnywhere : -1;
}

/// A short excerpt of [text] around the first place [query] matches, with the
/// matching ranges of the excerpt, for showing *why* a long text matched
/// ("…total due by 12 March, please pay…"). Line breaks become spaces. Null
/// when there is nothing visible to point at.
({String text, List<TextMatchRange> ranges})? searchSnippet(
  String text,
  String query, {
  int radius = 28,
}) {
  final hits = searchHighlightRanges(text, query);
  if (hits.isEmpty) return null;

  final first = hits.first;
  var start = first.start - radius;
  var end = first.end + radius;
  if (start < 0) start = 0;
  if (end > text.length) end = text.length;

  final body = text
      .substring(start, end)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final shown = '${start > 0 ? '…' : ''}$body${end < text.length ? '…' : ''}';

  final ranges = searchHighlightRanges(shown, query);
  if (ranges.isEmpty) return null;
  return (text: shown, ranges: ranges);
}

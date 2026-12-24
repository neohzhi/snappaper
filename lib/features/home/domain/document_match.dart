import 'package:snappaper/core/utils/text_search.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// Why a document is in the search results.
class DocumentMatch {
  const DocumentMatch({
    this.title = const [],
    this.inText = false,
    this.snippet,
  });

  /// Parts of the title to emphasise.
  final List<TextMatchRange> title;

  /// The title does not match; the scanned text does.
  final bool inText;

  /// An excerpt of the scanned text around the match, when one can be shown.
  final ({String text, List<TextMatchRange> ranges})? snippet;
}

/// The title ranges to emphasise for [query], or, when the title does not
/// match, an excerpt of the scanned text. No match info for an empty query.
DocumentMatch matchDocument(ScannedDocument doc, String query) {
  if (normalizeSearchText(query).isEmpty) return const DocumentMatch();
  final title = searchHighlightRanges(doc.title, query);
  if (title.isNotEmpty) return DocumentMatch(title: title);
  final text = doc.ocrText;
  final snippet = text == null ? null : searchSnippet(text, query);
  return DocumentMatch(inText: true, snippet: snippet);
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:snappaper/core/widgets/highlighted_text.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/domain/document_match.dart';
import 'package:snappaper/features/home/presentation/widgets/info_badge.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Shared grid delegate for both the real library grid and its loading
/// skeleton, so thumbnails never jump when documents finish loading.
/// Uncapped text scaling prevents card clipping; drops to 1 column at
/// accessibility text sizes on narrow phones.
SliverGridDelegate libraryGridDelegate(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  final width = MediaQuery.sizeOf(context).width;
  final extent = 240.0 + math.max(0.0, scale - 1.0) * 72.0;
  if (scale >= 2.0 && width < 600) {
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 1,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      mainAxisExtent: extent,
    );
  }
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 220,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    mainAxisExtent: extent,
  );
}

/// "6 pages", or "Enhancing 2/6" while the pages are still being finished.
String pagesLabelFor(ScannedDocument d, {AppLocalizations? l10n}) =>
    d.isProcessing
    ? (l10n == null
          ? 'Enhancing ${d.readyCount}/${d.pageCount}'
          : l10n.homeEnhancingBadge(d.readyCount, d.pageCount))
    : pluralPages(d.pageCount, l10n: l10n);

/// The outline of a document card; a selected card gets a thick accent edge.
ShapeBorder documentCardShape(BuildContext context, bool selected) {
  final scheme = Theme.of(context).colorScheme;
  return RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
    side: BorderSide(
      color: selected
          ? scheme.primary
          : scheme.outlineVariant.withValues(alpha: 0.5),
      width: selected ? 2.5 : 1,
    ),
  );
}

/// Under the title: the date, or, when the match is inside the scanned text,
/// an excerpt with the match emphasised.
class DocumentSubtitle extends StatelessWidget {
  const DocumentSubtitle({
    super.key,
    required this.doc,
    this.match = const DocumentMatch(),
    this.maxLines = 1,
  });

  final ScannedDocument doc;
  final DocumentMatch match;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (!match.inText) {
      return Text(
        formatDocDate(doc.createdAt, l10n: l10n, locale: locale),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: muted,
      );
    }
    final snippet = match.snippet;
    if (snippet == null) {
      return Text(
        l10n.homeFoundInText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: muted?.copyWith(color: theme.colorScheme.primary),
      );
    }
    return HighlightedText(
      snippet.text,
      ranges: snippet.ranges,
      maxLines: maxLines,
      style: muted,
    );
  }
}

/// One document as a row: thumbnail, title, date or match excerpt, badges,
/// and a [trailing] widget (favourite star, selection mark, chevron...).
/// Used by the library list and by the document pickers.
class DocumentListCard extends StatelessWidget {
  const DocumentListCard({
    super.key,
    required this.doc,
    required this.onTap,
    required this.trailing,
    this.match = const DocumentMatch(),
    this.onLongPress,
    this.selected = false,
    this.selectable = false,
  });

  final ScannedDocument doc;
  final DocumentMatch match;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool selectable;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      shape: documentCardShape(context, selected),
      child: Semantics(
        selected: selectable ? selected : null,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  child: SizedBox(
                    width: 62,
                    height: 82,
                    child: DocThumbnail(
                      path: doc.imagePaths.isNotEmpty
                          ? doc.imagePaths.first
                          : null,
                      cacheWidth: 200,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HighlightedText(
                        doc.title,
                        ranges: match.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      DocumentSubtitle(doc: doc, match: match, maxLines: 2),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          InfoBadge(
                            label: pagesLabelFor(doc, l10n: l10n),
                            tonal: true,
                          ),
                          if (doc.hasText)
                            InfoBadge(label: l10n.homeBadgeText, tonal: true),
                        ],
                      ),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

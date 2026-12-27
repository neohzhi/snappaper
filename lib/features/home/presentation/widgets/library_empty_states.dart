import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/utils/text_search.dart';
import 'package:snappaper/features/home/presentation/widgets/sheet_shape.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Shown before the first document exists.
class LibraryEmptyState extends StatelessWidget {
  const LibraryEmptyState({
    super.key,
    required this.busy,
    required this.onScan,
    required this.onImport,
  });

  /// An import or scan is running.
  final bool busy;
  final VoidCallback onScan;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        32,
        0,
        32,
        MediaQuery.viewPaddingOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 150,
            height: 130,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: -0.18,
                  child: SheetShape(color: scheme.secondaryContainer),
                ),
                Transform.rotate(
                  angle: 0.14,
                  child: SheetShape(color: scheme.tertiaryContainer),
                ),
                SheetShape(
                  color: scheme.primaryContainer,
                  child: Icon(
                    Icons.document_scanner_rounded,
                    size: 44,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.homeEmptyTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.homeEmptySubtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 40),
          FilledButton.icon(
            onPressed: busy ? null : onScan,
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(l10n.homeEmptyStartScan, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: busy ? null : onImport,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(
              l10n.homeEmptyImportGallery,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the search or the favorites filter leaves nothing.
class LibraryNoResults extends StatelessWidget {
  const LibraryNoResults({
    super.key,
    required this.query,
    required this.favoritesOnly,
    required this.onSearchAll,
    required this.onClearSearch,
  });

  final String query;
  final bool favoritesOnly;
  final VoidCallback onSearchAll;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final query = this.query.trim();
    final searching = normalizeSearchText(query).isNotEmpty;
    final noFavorites = favoritesOnly && !searching;

    final title = noFavorites
        ? l10n.homeNoFavoritesTitle
        : searching
        ? l10n.homeNoResultsFor(query)
        : l10n.homeNoMatchesTitle;
    final body = noFavorites
        ? l10n.homeNoFavoritesBody
        : favoritesOnly
        ? l10n.homeOnlyFavoritesSearched
        : l10n.homeNoResultsBody;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        32,
        32,
        32,
        32 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            noFavorites ? Icons.star_border_rounded : Icons.search_off_rounded,
            size: 56,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (searching) ...[
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (favoritesOnly)
                  FilledButton.tonal(
                    onPressed: onSearchAll,
                    child: Text(l10n.homeSearchAllDocs),
                  ),
                OutlinedButton(
                  onPressed: onClearSearch,
                  child: Text(l10n.commonClearSearch),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

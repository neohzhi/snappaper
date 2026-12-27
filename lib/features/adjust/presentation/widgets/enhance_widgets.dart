import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// "Pages to apply:  [All]  [Pages ›]". Shows "2 of 5 ›" once a custom set of
/// pages is chosen. Wraps cleanly on narrow screens and large text scales.
class PageScopeBar extends StatelessWidget {
  const PageScopeBar({
    super.key,
    required this.selected,
    required this.total,
    required this.onAll,
    required this.onPick,
  });

  final int selected;
  final int total;
  final VoidCallback onAll;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = selected == total;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.enhancePagesToApply,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: Text(l10n.commonAll, maxLines: 1),
                selected: all,
                showCheckmark: false,
                onSelected: (_) => onAll(),
              ),
              ChoiceChip(
                selected: !all,
                showCheckmark: false,
                onSelected: (_) => onPick(),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      all
                          ? l10n.commonPages
                          : l10n.commonOfTotal(selected, total),
                      maxLines: 1,
                    ),
                    const Icon(Icons.chevron_right, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

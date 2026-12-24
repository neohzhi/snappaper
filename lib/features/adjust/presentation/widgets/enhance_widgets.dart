import 'package:material_ui/material_ui.dart';

/// "Pages to apply:  [All]  [Pages ›]". Shows "2 of 5 ›" once a custom set of
/// pages is chosen.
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
    final theme = Theme.of(context);
    final all = selected == total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Pages to apply',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ChoiceChip(
            label: const Text('All'),
            selected: all,
            showCheckmark: false,
            onSelected: (_) => onAll(),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            selected: !all,
            showCheckmark: false,
            onSelected: (_) => onPick(),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(all ? 'Pages' : '$selected of $total'),
                const Icon(Icons.chevron_right, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

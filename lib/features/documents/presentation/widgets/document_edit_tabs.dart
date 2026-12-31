import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The Images / Markup / Page switch above the edit tools.
class DocumentEditTabs extends StatelessWidget {
  const DocumentEditTabs({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const List<String> labels = ['Images', 'Markup', 'Page'];

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tabLabels = [
      l10n.docEditTabImages,
      l10n.docEditTabMarkup,
      l10n.docEditTabPage,
    ];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 16, 0),
      child: Row(
        children: [
          for (var i = 0; i < tabLabels.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 20),
              child: Semantics(
                button: true,
                selected: selected == i,
                child: InkWell(
                  onTap: () => onSelected(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            tabLabels[i],
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: selected == i
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 150),
                            height: 3,
                            width: 22,
                            decoration: BoxDecoration(
                              color: selected == i
                                  ? scheme.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

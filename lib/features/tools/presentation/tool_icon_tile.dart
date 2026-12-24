import 'package:material_ui/material_ui.dart';

/// A round icon with its name underneath, as used on the More tools screen.
/// Colours and type come from the theme; the label wraps for large text and
/// the whole tile is one button for screen readers.
class ToolIconTile extends StatelessWidget {
  const ToolIconTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// False while another job runs: the tile is dimmed and ignores taps.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dim = scheme.onSurface.withValues(alpha: 0.38);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: enabled
                      ? scheme.secondaryContainer
                      : scheme.onSurface.withValues(alpha: 0.06),
                ),
                child: Icon(
                  icon,
                  color: enabled ? scheme.onSecondaryContainer : dim,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 3,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: enabled ? scheme.onSurface : dim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';

class InfoBadge extends StatelessWidget {
  const InfoBadge({super.key, required this.label, this.tonal = false});
  final String label;
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tonal
            ? scheme.secondaryContainer
            : Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: tonal ? scheme.onSecondaryContainer : Colors.white,
        ),
      ),
    );
  }
}

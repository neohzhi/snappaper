import 'package:material_ui/material_ui.dart';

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
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: tonal ? scheme.onSecondaryContainer : Colors.white,
        ),
      ),
    );
  }
}

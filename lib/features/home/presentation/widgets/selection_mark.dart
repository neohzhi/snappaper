import 'package:material_ui/material_ui.dart';

class SelectionMark extends StatelessWidget {
  const SelectionMark({super.key, required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : Colors.black.withValues(alpha: 0.25),
        border: Border.all(
          color: selected ? scheme.primary : Colors.white,
          width: 2,
        ),
      ),
      child: selected
          ? Icon(Icons.check, size: 18, color: scheme.onPrimary)
          : null,
    );
  }
}

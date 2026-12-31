import 'package:material_ui/material_ui.dart';

class SelectionMark extends StatelessWidget {
  const SelectionMark({
    super.key,
    required this.selected,
    this.onSurface = false,
  });

  final bool selected;

  /// True when drawn directly on a light/dark card surface instead of over a
  /// photo thumbnail.
  final bool onSurface;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unselectedFill = onSurface
        ? Colors.transparent
        : Colors.black.withValues(alpha: 0.25);
    final unselectedBorder = onSurface ? scheme.onSurfaceVariant : Colors.white;
    final instant = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: instant ? Duration.zero : const Duration(milliseconds: 150),
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? scheme.primary : unselectedFill,
          border: Border.all(
            color: selected ? scheme.primary : unselectedBorder,
            width: 2,
          ),
        ),
        child: selected
            ? Icon(Icons.check, size: 18, color: scheme.onPrimary)
            : null,
      ),
    );
  }
}

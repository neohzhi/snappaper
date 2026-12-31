import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// High-contrast favorite star color: dark amber on light surfaces (>= 3:1),
/// bright amber on dark surfaces and photo scrims.
Color favoriteStarColor(BuildContext context, {bool onSurface = true}) {
  if (!onSurface || Theme.brightnessOf(context) == Brightness.dark) {
    return Colors.amber.shade400;
  }
  return const Color(0xFFB45309);
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.favorite,
    required this.onPressed,
    this.onSurface = false,
  });
  final bool favorite;
  final VoidCallback onPressed;
  final bool onSurface;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final icon = IconButton(
      tooltip: favorite ? l10n.homeFavRemove : l10n.homeFavAdd,
      onPressed: onPressed,
      icon: Icon(
        favorite ? Icons.star_rounded : Icons.star_outline_rounded,
        color: favorite
            ? favoriteStarColor(context, onSurface: onSurface)
            : (onSurface ? scheme.onSurfaceVariant : Colors.white),
      ),
    );
    if (onSurface) return icon;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        shape: BoxShape.circle,
      ),
      child: icon,
    );
  }
}

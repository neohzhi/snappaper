import 'package:snappaper/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The app's drop-down (pop-up) menu button.
///
/// The look of the menu itself (rounded card, soft shadow, spacing) comes from
/// [AppTheme]; items are built with [appMenuItem] so every menu in the app has
/// the same icon + label rhythm.
///
/// Set [dark] for menus that open over the camera preview, where the screen is
/// always dark whatever the app theme is.
class AppMenuButton<T> extends StatelessWidget {
  const AppMenuButton({
    super.key,
    required this.itemBuilder,
    required this.onSelected,
    this.icon = Icons.more_vert_rounded,
    this.tooltip,
    this.enabled = true,
    this.initialValue,
    this.dark = false,
    this.iconColor,
  });

  final List<PopupMenuEntry<T>> Function(BuildContext context) itemBuilder;
  final ValueChanged<T> onSelected;
  final IconData icon;
  final String? tooltip;
  final bool enabled;
  final T? initialValue;
  final bool dark;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    // Opened here, not by PopupMenuButton: that asks for the button's position while the menu route is
    // laid out, and throws "RenderBox was not laid out" if a transition wrapper has no size yet.
    // Here the position is read once at tap time, with a top-right fallback.
    final button = Builder(
      builder: (ctx) {
        final theme = PopupMenuTheme.of(ctx);
        return IconButton(
          icon: Icon(icon),
          tooltip: tooltip ?? AppLocalizations.of(ctx).commonMoreOptions,
          color: iconColor ?? theme.iconColor,
          iconSize: theme.iconSize,
          onPressed: enabled ? () => _open(ctx) : null,
        );
      },
    );
    // The menu route copies the theme it is opened from, so wrapping the
    // button is enough to make the whole menu dark.
    return dark ? Theme(data: AppTheme.dark(), child: button) : button;
  }

  Future<void> _open(BuildContext ctx) async {
    final items = itemBuilder(ctx);
    if (items.isEmpty) return;
    final value = await showMenu<T>(
      context: ctx,
      position: _positionFor(ctx),
      items: items,
      initialValue: initialValue,
      constraints: const BoxConstraints(minWidth: 224, maxWidth: 320),
    );
    if (value != null && ctx.mounted) onSelected(value);
  }

  /// Just under the button, like PopupMenuPosition.under with a 4 px gap.
  static RelativeRect _positionFor(BuildContext ctx) {
    try {
      final button = ctx.findRenderObject();
      final overlay = Navigator.of(ctx).overlay?.context.findRenderObject();
      if (button is RenderBox &&
          overlay is RenderBox &&
          button.attached &&
          button.hasSize &&
          overlay.hasSize) {
        // Below the button, minus the icon button's own 8 px padding, plus the gap.
        final offset = Offset(0, button.size.height - 4);
        return RelativeRect.fromRect(
          Rect.fromPoints(
            button.localToGlobal(offset, ancestor: overlay),
            button.localToGlobal(
              button.size.bottomRight(Offset.zero) + offset,
              ancestor: overlay,
            ),
          ),
          Offset.zero & overlay.size,
        );
      }
    } catch (_) {
      // Fall through to the corner.
    }
    final media = MediaQuery.of(ctx);
    return RelativeRect.fromRect(
      Rect.fromLTWH(
        media.size.width - 52,
        media.padding.top + kToolbarHeight,
        48,
        0,
      ),
      Offset.zero & media.size,
    );
  }
}

/// One row of an [AppMenuButton]: icon, label, optional second line, and a
/// tick when [selected] (for sort order, toggles). [destructive] rows are red.
PopupMenuItem<T> appMenuItem<T>({
  required T value,
  required IconData icon,
  required String label,
  String? subtitle,
  bool selected = false,
  bool destructive = false,
  bool enabled = true,
}) {
  return PopupMenuItem<T>(
    value: value,
    enabled: enabled,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: _MenuRow(
      icon: icon,
      label: label,
      subtitle: subtitle,
      selected: selected,
      destructive: destructive,
      enabled: enabled,
    ),
  );
}

/// A small, non-tappable caption above a group of rows ("Sort by").
PopupMenuItem<T> appMenuHeader<T>(String text) {
  return PopupMenuItem<T>(
    enabled: false,
    height: 36,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Text(
          text.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        );
      },
    ),
  );
}

/// Thin separator between groups (use before destructive actions).
const PopupMenuEntry<Never> appMenuDivider = PopupMenuDivider(height: 8);

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.destructive,
    required this.enabled,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool selected;
  final bool destructive;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;

    Color dim(Color c) =>
        enabled ? c : scheme.onSurface.withValues(alpha: 0.38);
    final labelColor = dim(destructive ? scheme.error : scheme.onSurface);
    final iconColor = dim(
      destructive
          ? scheme.error
          : selected
          ? scheme.primary
          : scheme.onSurfaceVariant,
    );

    return Semantics(
      selected: selected,
      child: Row(
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.bodyLarge?.copyWith(
                    color: selected ? dim(scheme.primary) : labelColor,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: text.bodySmall?.copyWith(
                      color: dim(scheme.onSurfaceVariant),
                    ),
                  ),
              ],
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 12),
            Icon(Icons.check_rounded, size: 20, color: scheme.primary),
          ],
        ],
      ),
    );
  }
}

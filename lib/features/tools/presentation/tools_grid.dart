import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Compact single-row horizontal strip of pinned tool shortcuts at the top of
/// a populated library, ending with More tools. Uses the app's themed
/// [ActionChip] styling so quick actions match the library's filter chips.
///
/// When [interactive] is false (used for the preview in Manage Quick tools),
/// the strip remains horizontally scrollable while its chips ignore taps,
/// focus, and semantics.
class ToolsGrid extends StatelessWidget {
  const ToolsGrid({
    super.key,
    required this.tools,
    required this.onTool,
    required this.onMore,
    this.enabled = true,
    this.interactive = true,
  });

  final List<AppTool> tools;
  final ValueChanged<ToolId> onTool;
  final VoidCallback onMore;
  final bool enabled;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = tools.take(AppTools.maxPinned).toList();
    Widget row = Row(
      children: [
        for (final t in shown) ...[
          _CompactToolChip(
            key: ValueKey('tool-${t.id.name}'),
            icon: t.icon,
            label: t.localizedLabel(l10n),
            enabled: enabled,
            onTap: () => onTool(t.id),
          ),
          const SizedBox(width: 8),
        ],
        // Browsing stays possible while a job runs.
        _CompactToolChip(
          key: const ValueKey('tool-more'),
          icon: Icons.apps_rounded,
          label: l10n.toolsMoreTools,
          emphasized: true,
          onTap: onMore,
        ),
      ],
    );
    if (!interactive) {
      row = ExcludeSemantics(
        child: ExcludeFocus(child: IgnorePointer(child: row)),
      );
    }
    final strip = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 10),
      child: row,
    );
    if (!interactive) return strip;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.toolsQuickTools,
      child: strip,
    );
  }
}

class _CompactToolChip extends StatelessWidget {
  const _CompactToolChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = !enabled
        ? scheme.onSurface.withValues(alpha: 0.38)
        : (emphasized ? scheme.onSecondaryContainer : scheme.onSurface);

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: ActionChip(
        avatar: Icon(icon, size: 18, color: fg),
        label: Text(
          label,
          maxLines: 1,
          style: theme.textTheme.labelLarge?.copyWith(color: fg),
        ),
        backgroundColor: emphasized ? scheme.secondaryContainer : null,
        side: emphasized ? const BorderSide(color: Colors.transparent) : null,
        onPressed: enabled ? onTap : null,
      ),
    );
  }
}

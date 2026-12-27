import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The "Anti-theft watermark" control on the capture screen.
///
/// Off: a single tappable row. On: it expands to show the stamp text as an
/// obvious, tappable field, so editing is one tap away and never hidden
/// behind a tiny icon.
class WatermarkCard extends StatelessWidget {
  const WatermarkCard({
    super.key,
    required this.enabled,
    required this.text,
    required this.onChanged,
    required this.onEdit,
    this.disabled = false,
  });

  final bool enabled;
  final String text;
  final ValueChanged<bool> onChanged;
  final VoidCallback onEdit;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              toggled: enabled,
              label: l10n.watermarkTitle,
              child: InkWell(
                onTap: disabled ? null : () => onChanged(!enabled),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: enabled
                              ? scheme.primary
                              : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          enabled
                              ? Icons.verified_user_rounded
                              : Icons.shield_outlined,
                          color: enabled
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.watermarkTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              enabled
                                  ? l10n.watermarkSubtitleOn
                                  : l10n.watermarkSubtitleOff,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ExcludeSemantics(
                        child: Switch.adaptive(
                          value: enabled,
                          onChanged: disabled ? null : onChanged,
                          thumbIcon: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? const Icon(Icons.check)
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (enabled)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 14),
                child: Semantics(
                  button: true,
                  label: l10n.watermarkEditSemantics(text),
                  child: Material(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: disabled ? null : onEdit,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l10n.commonEdit,
                                maxLines: 1,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

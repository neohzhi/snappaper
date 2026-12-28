import 'dart:async' show unawaited;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/l10n/locale_controller.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Opens Snappaper's themed modal bottom sheet with rounded language selection
/// cards (System Default + 5 supported locales using native endonyms and zero
/// country flags).
Future<void> showLanguagePickerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const LanguagePickerSheet(),
  );
}

/// Theme-native bottom sheet content for choosing Snappaper's display language.
class LanguagePickerSheet extends ConsumerWidget {
  const LanguagePickerSheet({super.key});

  void _select(BuildContext context, WidgetRef ref, Locale? locale) {
    HapticFeedback.selectionClick();
    unawaited(ref.read(localeProvider.notifier).setLocale(locale));
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final localeState = ref.watch(localeProvider);
    final activeOverride = localeState.overrideLocale;
    final resolvedSystem = localeState.resolvedSystemLocale;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(16, 4, 16, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 14),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.languagePickerTitle,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            _LanguageOptionCard(
              icon: Icons.phone_android_rounded,
              title: l10n.languageSystemDefault,
              subtitle: l10n.languageSystemSubtitle(
                languageEndonym(resolvedSystem),
              ),
              selected: activeOverride == null,
              onTap: () => _select(context, ref, null),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < kSupportedLocales.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Builder(
                builder: (context) {
                  final locale = kSupportedLocales[i];
                  final endonym = languageEndonym(locale);
                  final localized = localizedLanguageName(l10n, locale);
                  return _LanguageOptionCard(
                    icon: Icons.translate_rounded,
                    title: endonym,
                    subtitle: localized == endonym ? null : localized,
                    selected: activeOverride == locale,
                    onTap: () => _select(context, ref, locale),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(20);
    final bgColor = selected
        ? scheme.primaryContainer.withValues(alpha: 0.45)
        : scheme.surfaceContainer;
    final borderColor = selected
        ? scheme.primary
        : scheme.outlineVariant.withValues(alpha: 0.5);

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: borderColor, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.primary
                          : scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: selected
                          ? scheme.onPrimary
                          : scheme.onSecondaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ExcludeSemantics(child: _SelectionBadge(selected: selected)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionBadge extends StatelessWidget {
  const _SelectionBadge({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : Colors.transparent,
        border: selected
            ? null
            : Border.all(color: scheme.outlineVariant, width: 1.75),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 16, color: scheme.onPrimary)
          : null,
    );
  }
}

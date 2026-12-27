import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/providers/package_info_provider.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/onboarding/onboarding_screen.dart';
import 'package:snappaper/core/widgets/version_tap_unlock.dart';
import 'package:snappaper/features/legal/licenses_screen.dart';
import 'package:snappaper/features/legal/privacy_policy_screen.dart';
import 'package:snappaper/features/legal/terms_of_service_screen.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// What the app is, its version and what it does.
///
/// The version label is the hidden developer gesture ([VersionTapUnlock]):
/// seven quick taps turn developer options on (the first time after a
/// confirmation) or off. It has no press effect.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _onUnlock(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final dev = ref.read(developerSettingsProvider);
    final notifier = ref.read(developerSettingsProvider.notifier);
    unawaited(HapticFeedback.mediumImpact());
    if (dev.developerMode) {
      notifier.disable();
      AppSnack.show(
        context,
        l10n.aboutDevOffSnack,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    // Guard: the first time, ask before turning it on.
    if (!dev.warningAcknowledged) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final dl10n = AppLocalizations.of(ctx);
          return AlertDialog(
            icon: const Icon(Icons.developer_mode_rounded),
            title: Text(dl10n.aboutDevEnableTitle),
            content: Text(dl10n.aboutDevEnableBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(dl10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(dl10n.aboutDevEnableConfirm),
              ),
            ],
          );
        },
      );
      if (ok != true || !context.mounted) return;
    }
    notifier.enableAfterWarning();
    if (context.mounted) {
      AppSnack.show(context, l10n.aboutDevOnSnack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final info = ref.watch(packageInfoProvider);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final muted = text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle), centerTitle: true),
      body: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(16, 12, 16, 28 + bottom),
        children: [
          Center(
            child: Column(
              children: [
                const _AppIconBadge(),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.appTitle,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                info.when(
                  loading: () => const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, _) =>
                      Text(l10n.aboutVersionUnavailable, style: muted),
                  data: (i) => VersionTapUnlock(
                    label: l10n.aboutVersion(i.version, i.buildNumber),
                    style: muted,
                    onUnlock: () => _onUnlock(context, ref),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _AboutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aboutTaglineTitle,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.aboutTaglineBody,
                  style: muted?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          SettingsSectionHeader(l10n.aboutSectionFeatures),
          _AboutCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _FeatureRow(
                  icon: Icons.crop_free_rounded,
                  color: const Color(0xFF4F8DF7),
                  title: l10n.aboutFeatureCropTitle,
                  description: l10n.aboutFeatureCropDesc,
                ),
                const _FeatureDivider(),
                _FeatureRow(
                  icon: Icons.auto_fix_high_rounded,
                  color: const Color(0xFF43A047),
                  title: l10n.aboutFeatureFiltersTitle,
                  description: l10n.aboutFeatureFiltersDesc,
                ),
                const _FeatureDivider(),
                _FeatureRow(
                  icon: Icons.text_snippet_outlined,
                  color: const Color(0xFFF9A825),
                  title: l10n.aboutFeatureOcrTitle,
                  description: l10n.aboutFeatureOcrDesc,
                ),
                const _FeatureDivider(),
                _FeatureRow(
                  icon: Icons.picture_as_pdf_outlined,
                  color: const Color(0xFF8E63CE),
                  title: l10n.aboutFeaturePdfTitle,
                  description: l10n.aboutFeaturePdfDesc,
                ),
              ],
            ),
          ),
          SettingsSectionHeader(l10n.aboutSectionLegal),
          _AboutCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsNavRow(
                  icon: Icons.privacy_tip_outlined,
                  title: l10n.aboutPrivacyPolicy,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PrivacyPolicyScreen(),
                    ),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.description_outlined,
                  title: l10n.aboutTermsOfService,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TermsOfServiceScreen(),
                    ),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.slideshow_rounded,
                  title: l10n.aboutReplayIntro,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OnboardingScreen(replay: true),
                    ),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.code_rounded,
                  title: l10n.aboutOpenSourceLicenses,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LicensesScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded, outlined card like the About screens of the sister apps.
class _AboutCard extends StatelessWidget {
  const _AboutCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _FeatureDivider extends StatelessWidget {
  const _FeatureDivider();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Divider(
      height: 1,
      indent: 72,
      color: scheme.outlineVariant.withValues(alpha: 0.5),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 21, color: color),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The app icon in a gradient ring (as on the sister apps' About screens).
/// Uses `assets/icons/sp_rounded_256.png` (list it under `flutter: assets:`
/// in pubspec.yaml); a scanner icon is shown if the asset is missing.
class _AppIconBadge extends StatelessWidget {
  const _AppIconBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallback = Icon(
      Icons.document_scanner_outlined,
      size: 40,
      color: scheme.primary,
    );
    return ExcludeSemantics(
      child: Container(
        width: 92,
        height: 92,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [scheme.primary, scheme.primary.withValues(alpha: 0.3)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surface,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/icons/sp_rounded_256.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
          ),
        ),
      ),
    );
  }
}

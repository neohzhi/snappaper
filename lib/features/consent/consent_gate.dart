import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/consent/consent_provider.dart';
import 'package:snappaper/features/consent/start_destination.dart';
import 'package:snappaper/features/legal/privacy_policy_screen.dart';
import 'package:snappaper/features/legal/terms_of_service_screen.dart';
import 'package:snappaper/features/onboarding/onboarding_screen.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Shows [child] once the current Terms and Privacy Policy are accepted and
/// the first-run intro is done, and the consent screen (then the intro) until
/// then. Nothing behind the gate is built before that, so no scan is touched
/// before acceptance. [resolveStart] makes the decision.
class ConsentGate extends ConsumerWidget {
  const ConsentGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(consentProvider);
    return switch (resolveStart(consent, currentVersion: kTermsVersion)) {
      StartDestination.consent => ConsentScreen(
        showAgeCheck: !consent.ageConfirmed,
      ),
      StartDestination.reconsent => ConsentScreen(
        reconsent: true,
        showAgeCheck: !consent.ageConfirmed,
      ),
      StartDestination.onboarding => const OnboardingScreen(),
      StartDestination.app => child,
    };
  }
}

/// First-run (or "we updated the documents") screen: what the app does with
/// your data in three lines, the two documents, a checkbox and one button. The
/// button stays disabled until the box is ticked (and, if asked, the separate
/// age box); if the choice cannot be saved, the person stays here with a
/// notice and can try again.
class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({
    super.key,
    this.reconsent = false,
    this.showAgeCheck = true,
  });

  final bool reconsent;

  /// Ask for the self-declared "13 or older" answer. Off once it was given.
  final bool showAgeCheck;

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  bool _agreed = false;
  bool _ageOk = false;
  bool _busy = false;

  bool get _canContinue => _agreed && (!widget.showAgeCheck || _ageOk);
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = _openTerms;
    _privacyTap = TapGestureRecognizer()..onTap = _openPrivacy;
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  void _openTerms() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const TermsOfServiceScreen()));

  void _openPrivacy() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen()));

  Future<void> _agree() async {
    setState(() => _busy = true);
    final saved = await ref
        .read(consentProvider.notifier)
        .accept(ageConfirmed: widget.showAgeCheck && _ageOk);
    if (saved) return; // the gate swaps this screen for the app
    if (!mounted) return;
    AppSnack.show(context, AppLocalizations.of(context).consentSaveError);
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final link = TextStyle(
      color: scheme.onSurface,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
    );

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 32, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.verified_user_rounded,
                        size: 44,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        widget.reconsent
                            ? l10n.consentTitleReconsent
                            : l10n.consentTitleFirst,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.reconsent
                          ? l10n.consentIntroReconsent(kAppName)
                          : l10n.consentIntroFirst(kAppName),
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _Point(
                      icon: Icons.phone_android_rounded,
                      text: l10n.consentPointLocal,
                    ),
                    _Point(
                      icon: Icons.block_rounded,
                      text: l10n.consentPointNoTracking,
                    ),
                    _Point(
                      icon: Icons.ios_share_rounded,
                      text: l10n.consentPointNoBackup,
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined),
                      title: Text(l10n.aboutTermsOfService),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _openTerms,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: Text(l10n.aboutPrivacyPolicy),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _openPrivacy,
                    ),
                    const SizedBox(height: 8),
                    MergeSemantics(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _agreed = !_agreed),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 56),
                          child: Row(
                            children: [
                              Checkbox(
                                value: _agreed,
                                onChanged: (v) =>
                                    setState(() => _agreed = v ?? false),
                              ),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    style: text.bodyMedium,
                                    children: [
                                      TextSpan(text: l10n.consentAgreePrefix),
                                      TextSpan(
                                        text: l10n.aboutTermsOfService,
                                        style: link,
                                        recognizer: _termsTap,
                                      ),
                                      TextSpan(text: l10n.consentAgreeMiddle),
                                      TextSpan(
                                        text: l10n.aboutPrivacyPolicy,
                                        style: link,
                                        recognizer: _privacyTap,
                                      ),
                                      TextSpan(text: l10n.consentAgreeSuffix),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (widget.showAgeCheck)
                      MergeSemantics(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _ageOk = !_ageOk),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: _ageOk,
                                  onChanged: (v) =>
                                      setState(() => _ageOk = v ?? false),
                                ),
                                Expanded(
                                  child: Text(
                                    l10n.consentAgeConfirm,
                                    style: text.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 16),
              child: Column(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: double.infinity,
                      minHeight: 52,
                    ),
                    child: FilledButton(
                      onPressed: _canContinue && !_busy ? _agree : null,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              l10n.consentContinue,
                              textAlign: TextAlign.center,
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.consentDeclineNote,
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, color: scheme.primary)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

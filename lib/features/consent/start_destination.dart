import 'package:snappaper/features/consent/consent_provider.dart';

/// What the app shows first.
enum StartDestination {
  /// Never accepted: the consent screen.
  consent,

  /// Accepted an older version: the short "we updated our terms" screen.
  reconsent,

  /// Accepted, but the intro was not finished yet.
  onboarding,

  /// Everything is current: the app.
  app,
}

/// The one place that decides which screen comes first. Pure, so every state
/// can be tested without a widget tree.
StartDestination resolveStart(
  ConsentState state, {
  required int currentVersion,
}) {
  if (state.acceptedVersion <= 0) return StartDestination.consent;
  if (state.acceptedVersion < currentVersion) {
    return StartDestination.reconsent;
  }
  if (!state.onboardingDone) return StartDestination.onboarding;
  return StartDestination.app;
}

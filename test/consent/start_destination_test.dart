import 'package:flutter_test/flutter_test.dart';

import 'package:snappaper/features/consent/consent_provider.dart';
import 'package:snappaper/features/consent/start_destination.dart';

void main() {
  const current = 3;
  StartDestination at(ConsentState s) =>
      resolveStart(s, currentVersion: current);

  test('first run: consent', () {
    expect(at(const ConsentState()), StartDestination.consent);
  });

  test('accepted but the intro is not finished: onboarding', () {
    expect(
      at(const ConsentState(acceptedVersion: current)),
      StartDestination.onboarding,
    );
  });

  test('returning, everything current: the app', () {
    expect(
      at(const ConsentState(acceptedVersion: current, onboardingDone: true)),
      StartDestination.app,
    );
  });

  test('an older accepted version: the short re-consent screen', () {
    expect(
      at(const ConsentState(acceptedVersion: 1, onboardingDone: true)),
      StartDestination.reconsent,
    );
  });

  test('no state reaches the app without current acceptance', () {
    for (final v in [0, 1, 2]) {
      for (final done in [true, false]) {
        expect(
          at(ConsentState(acceptedVersion: v, onboardingDone: done)),
          isNot(StartDestination.app),
        );
      }
    }
  });
}

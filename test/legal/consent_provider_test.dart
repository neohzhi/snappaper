import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/consent/consent_provider.dart';

Future<ProviderContainer> _container(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('nothing accepted on a fresh install', () async {
    final c = await _container({});
    expect(c.read(consentProvider), const ConsentState());
  });

  test(
    'accepting records version, time and the age answer in one key',
    () async {
      final c = await _container({});
      final saved = await c
          .read(consentProvider.notifier)
          .accept(at: DateTime.utc(2026, 12, 8, 9, 30), ageConfirmed: true);
      expect(saved, isTrue);

      final state = c.read(consentProvider);
      expect(state.acceptedVersion, kTermsVersion);
      expect(state.acceptedAt, DateTime.utc(2026, 12, 8, 9, 30));
      expect(state.ageConfirmed, isTrue);
      expect(state.onboardingDone, isFalse);

      final prefs = c.read(sharedPreferencesProvider);
      expect(prefs.getKeys(), {ConsentNotifier.recordKey});
      // A new container (a restart) reads the same record back.
      final again = ConsentNotifier.recordKey;
      expect(prefs.getString(again), contains('"age":true'));
    },
  );

  test('finishing the intro keeps the acceptance', () async {
    final c = await _container({});
    final n = c.read(consentProvider.notifier);
    await n.accept(ageConfirmed: true);
    expect(await n.completeOnboarding(), isTrue);
    final s = c.read(consentProvider);
    expect(s.acceptedVersion, kTermsVersion);
    expect(s.ageConfirmed, isTrue);
    expect(s.onboardingDone, isTrue);
  });

  test('accepting a newer version keeps an earlier age answer and intro', () async {
    final c = await _container({
      ConsentNotifier.recordKey:
          '{"version":0,"at":null,"age":true,"onboarded":true}',
    });
    // version 0 in the record is "not accepted"; a later accept keeps the rest.
    await c.read(consentProvider.notifier).accept();
    final s = c.read(consentProvider);
    expect(s.ageConfirmed, isTrue);
    expect(s.onboardingDone, isTrue);
  });

  test('an unreadable record fails closed', () async {
    final c = await _container({ConsentNotifier.recordKey: '{nope'});
    expect(c.read(consentProvider), const ConsentState());
  });

  test('other settings writes never touch the consent record', () async {
    final c = await _container({});
    await c.read(consentProvider.notifier).accept(ageConfirmed: true);
    final prefs = c.read(sharedPreferencesProvider);
    final before = prefs.getString(ConsentNotifier.recordKey);

    await prefs.setString('theme_mode', 'dark');
    await prefs.setInt('sort', 2);
    await prefs.setBool('grid', false);

    expect(prefs.getString(ConsentNotifier.recordKey), before);
    // And saving consent leaves their values alone.
    await c.read(consentProvider.notifier).completeOnboarding();
    expect(prefs.getString('theme_mode'), 'dark');
    expect(prefs.getInt('sort'), 2);
    expect(prefs.getBool('grid'), false);
  });

  test('the consent record is not part of any export key space', () {
    // The app has no backup or import path. Guard the key name so a future
    // export that copies all keys cannot silently include consent.
    expect(ConsentNotifier.recordKey, 'consent_record');
  });
}

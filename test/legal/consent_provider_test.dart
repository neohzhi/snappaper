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
    expect(c.read(consentProvider), 0);
  });

  test('accepting records the current version and a timestamp', () async {
    final c = await _container({});
    final saved = await c
        .read(consentProvider.notifier)
        .accept(at: DateTime.utc(2026, 12, 8, 9, 30));
    expect(saved, isTrue);
    expect(c.read(consentProvider), kTermsVersion);

    final prefs = c.read(sharedPreferencesProvider);
    expect(prefs.getInt(ConsentNotifier.acceptedVersionKey), kTermsVersion);
    expect(
      prefs.getString(ConsentNotifier.acceptedAtKey),
      '2026-12-08T09:30:00.000Z',
    );
  });

  test(
    'an older accepted version asks again, a current one does not',
    () async {
      final old = await _container({ConsentNotifier.acceptedVersionKey: 0});
      expect(old.read(consentProvider) >= kTermsVersion, isFalse);

      final current = await _container({
        ConsentNotifier.acceptedVersionKey: kTermsVersion,
      });
      expect(current.read(consentProvider) >= kTermsVersion, isTrue);
    },
  );
}

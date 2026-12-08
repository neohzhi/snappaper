import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/legal/legal_content.dart' show kLegalVersion;

/// Version of the Terms and Privacy Policy the app currently asks people to
/// accept. It follows `kLegalVersion` in `legal_content.dart`: raise that one
/// when the text changes materially, which invalidates prior consent and shows
/// the consent screen again.
const int kTermsVersion = kLegalVersion;

/// Device-level record of which version of the legal documents was accepted
/// (0 = never accepted). It lives only in this device's SharedPreferences: the
/// app has no backup, export or import path that could carry it elsewhere.
class ConsentNotifier extends Notifier<int> {
  static const acceptedVersionKey = 'accepted_terms_version';

  /// When the documents were accepted: UTC, ISO 8601. Kept for the record;
  /// nothing reads it back.
  static const acceptedAtKey = 'accepted_terms_at';

  @override
  int build() {
    try {
      return ref.read(sharedPreferencesProvider).getInt(acceptedVersionKey) ??
          0;
    } catch (_) {
      // Fail closed: not accepted, so the consent screen is shown.
      return 0;
    }
  }

  /// Records acceptance of [kTermsVersion]. Returns false, and leaves the state
  /// unchanged so the screen stays up and the person can try again, if the
  /// record could not be saved. The version is written last: the gate trusts
  /// only the version, so an interrupted save can never count as consent.
  Future<bool> accept({DateTime? at}) async {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final stamp = (at ?? DateTime.now()).toUtc().toIso8601String();
      final stampSaved = await prefs.setString(acceptedAtKey, stamp);
      final versionSaved =
          stampSaved && await prefs.setInt(acceptedVersionKey, kTermsVersion);
      if (!versionSaved) return false;
      state = kTermsVersion;
      return true;
    } catch (_) {
      return false;
    }
  }
}

final consentProvider = NotifierProvider<ConsentNotifier, int>(
  ConsentNotifier.new,
);

import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/legal/legal_content.dart' show kLegalVersion;

/// Version of the Terms and Privacy Policy the app currently asks people to
/// accept. It follows `kLegalVersion` in `legal_content.dart`: raise that one
/// when the text changes materially, which invalidates prior consent and shows
/// the consent screen again.
const int kTermsVersion = kLegalVersion;

/// What this device remembers about consent and the first-run intro.
@immutable
class ConsentState {
  const ConsentState({
    this.acceptedVersion = 0,
    this.acceptedAt,
    this.ageConfirmed = false,
    this.onboardingDone = false,
  });

  /// Version of the documents accepted (0 = never accepted).
  final int acceptedVersion;

  /// When they were accepted (UTC).
  final DateTime? acceptedAt;

  /// The person ticked "I am 13 or older". Self-declared; only this yes is
  /// stored, never an age or a birthdate.
  final bool ageConfirmed;

  /// The first-run intro was finished or skipped.
  final bool onboardingDone;

  ConsentState copyWith({
    int? acceptedVersion,
    DateTime? acceptedAt,
    bool? ageConfirmed,
    bool? onboardingDone,
  }) => ConsentState(
    acceptedVersion: acceptedVersion ?? this.acceptedVersion,
    acceptedAt: acceptedAt ?? this.acceptedAt,
    ageConfirmed: ageConfirmed ?? this.ageConfirmed,
    onboardingDone: onboardingDone ?? this.onboardingDone,
  );

  Map<String, Object?> toJson() => {
    'version': acceptedVersion,
    'at': acceptedAt?.toUtc().toIso8601String(),
    'age': ageConfirmed,
    'onboarded': onboardingDone,
  };

  static ConsentState? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final version = raw['version'];
    if (version is! int) return null;
    final at = raw['at'];
    return ConsentState(
      acceptedVersion: version,
      acceptedAt: at is String ? DateTime.tryParse(at) : null,
      ageConfirmed: raw['age'] == true,
      onboardingDone: raw['onboarded'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ConsentState &&
      other.acceptedVersion == acceptedVersion &&
      other.acceptedAt == acceptedAt &&
      other.ageConfirmed == ageConfirmed &&
      other.onboardingDone == onboardingDone;

  @override
  int get hashCode =>
      Object.hash(acceptedVersion, acceptedAt, ageConfirmed, onboardingDone);
}

/// Device-level consent record. It lives only in this device's
/// SharedPreferences, in ONE key written in ONE call, so the version, the
/// time, the age answer and the intro flag can never be half saved. The app
/// has no backup, export or import path that could carry it elsewhere, and no
/// other setting writes this key (so a default can never overwrite it).
class ConsentNotifier extends Notifier<ConsentState> {
  static const recordKey = 'consent_record';

  @override
  ConsentState build() {
    try {
      final prefs = ref.watch(sharedPreferencesProvider);
      final raw = prefs.getString(recordKey);
      if (raw != null) {
        // A record that cannot be read counts as "not accepted" (fail closed).
        return ConsentState.fromJson(jsonDecode(raw)) ?? const ConsentState();
      }
    } catch (_) {
      // Fail closed: not accepted, so the consent screen is shown.
    }
    return const ConsentState();
  }

  Future<bool> _save(ConsentState next) async {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final saved = await prefs.setString(recordKey, jsonEncode(next.toJson()));
      if (!saved) return false;
      state = next;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Records acceptance of [kTermsVersion]. [ageConfirmed] adds the age
  /// answer; an earlier yes is kept. Returns false, and leaves the state
  /// unchanged so the screen stays up and the person can try again, if the
  /// record could not be saved.
  Future<bool> accept({DateTime? at, bool ageConfirmed = false}) => _save(
    state.copyWith(
      acceptedVersion: kTermsVersion,
      acceptedAt: (at ?? DateTime.now()).toUtc(),
      ageConfirmed: state.ageConfirmed || ageConfirmed,
    ),
  );

  /// Marks the first-run intro as finished (or skipped). Same contract as
  /// [accept].
  Future<bool> completeOnboarding() =>
      _save(state.copyWith(onboardingDone: true));
}

final consentProvider = NotifierProvider<ConsentNotifier, ConsentState>(
  ConsentNotifier.new,
);

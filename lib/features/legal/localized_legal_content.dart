import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/features/legal/legal_model.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Builds the localized Privacy Policy shown inside the app.
///
/// The canonical English source in `legal_content.dart` remains untouched so
/// `tool/generate_legal_docs.py` and `test/legal/legal_content_test.dart` stay
/// synchronized with the hosted legal documents in `docs/legal/`.
LegalDocument localizedPrivacyPolicy(AppLocalizations l10n) => LegalDocument(
  title: l10n.privacyTitle(kAppName),
  intro: l10n.privacyIntro(kAppName),
  sections: [
    LegalSection(
      number: '1',
      title: l10n.privacyS1Title,
      lines: [
        l10n.privacyS1L1(kAppName),
        l10n.privacyS1L2,
        l10n.privacyS1L3,
        l10n.privacyS1L4,
        l10n.privacyS1L5,
        l10n.privacyS1L6,
        l10n.privacyS1L7,
      ],
    ),
    LegalSection(
      number: '2',
      title: l10n.privacyS2Title,
      lines: [l10n.privacyS2L1, l10n.privacyS2L2, l10n.privacyS2L3],
    ),
    LegalSection(
      number: '3',
      title: l10n.privacyS3Title,
      lines: [l10n.privacyS3L1(kAppName)],
    ),
    LegalSection(
      number: '4',
      title: l10n.privacyS4Title,
      lines: [
        l10n.privacyS4L1(kAppName),
        l10n.privacyS4L2,
        l10n.privacyS4L3(kAppName),
        l10n.privacyS4L4,
        l10n.privacyS4L5,
      ],
    ),
    LegalSection(
      number: '5',
      title: l10n.privacyS5Title,
      lines: [l10n.privacyS5L1, l10n.privacyS5L2(kAppName)],
    ),
    LegalSection(
      number: '6',
      title: l10n.privacyS6Title,
      lines: [l10n.privacyS6L1(kAppName), l10n.privacyS6L2],
    ),
    LegalSection(
      number: '7',
      title: l10n.privacyS7Title,
      lines: [
        l10n.privacyS7L1,
        l10n.privacyS7L2,
        l10n.privacyS7L3,
        l10n.privacyS7L4,
        l10n.privacyS7L5,
      ],
    ),
    LegalSection(
      number: '8',
      title: l10n.privacyS8Title,
      lines: [l10n.privacyS8L1(kAppName), l10n.privacyS8L2],
    ),
    LegalSection(
      number: '9',
      title: l10n.privacyS9Title,
      lines: [l10n.privacyS9L1(kAppName)],
    ),
    LegalSection(
      number: '10',
      title: l10n.privacyS10Title,
      lines: [l10n.privacyS10L1],
    ),
    LegalSection(
      number: '11',
      title: l10n.privacyS11Title,
      lines: [
        l10n.privacyS11L1,
        l10n.privacyS11L2,
        l10n.privacyS11L3(kSupportEmail),
        l10n.privacyS11L4,
      ],
    ),
  ],
);

/// Builds the localized Terms of Service shown inside the app.
LegalDocument localizedTermsOfService(AppLocalizations l10n) => LegalDocument(
  title: l10n.termsTitle(kAppName),
  intro: l10n.termsIntro(kAppName),
  sections: [
    LegalSection(
      number: '1',
      title: l10n.termsS1Title,
      lines: [l10n.termsS1L1(kAppName)],
    ),
    LegalSection(
      number: '2',
      title: l10n.termsS2Title,
      lines: [l10n.termsS2L1(kAppName)],
    ),
    LegalSection(
      number: '3',
      title: l10n.termsS3Title,
      lines: [l10n.termsS3L1(kAppName)],
    ),
    LegalSection(
      number: '4',
      title: l10n.termsS4Title,
      lines: [
        l10n.termsS4L1(kAppName),
        l10n.termsS4L2,
        l10n.termsS4L3,
        l10n.termsS4L4,
        l10n.termsS4L5,
      ],
    ),
    LegalSection(
      number: '5',
      title: l10n.termsS5Title,
      lines: [l10n.termsS5L1(kAppName), l10n.termsS5L2],
    ),
    LegalSection(
      number: '6',
      title: l10n.termsS6Title,
      lines: [l10n.termsS6L1, l10n.termsS6L2(kAppName)],
    ),
    LegalSection(
      number: '7',
      title: l10n.termsS7Title,
      lines: [l10n.termsS7L1(kAppName), l10n.termsS7L2(kAppName)],
    ),
    LegalSection(
      number: '8',
      title: l10n.termsS8Title,
      lines: [
        l10n.termsS8L1(kAppName),
        l10n.termsS8L2,
        l10n.termsS8L3,
        l10n.termsS8L4,
        l10n.termsS8L5,
      ],
    ),
    LegalSection(
      number: '9',
      title: l10n.termsS9Title,
      lines: [
        l10n.termsS9L1(kAppName),
        l10n.termsS9L2,
        l10n.termsS9L3,
        l10n.termsS9L4,
        l10n.termsS9L5,
        l10n.termsS9L6,
        l10n.termsS9L7,
      ],
    ),
    LegalSection(
      number: '10',
      title: l10n.termsS10Title,
      lines: [l10n.termsS10L1(kAppName)],
    ),
    LegalSection(
      number: '11',
      title: l10n.termsS11Title,
      lines: [l10n.termsS11L1, l10n.termsS11L2, l10n.termsS11L3(kAppName)],
    ),
    LegalSection(
      number: '12',
      title: l10n.termsS12Title,
      lines: [l10n.termsS12L1, l10n.termsS12L2],
    ),
    LegalSection(
      number: '13',
      title: l10n.termsS13Title,
      lines: [
        l10n.termsS13L1(kAppName),
        l10n.termsS13L2,
        l10n.termsS13L3(kSupportEmail),
      ],
    ),
  ],
);

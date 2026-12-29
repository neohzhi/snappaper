import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/features/legal/legal_model.dart';

/// The Terms of Service and Privacy Policy, written once. The in-app viewer
/// renders these directly, and `tool/generate_legal_docs.py` turns the same
/// file into the hosted HTML and Markdown copies in `docs/legal/`.
///
/// Keep this file in the plain shape the generator reads: adjacent single-quoted
/// strings, `$kAppName` and `$kSupportEmail` as the only interpolations,
/// `**bold**` for emphasis and a leading "• " for bullets.
///
/// Whenever the text changes in a way that matters to the person accepting it,
/// raise [kLegalVersion] (which re-asks for consent) and update
/// [kLegalLastUpdatedDate]. Run the generator afterwards.

/// Integer version of the two documents. [kTermsVersion] in the consent
/// provider follows it.
const int kLegalVersion = 1;

final DateTime kLegalLastUpdatedDate = DateTime(2026, 12, 9);

const LegalDocument kPrivacyPolicy = LegalDocument(
  title: 'Privacy Policy for $kAppName',
  intro:
      '$kAppName ("we", "our", or "the app") is a document scanner that '
      'works on your device. It is published by Neoh Kai Zhi, an individual '
      'developer based in Malaysia. This Privacy Policy explains what the app '
      'does with your information. In short: there are no accounts, no ads, '
      'no analytics and no tracking, and the app has no servers that receive '
      'your documents.',
  sections: [
    LegalSection(
      number: '1',
      title: 'What Stays on Your Device',
      lines: [
        '$kAppName keeps the following in its private app storage on your '
            'phone:',

        '• The photos and pages you scan or import, including ID cards, '
            'contracts and anything else you choose to scan.',

        '• Text recognised from your pages (OCR) and the search index built '
            'from it.',

        '• Signatures you draw.',

        '• Document titles, favourites and your settings, such as theme, '
            'camera options and sort order.',

        '• A record of which version of these documents you accepted, and '
            'when; that you confirmed you are 13 or older (only that yes, '
            'never your age or birthdate); and whether you finished the '
            'intro.',

        'The developer cannot see, receive or recover any of this.',
      ],
    ),

    LegalSection(
      number: '2',
      title: 'Permissions',
      lines: [
        '• **Camera:** used only to scan documents. No audio is recorded.',

        '• **Photos and files:** used only when you import a photo or file, '
            'and to save a scan to your gallery when you ask the app to. On '
            'Android 9 and older, the app asks for storage write access only '
            'for that "save to gallery" action.',

        'The app does not use your location, contacts or microphone.',
      ],
    ),

    LegalSection(
      number: '3',
      title: 'No Accounts, Ads, Analytics or Tracking',
      lines: [
        '$kAppName has no accounts or sign-in, shows no ads, and contains '
            'no advertising, analytics, crash-reporting or attribution '
            'components. It does not build a profile of you and does not '
            'track you across apps or websites.',
      ],
    ),

    LegalSection(
      number: '4',
      title: 'Third-Party Components',
      lines: [
        '• **Google ML Kit text recognition** reads the text on your pages '
            'on your device, using models bundled in the app. $kAppName does '
            'not send your images or recognised text to Google or anyone '
            'else.',

        '• **Diagnostics:** Google documents that the ML Kit SDK may send '
            'diagnostic information to Google over HTTPS: device information '
            'such as manufacturer, model and operating system version, app '
            'information such as package name and version, performance '
            'metrics, and per-installation identifiers that are not intended '
            'to identify you or your device. This is not your document '
            'content.',

        '• **Android:** release builds of $kAppName do not request network '
            'permission, so this diagnostic traffic cannot be sent.',

        '• **iPhone and iPad:** the operating system does not let an app '
            'switch its network access off, so ML Kit may send the '
            'diagnostics described above. Google describes its practices at '
            'developers.google.com/ml-kit/ios-data-disclosure and '
            'developers.google.com/ml-kit/android-data-disclosure.',

        'The developer does not receive any of this information.',
      ],
    ),

    LegalSection(
      number: '5',
      title: 'Home Screen Widgets',
      lines: [
        'The widgets show how many documents you have, your favourites and '
            'the date of your last scan. The "Recent scans" widget also '
            'shows the titles and page counts of your latest documents on '
            'your home screen, where other people may see them. If a title '
            'is sensitive, rename the document or do not add that widget.',

        'Widget data stays on your device and is shared only between '
            '$kAppName and its own widgets.',
      ],
    ),

    LegalSection(
      number: '6',
      title: 'Sharing and Exporting',
      lines: [
        'Nothing leaves your device unless you export or share it. When '
            'you share a PDF or image, it goes to the app you pick in the '
            'system share sheet, and that app\'s own privacy policy applies. '
            '$kAppName does not see where you send it.',

        'Tapping the email button in the app opens your email app with a '
            'new message to the address in the Contact section. Nothing is '
            'sent until you send it yourself.',
      ],
    ),

    LegalSection(
      number: '7',
      title: 'Backups, Retention and Deletion',
      lines: [
        '• Documents are kept until you delete them or uninstall the app. '
            'Deleting a document removes its files from the app. A '
            'recoverable copy may stay in temporary storage for a few hours '
            'so that Undo works, and is then cleaned up automatically.',

        '• Uninstalling the app deletes everything it stored.',

        '• The app\'s data is excluded from cloud and device backups on '
            'both Android and iOS. If you lose, reset or replace your phone, '
            'or uninstall the app, your scans cannot be restored. Export or '
            'share copies of anything you need to keep.',

        '• Settings, then "Delete all my data" removes all '
            'documents, signatures and settings from the app at once. That '
            'includes the record of your acceptance, so the app asks you to '
            'accept these documents again. It cannot be undone.',

        '• Because the developer holds no data about you on any server, '
            'there is nothing for the developer to access, correct or delete '
            'on your behalf. You can do all of that yourself in the app.',
      ],
    ),

    LegalSection(
      number: '8',
      title: 'Security',
      lines: [
        'Your documents sit in the app\'s private storage, protected by '
            'your phone\'s operating system and, if you have set one, your '
            'screen lock and device encryption. $kAppName does not add its '
            'own encryption on top.',

        'Documents such as IDs are sensitive: use a screen lock and be '
            'careful where you share exported copies. No method of storage '
            'is completely secure, and we cannot guarantee absolute '
            'security.',
      ],
    ),

    LegalSection(
      number: '9',
      title: 'Children',
      lines: [
        '$kAppName is not directed at children under 13, and it does not '
            'knowingly collect personal information from anyone. The app asks '
            'you to confirm that you are 13 or older. That answer is '
            'self-declared: the app cannot check it, and it keeps only your '
            'yes, not your age or birthdate.',
      ],
    ),

    LegalSection(
      number: '10',
      title: 'Changes to This Policy',
      lines: [
        'If the app\'s behaviour changes in a way that affects this policy, '
            'for example by adding a feature that sends data off your '
            'device, the policy will be updated before that version is '
            'released and the "Last Updated" date will change. If the '
            'change matters, the app will ask you to accept the new version '
            'before you continue.',
      ],
    ),

    LegalSection(
      number: '11',
      title: 'Contact Information',
      lines: [
        'If you have questions about this Privacy Policy, please contact '
            'the developer at:',

        '• **Publisher:** Neoh Kai Zhi (individual developer)',

        '• **Developer Email:** $kSupportEmail',

        'Please do not email scanned documents or other personal '
            'information.',
      ],
    ),
  ],
);

const LegalDocument kTermsOfService = LegalDocument(
  title: 'Terms of Service for $kAppName',
  intro:
      'Welcome to $kAppName. Please read these Terms of Service '
      '("Terms") carefully before using the application. By downloading, '
      'accessing, or using $kAppName, you acknowledge that you have read and '
      'understood these Terms. If you do not agree with these Terms, please '
      'do not use the application.',
  sections: [
    LegalSection(
      number: '1',
      title: 'About the App',
      lines: [
        '$kAppName is a document scanner. It finds page edges, straightens '
            'and enhances photos, recognises text, adds signatures and '
            'exports PDFs and other files, all on your device. It has no '
            'accounts and no cloud service. It is published by Neoh Kai Zhi, '
            'an individual developer.',
      ],
    ),

    LegalSection(
      number: '2',
      title: 'Eligibility',
      lines: [
        'You must be at least 13 years old to use $kAppName. The app asks you '
            'to confirm this when you first accept these Terms. The answer is '
            'self-declared and is not verified, and the app keeps only your '
            'yes, not your age or birthdate.',
      ],
    ),

    LegalSection(
      number: '3',
      title: 'Your Content',
      lines: [
        'You own your documents. $kAppName does not upload them, the '
            'developer receives no copy, and the developer claims no rights '
            'over them. You are responsible for the content you scan, '
            'store and share.',
      ],
    ),

    LegalSection(
      number: '4',
      title: 'Acceptable Use',
      lines: [
        'You agree not to use $kAppName to:',

        '• Scan, copy or alter documents you have no right to copy, or to '
            'forge, falsify or tamper with identity documents, certificates '
            'or official records.',

        '• Infringe the copyright, privacy or other rights of others.',

        '• Break any law that applies to you.',

        'The ID card mode is meant for making copies you are entitled to '
            'make. When you share a copy of an ID, consider adding the '
            'watermark option and share it only with the party that needs '
            'it.',
      ],
    ),

    LegalSection(
      number: '5',
      title: 'Your Responsibility for Your Data',
      lines: [
        '$kAppName stores documents only on your device and excludes them '
            'from backups (see the Privacy Policy). If you lose, reset or '
            'replace your phone, or uninstall the app, your documents are '
            'gone and cannot be recovered. Export or share copies of '
            'anything important.',

        'You are also responsible for securing your device, for example '
            'with a screen lock.',
      ],
    ),

    LegalSection(
      number: '6',
      title: 'Accuracy of Scans and Text Recognition',
      lines: [
        'Edge detection, image enhancement and text recognition are '
            'automatic and can make mistakes. Check scanned pages and '
            'recognised text before relying on them for anything '
            'important, such as legal, financial or medical purposes.',

        'Whether a scan is accepted as a valid copy is decided by the '
            'organisation you give it to, not by $kAppName.',
      ],
    ),

    LegalSection(
      number: '7',
      title: 'Licence and Ownership',
      lines: [
        'You may install and use $kAppName for your own personal or '
            'business use. Do not copy, resell or redistribute the app or '
            'remove notices from it, except as applicable law allows.',

        '$kAppName includes third-party open-source components under their '
            'own licences, listed in the app under Settings, Open-source '
            'licences.',
      ],
    ),

    LegalSection(
      number: '8',
      title: 'Disclaimer of Warranties',
      lines: [
        '$kAppName is provided on an **"AS IS"** and **"AS AVAILABLE"** '
            'basis, to the maximum extent permitted by applicable law.',

        'The developer does not guarantee that:',

        '• The application will meet your specific requirements.',

        '• The application will always be available, uninterrupted, '
            'secure, or error-free.',

        '• Scans, enhancements, exports or recognised text will always be '
            'complete, accurate or suitable for a particular purpose.',
      ],
    ),

    LegalSection(
      number: '9',
      title: 'Limitation of Liability',
      lines: [
        'To the maximum extent permitted by applicable law, the developer '
            'of $kAppName will not be responsible for losses or damages '
            'arising from or related to your use of, or inability to use, '
            'the application.',

        'This includes, to the extent permitted by law, losses or '
            'consequences arising from:',

        '• Lost, deleted or unrecoverable documents, including after a '
            'device is lost, reset or replaced.',

        '• Reliance on scans or recognised text that turn out to be '
            'inaccurate or incomplete.',

        '• Sharing a document with another app or person.',

        '• Device, operating system or storage problems outside the '
            'developer\'s control.',

        'Nothing in these Terms is intended to exclude or limit any '
            'liability or legal right that cannot lawfully be excluded or '
            'limited under applicable law.',
      ],
    ),

    LegalSection(
      number: '10',
      title: 'App Modifications & Discontinuation',
      lines: [
        'The developer may modify, update, suspend, restrict, or '
            'discontinue any feature or functionality of $kAppName at any '
            'time, and is not obligated to maintain any particular feature '
            'indefinitely.',
      ],
    ),

    LegalSection(
      number: '11',
      title: 'Changes to These Terms',
      lines: [
        'We may update these Terms from time to time. When changes are '
            'made, the updated Terms will be made available within the app '
            'and the "Last Updated" date will be revised.',

        'If the Terms change in a way that matters, the app will ask you '
            'to accept the new version before you continue, and it keeps a '
            'record of the version you accepted.',

        'If you continue to use $kAppName after updated Terms have been '
            'made available, your use of the application will be subject '
            'to the updated Terms, to the extent permitted by applicable '
            'law.',
      ],
    ),

    LegalSection(
      number: '12',
      title: 'Governing Law',
      lines: [
        'These Terms shall be governed by and construed in accordance with '
            'the laws of **Malaysia**, without regard to its conflict of law '
            'principles.',

        'Any rights or obligations that cannot legally be excluded or '
            'limited under Malaysian law will remain unaffected by these '
            'Terms.',
      ],
    ),

    LegalSection(
      number: '13',
      title: 'Contact Information',
      lines: [
        'If you have questions, concerns, or feedback regarding these '
            'Terms of Service or the operation of $kAppName, please '
            'contact the developer at:',

        '• **Publisher:** Neoh Kai Zhi (individual developer)',

        '• **Developer Email:** $kSupportEmail',
      ],
    ),
  ],
);

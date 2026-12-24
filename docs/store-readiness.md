# Snappaper: store readiness

Not legal advice. Have the Terms and Privacy Policy reviewed by a lawyer before launch. Store forms change; confirm each answer against the current Play Console and App Store Connect screens when you fill them in.

Publisher: Neoh Kai Zhi (individual developer). Support and privacy contact: `kSupportEmail` in `lib/core/config/app_constants.dart`.

## 1. Public privacy policy URL (both stores require one)

The hosted copies are generated from the same source as the in-app text (`lib/features/legal/legal_content.dart`).

1. Regenerate whenever the text changes: `python3 tool/generate_legal_docs.py` (check only: add `--check`).
2. Publish the `docs/` folder. Simplest free route is GitHub Pages: push the repo, then Settings, Pages, deploy from the `main` branch `/docs` folder.
3. The pages will be at `https://neohzhi.github.io/snappaper/legal/privacy-policy.html` and `.../legal/terms-of-service.html`.
4. Paste the privacy URL into Play Console (App content, Privacy policy) and App Store Connect (App Information, Privacy Policy URL). Use the same address, or a page that links to it, as the support URL.
5. When the text changes materially: raise `kLegalVersion`, update `kLegalLastUpdated`, regenerate, republish, then ship the app update. Installed copies show the short re-consent screen.

## 2. What the app does with data (basis for the forms)

| Fact | Evidence |
|---|---|
| No account, ads, analytics, crash reporting, payments or cloud sync | `pubspec.yaml` dependencies; no such code in `lib/` |
| Scans, OCR text, signatures and the library index stay in the app's private storage | `storage_service.dart`, `signature_store.dart` |
| Android release builds have no `INTERNET` permission | `android/app/src/release/AndroidManifest.xml` (verify on the built APK) |
| App data is excluded from backups on both platforms | `allowBackup="false"` and `data_extraction_rules.xml`; `AppDelegate.swift` (`isExcludedFromBackup`) |
| Camera is used without audio | `enableAudio: false` |
| Google ML Kit may send diagnostics (device info, app info, performance metrics, per-installation identifiers) when the network is reachable. Never document content | Google's ML Kit data disclosure; on iOS this cannot be switched off, on Android it is blocked by the missing `INTERNET` permission |
| The widgets show document titles on the home screen | `widget_bridge.dart` |
| Sharing and the email button hand off to other apps only on a tap | `share_plus`, `url_launcher` |

## 3. Google Play Data safety

- **Does the app collect or share data?** With no `INTERNET` permission in the release build, the app and its SDKs cannot transmit data. Answer "no data collected or shared" only after you confirm the merged release manifest (below).
- **Deletion:** the app has no account. Data on the device is removed with Settings, "Delete all my data" (documents, signatures and settings, including the consent record), by deleting documents one by one, clearing storage, or uninstalling.
- **Target audience:** choose an age band that excludes under-13s (for example 13+) so the Families policy does not apply. The Terms state a 13+ rule; the consent screen asks for a self-declared "I am 13 or older" tick and stores only that yes, never an age or birthdate. It is not verified.

Confirm the manifest: `apkanalyzer manifest print app-release.apk | grep -i internet` should print nothing, then run scan and OCR in airplane mode.

## 4. Apple App Privacy

- Google ML Kit on iOS may send diagnostics. Use Google's iOS data disclosure and Xcode's privacy report (Product, Archive, then Generate Privacy Report) to see what the embedded SDKs declare. A cautious answer is: Diagnostics and Identifiers, not linked to the user, not used for tracking.
- Used for tracking: No (`NSPrivacyTracking` is false in `ios/Runner/PrivacyInfo.xcprivacy`).
- The app's own privacy manifest declares the UserDefaults and file-timestamp API reasons and no collected data types; make sure that matches your App Privacy answers.
- Account deletion rules apply to apps with accounts; this app has none.
- Age rating questionnaire: no user-generated content shared with others, no ads, no purchases, no health content. Answer honestly.

## 5. Permissions and manifests

- Android: camera, and storage write only up to Android 9 for "save to gallery". The release manifest removes `INTERNET`. A `mailto:` query is declared for the email button.
- iOS: camera and photo library usage descriptions, plus `mailto` in `LSApplicationQueriesSchemes`.

## 6. Before you ship

- Run `flutter pub get && flutter analyze && flutter test`.
- Open the Xcode project and confirm `PrivacyInfo.xcprivacy` is in the Runner target.
- First launch shows the consent screen (Terms and Privacy Policy tick plus the 13+ tick), then the three-slide intro, once; check that a widget tap on a fresh install still reaches the right screen after you accept and finish or skip the intro.
- After "Delete all my data" the app returns to the consent screen. Try it with a document, a signature and the Recent scans widget on a home screen, and confirm the widget empties.
- Settings, About, "Replay intro" must not change or re-ask consent.

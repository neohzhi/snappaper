<div align="center">
  <img src="assets/icons/sp_rounded_256.png" width="96" height="96" alt="Snappaper app icon" />
  <h1>Snappaper</h1>
  <p>An offline-first Flutter document scanner featuring on-device page detection, perspective auto-crop, image filters, OCR, signatures, ID card mode, home-screen widgets, Office/PDF conversion, and PDF export.</p>
  <p>
    <a href="https://github.com/neohzhi/snappaper/actions/workflows/test.yml"><img src="https://github.com/neohzhi/snappaper/actions/workflows/test.yml/badge.svg" alt="Tests" /></a>
    <a href="https://github.com/neohzhi/snappaper/actions/workflows/codeql.yml"><img src="https://github.com/neohzhi/snappaper/actions/workflows/codeql.yml/badge.svg" alt="CodeQL" /></a>
  </p>
</div>

| Field | Value |
| --- | --- |
| **Package / Application ID** | `snappaper` / `com.snappaper.app` |
| **Version** | `1.0.0+1` |
| **Platforms** | Android, iOS `15.0+` (including `SnappaperWidgets` WidgetKit extension) |
| **SDK** | Flutter `>=3.50.0` · Dart `>=3.14.0 <4.0.0` |
| **Languages** | English, Bahasa Melayu, தமிழ் (Tamil), 简体中文, 繁體中文 |

---

## Features

- **Smart Camera & Auto-Capture:** Live camera viewfinder with real-time quad tracking, corner refinement, and an on-device TensorFlow Lite page detector (`assets/models/page.tflite`).
- **Perspective Crop & Image Enhancement:** Perspective warping, color/contrast filters, and brightness/contrast adjustments.
- **Handwriting & Blemish Eraser:** Touch-based eraser tools for cleaning up scanned pages.
- **On-Device OCR & Search:** Extract text offline using Google ML Kit (`google_mlkit_text_recognition`) and search across your Drift/SQLite-backed document library.
- **ID Card Mode:** Dedicated workflow for scanning and formatting front/back ID cards.
- **Digital Signatures:** Draw and place signatures directly onto scanned pages.
- **Home-Screen Widgets & Quick Actions:** Quick Scan, Recent Scans, and Library widgets on Android and iOS via `home_widget` (see [`ios/SnappaperWidgets/README.md`](ios/SnappaperWidgets/README.md) for App Group signing setup).
- **Document Library & Export:** Organize multi-page documents with favorites and sorting, preview PDFs, save to gallery, or export and share via the system share sheet.
- **Quick Tools & More Tools:** Customizable **Quick tools** row on the Documents screen (Import file, Import images, ID card, More tools by default; up to 7 tools plus More tools in two rows). More tools groups every action by purpose (Scan, Import, Convert, Edit, Utilities). Focusing the search bar scrolls it to the top.
- **Office to PDF (offline):** Word, PowerPoint, Excel, CSV, and text files are typeset into PDF on the device (text, bullet levels, and tables; original layout, pictures, and charts are not reproduced). Password-protected and legacy `.doc/.ppt/.xls` files display a clear message.
- **PDF to Word / Excel / Text / Images:** Digital PDFs are converted directly from their embedded text (no OCR needed); scanned PDFs fall back to on-device OCR.
- **Open with / Share to (Android):** Appears in "Open with" for PDF, Word, PowerPoint, Excel, CSV, text, and JPEG/PNG files, and in the system Share sheet. Files are copied into the app's private cache and imported locally; multiple shared images become one document. Legacy `.doc/.ppt/.xls` files are not listed.
- **Multilingual Support:** Built-in localization for **English**, **Bahasa Melayu**, **Tamil (தமிழ்)**, **Simplified Chinese (简体中文)**, and **Traditional Chinese (繁體中文)**.
- **Detector Benchmarking:** Built-in benchmark suite and developer settings for evaluating page-detection models and pipeline performance.

---

## Project Structure

```text
lib/
├── app/                   # App shell, Material theme, and root configuration
├── core/
│   ├── config/            # App-wide constants (app name, support email)
│   ├── geometry/          # Quad math, corner refinement, and perspective helpers
│   ├── imaging/           # Scan pipeline, filters, TFLite page model, worker pool
│   ├── perf/              # Performance timing utilities
│   ├── platform/          # Platform launch actions
│   ├── providers/         # Core Riverpod service providers
│   ├── utils/             # Formatting, file sharing, search, and error helpers
│   └── widgets/           # Shared UI components (menus, dialogs, thumbnails)
├── features/
│   ├── adjust/            # Image adjustments and filter controls
│   ├── benchmark/         # Detector comparison and benchmark runner
│   ├── consent/           # First-launch legal consent gate and state
│   ├── crop/              # Manual and automatic quad cropping
│   ├── documents/         # Drift SQLite library DB, import queue, and detail views
│   ├── eraser/            # Finger/handwriting eraser editor
│   ├── home/              # Documents screen (library), search, and sorting
│   ├── id_card/           # Dedicated ID card scanning flow
│   ├── legal/             # Privacy Policy, Terms of Service, and licenses
│   ├── ocr/               # On-device text recognition
│   ├── onboarding/        # First-run intro slides and sample previews
│   ├── scan/              # Camera capture and live auto-capture logic
│   ├── settings/          # App preferences and developer options
│   ├── signature/         # Signature capture and placement
│   ├── tools/             # Tool registry, Quick tools row, and More tools screen
│   └── widgets/           # Home-screen widget state, snapshot, and bridge providers
└── l10n/                  # ARB files (en, ms, ta, zh, zh_Hant) and generated AppLocalizations
ios/
├── SnappaperWidgets/      # Native iOS WidgetKit extension (QuickScan, RecentScans, Library)
└── RunnerTests/           # Native iOS unit tests (1 file)
android/app/src/test/      # Native Android JVM unit tests (2 files)
test/                      # Dart unit & widget tests (77 files)
assets/
├── fonts/                 # NotoSans & NotoSansSC-Regular-Subset fonts (with OFL.txt)
├── icons/                 # App icon assets
├── models/                # On-device TFLite page detection model (page.tflite)
└── store/                 # App Store & Play Store icon assets
docs/
├── legal/                 # Hosted HTML/Markdown Privacy Policy & Terms of Service
└── store-readiness.md     # App Store & Play Store submission checklist
tool/
└── generate_legal_docs.py # Generates docs/legal/ from lib/features/legal/legal_content.dart
```

---

## Tech Stack

- **Framework:** Flutter `>=3.50.0` (Dart SDK `>=3.14.0 <4.0.0`)
- **State Management:** `flutter_riverpod`
- **Persistence:** `drift` (SQLite library database), `shared_preferences`, `path_provider`
- **On-Device ML & Vision:** `flutter_litert`, `google_mlkit_text_recognition`, `camera`, `image`, `image_picker`
- **PDF, Office & File Handling:** `pdf`, `pdfrx`, `archive`, `xml`, `file_picker`, `gal`, `share_plus`, `open_filex`, `url_launcher`
- **Widgets, UI & Localization:** `home_widget`, `material_ui`, `flutter_localizations`, `intl`, `package_info_plus`, native Swift `WidgetKit` (`SnappaperWidgets`)
- **Codegen & Testing:** `build_runner`, `drift_dev`, `flutter_test`, `flutter_lints`

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) `>=3.50.0` (Dart `>=3.14.0 <4.0.0`)
- Xcode (for iOS `15.0+` builds) and/or Android Studio / Android SDK (for Android builds)

### Setup & Run

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate Drift database code (if schema/tables changed)
dart run build_runner build --delete-conflicting-outputs

# 3. Run static analysis and tests
flutter analyze
flutter test

# 4. Run the app on a connected device or emulator
flutter run
```

---

## Privacy

Snappaper is designed to work **offline**: document storage, page detection, image processing, and OCR run locally on your device. There are no accounts, ads, analytics, or tracking.

- Android release builds strip the `INTERNET` permission (`android/app/src/release/AndroidManifest.xml`).
- iOS cannot disable networking per app; Google ML Kit may send its own diagnostics there (see the Privacy Policy for details).
- App data is excluded from cloud backups on both platforms (`android:allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`, and `AppDelegate.swift`).

Legal texts (also shown in-app under Settings): [Privacy Policy](docs/legal/privacy-policy.md) · [Terms of Service](docs/legal/terms-of-service.md) · [Store Readiness](docs/store-readiness.md). Regenerate `docs/legal/` from `lib/features/legal/legal_content.dart` with:

```bash
python3 tool/generate_legal_docs.py
```

---

## Contributing & Security

See [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md), and [SECURITY.md](SECURITY.md).

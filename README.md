<div align="center">
  <img src="assets/icons/sp_rounded_256.png" width="96" height="96" alt="Snappaper app icon" />
  <h1>Snappaper</h1>
  <p>An offline-first Flutter document scanner featuring on-device page detection, perspective auto-crop, image filters, OCR, signatures, ID card mode, home-screen widgets, and PDF export.</p>
</div>

- **Package Name:** `snappaper`
- **Application ID:** `com.snappaper.app`
- **Platforms:** Android, iOS, Web (iOS widgets: source only, see below)
- **Dart SDK:** `>=3.14.0 <4.0.0`

---

## Features

- **Smart Camera & Auto-Capture:** Live camera viewfinder with real-time quad tracking, corner refinement, and an on-device TensorFlow Lite page detector (`assets/models/page.tflite`).
- **Perspective Crop & Image Enhancement:** Perspective warping, color/contrast filters, and brightness/contrast adjustments.
- **Handwriting & Blemish Eraser:** Touch-based eraser tools for cleaning up scanned pages.
- **On-Device OCR & Search:** Extract text offline using Google ML Kit (`google_mlkit_text_recognition`) and search across your document library.
- **ID Card Mode:** Dedicated workflow for scanning and formatting front/back ID cards.
- **Digital Signatures:** Draw and place signatures directly onto scanned pages.
- **Home-Screen Widgets & Quick Actions:** Quick Scan, Recent Scans, and Library widgets on Android and iOS via `home_widget` (the iOS WidgetKit extension is in `ios/SnappaperWidgets/`; see its README for signing).
- **Document Library & Export:** Organize multi-page documents with favorites and sorting, preview PDFs, save to gallery, or export and share via the system share sheet.
- **Tools Grid & More Tools:** **Quick tools** on the Documents screen: round icons, one row by default (Import file, Import images, ID card, More tools), up to 8 in two rows (7 tools plus More tools) when you add more with a More tools screen that groups every tool by purpose (Scan, Import, Convert, Edit, Utilities) as rows of round icons; Edit tools open a page that lists your documents (with search) and a button to pick a file from the device, then open the document on its first page with the tool started. Quick tools can be customised from More tools (Edit Quick tools). Focusing the search bar scrolls it to the top.
- **Office to PDF (offline):** Word, PowerPoint, Excel, CSV and text files are typeset into PDF on the device (text, bullet levels and tables; the original layout, pictures and charts are not reproduced). Password-protected and old `.doc/.ppt/.xls` files get a clear message.
- **PDF to Word / Excel / text / images:** Pick a PDF on the home grid or in More tools; it opens with the export started. Digital PDFs are converted from their own text (exact, no OCR); scanned PDFs fall back to on-device OCR.
- **Open with / Share to (Android):** Snappaper appears in the "Open with" list for PDF, Word, PowerPoint, Excel, CSV, text and JPEG/PNG files (choose *Just once* or *Always* in Android's own dialog), and in the Share sheet. The file is copied into the app's private cache and imported on the device; pictures shared together become one document. Old `.doc/.ppt/.xls` files are not listed.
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
└── features/
    ├── adjust/            # Image adjustments and filter controls
    ├── benchmark/         # Detector comparison and benchmark runner
    ├── consent/           # First-launch legal consent gate and state
    ├── crop/              # Manual and automatic quad cropping
    ├── documents/         # Document storage, import queue, and detail views
    ├── eraser/            # Finger/handwriting eraser editor
    ├── home/              # Documents screen (the library), search, and sorting
    ├── id_card/           # Dedicated ID card scanning flow
    ├── legal/             # Privacy policy, terms of service, and licenses
    ├── onboarding/        # First-run intro slides and the static sample previews
    ├── ocr/               # On-device text recognition
    ├── scan/              # Camera capture and live auto-capture logic
    ├── tools/             # Tool registry, Quick tools row and the More tools screen
    ├── settings/          # App preferences and developer options
    ├── signature/         # Signature capture and placement
    └── widgets/           # Home-screen widget state, snapshot, and bridge providers
ios/
└── SnappaperWidgets/      # Native iOS WidgetKit extension (QuickScan, RecentScans, Library)
assets/
├── fonts/                 # Bundled Noto Sans & Noto Sans SC subset fonts (with OFL.txt)
├── icons/                 # App icon assets
└── models/                # On-device TFLite page detection model (page.tflite)
```

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `>=3.14.0 <4.0.0`)
- **State Management:** `flutter_riverpod`
- **On-Device ML & Vision:** `flutter_litert`, `google_mlkit_text_recognition`, `camera`, `image`, `image_picker`
- **PDF & File Handling:** `pdf`, `pdfrx`, `file_picker`, `path_provider`, `archive`, `gal`, `share_plus`, `open_filex`
- **Widgets & UI:** `home_widget`, `material_ui`, native Swift `WidgetKit` (`SnappaperWidgets`)
- **Storage:** `shared_preferences` and local app document storage

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (compatible with Dart `>=3.14.0 <4.0.0`)
- Xcode (for iOS builds) and/or Android Studio / Android SDK (for Android builds)

### Setup & Run

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis
flutter analyze

# 3. Run unit and widget tests
flutter test

# 4. Run the app on a connected device or emulator
flutter run
```

---

## Privacy

Snappaper is designed to work **offline**: document storage, page detection, image processing, and OCR run locally on your device. There are no accounts, ads, analytics or tracking.

- Android release builds do not request the `INTERNET` permission (`android/app/src/release/AndroidManifest.xml`).
- iOS cannot switch the network off per app: Google ML Kit may send its own diagnostics there (see the policy).
- App data is excluded from backups on both platforms (`data_extraction_rules.xml`, `AppDelegate.swift`).

Legal texts (also shown in-app under Settings): [Privacy Policy](docs/legal/privacy-policy.md) and [Terms of Service](docs/legal/terms-of-service.md). They are generated from `lib/features/legal/legal_content.dart` with `python3 tool/generate_legal_docs.py`; see [store readiness](docs/store-readiness.md).

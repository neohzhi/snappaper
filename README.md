# Snappaper

An offline-first Flutter document scanner featuring on-device page detection, perspective auto-crop, image filters, OCR, signatures, ID card mode, and PDF export.

- **Package Name:** `snappaper`
- **Application ID:** `com.snappaper.app`
- **Platforms:** Android, iOS, Web

---

## Features

- **Smart Camera & Auto-Capture:** Live camera viewfinder with real-time quad tracking, corner refinement, and an on-device TensorFlow Lite page detector (`assets/models/page.tflite`).
- **Perspective Crop & Image Enhancement:** Perspective warping, color/contrast filters, and brightness/contrast adjustments.
- **Handwriting & Blemish Eraser:** Touch-based eraser tools for cleaning up scanned pages.
- **On-Device OCR & Search:** Extract text offline using Google ML Kit (`google_mlkit_text_recognition`) and search across your document library.
- **ID Card Mode:** Dedicated workflow for scanning and formatting front/back ID cards.
- **Digital Signatures:** Draw and place signatures directly onto scanned pages.
- **Document Library & Export:** Organize multi-page documents with favorites and sorting, preview PDFs, save to gallery, or export and share via the system share sheet.
- **Detector Benchmarking:** Built-in benchmark suite and developer settings for evaluating page-detection models and pipeline performance.

---

## Project Structure

```text
lib/
├── app/                   # App shell, Material theme, and root configuration
├── core/
│   ├── geometry/          # Quad math, corner refinement, and perspective helpers
│   ├── imaging/           # Scan pipeline, filters, TFLite page model, worker pool
│   ├── perf/              # Performance timing utilities
│   ├── providers/         # Core Riverpod service providers
│   ├── utils/             # Formatting, file sharing, search, and error helpers
│   └── widgets/           # Shared UI components (menus, dialogs, thumbnails)
└── features/
    ├── adjust/            # Image adjustments and filter controls
    ├── benchmark/         # Detector comparison and benchmark runner
    ├── crop/              # Manual and automatic quad cropping
    ├── documents/         # Document storage, import queue, and detail views
    ├── eraser/            # Finger/handwriting eraser editor
    ├── home/              # Document library home screen, search, and sorting
    ├── id_card/           # Dedicated ID card scanning flow
    ├── ocr/               # On-device text recognition
    ├── scan/              # Camera capture and live auto-capture logic
    ├── settings/          # App preferences and developer options
    └── signature/         # Signature capture and placement
```

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `>=3.14.0 <4.0.0`)
- **State Management:** `flutter_riverpod`
- **On-Device ML & Vision:** `flutter_litert`, `google_mlkit_text_recognition`, `camera`, `image`
- **PDF & File Handling:** `pdf`, `pdfrx`, `file_picker`, `path_provider`, `archive`, `gal`, `share_plus`, `open_filex`
- **Storage:** `shared_preferences` and local app document storage

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (compatible with Dart `>=3.14.0`)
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

Snappaper is designed to work **offline**: document storage, page detection, image processing, and OCR run locally on your device.

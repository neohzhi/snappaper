import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';

/// Capture path that does NOT depend on Google Play services: the photo gallery.
class CaptureService {
  final ImagePicker _picker = ImagePicker();

  /// Lets the user pick one or more photos from the gallery.
  ///
  /// No `imageQuality`: giving one makes the picker decode and re-compress every
  /// chosen photo (about a second each for a 12 MP photo, one after the other,
  /// before anything else can start), and the scan pipeline decodes the file
  /// again right after. Without it the picker only copies the file. The worker
  /// isolates are started while the picker is open, so they are ready when it
  /// returns.
  Future<List<String>> pickFromGallery() async {
    unawaited(ScanPipeline.prewarm());
    final files = await _picker.pickMultiImage();
    return files.map((f) => f.path).toList();
  }
}

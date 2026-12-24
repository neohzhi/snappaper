import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Removes leftovers from conversions, imports and ID-card captures
/// (exports are shared once and then no longer needed).
class TempCleaner {
  static const _prefixes = [
    'exports',
    'import_',
    'idcard_',
    'idside_',
    'id_side_',
    'convert_',
    'scan_',
    'imp_',
    'undo_',
    'finger_clean_',
    'pen_clean_',
    'handwriting_clean_',
    'erased_',
    'save_',
    'share_',
    'gallery_',
    'incoming_',
    'idraw_',
    'detector_benchmark',
  ];

  static Future<void> run({
    Duration olderThan = const Duration(hours: 6),
  }) async {
    try {
      final tmp = await getTemporaryDirectory();
      final deleteAll = olderThan <= Duration.zero;
      final cutoff = DateTime.now().subtract(olderThan);
      await for (final entity in tmp.list()) {
        final name = entity.path.split(Platform.pathSeparator).last;
        if (!_prefixes.any(name.startsWith)) continue;
        try {
          if (deleteAll || (await entity.stat()).modified.isBefore(cutoff)) {
            await entity.delete(recursive: true);
          }
        } catch (_) {}
      }
    } catch (_) {}
  }
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Home-screen widgets stop at about 4 x 2 on both platforms. iOS only offers
/// small (2 x 2) and medium (4 x 2) here. Android providers cap the height with
/// maxResizeHeight (honoured on Android 12+, older launchers ignore it, so the
/// layouts must still cope with a bigger canvas). There is no width cap: launcher
/// cell sizes differ (Pixel measures them differently from the AOSP formula),
/// and a dp width cap locked the widget at 2 x 2 on a Pixel.
void main() {
  final androidInfos = Directory('android/app/src/main/res/xml')
      .listSync()
      .whereType<File>()
      .where(
        (f) => f.path.contains('_widget_info') && f.path.endsWith('_info.xml'),
      )
      .toList();

  final swiftFiles = Directory('ios/SnappaperWidgets')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.swift'))
      .toList();

  test('every Android widget has a height cap', () {
    expect(androidInfos, isNotEmpty, reason: 'no widget info files found');
    for (final f in androidInfos) {
      final xml = f.readAsStringSync();
      final h = RegExp(r'maxResizeHeight="(\d+)dp"').firstMatch(xml);
      expect(h, isNotNull, reason: '${f.path}: maxResizeHeight missing');
      expect(int.parse(h!.group(1)!), lessThanOrEqualTo(220), reason: f.path);
    }
  });

  test('no iOS widget offers a family bigger than medium', () {
    for (final f in swiftFiles) {
      final src = f.readAsStringSync();
      expect(src, isNot(contains('.systemLarge')), reason: f.path);
      expect(src, isNot(contains('.systemExtraLarge')), reason: f.path);
    }
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Home-screen widgets stop at 4 x 2 on both platforms. iOS only offers small
/// (2 x 2) and medium (4 x 2) here, and Android providers are capped with
/// maxResizeWidth/Height (honoured on Android 12+; older launchers ignore
/// them, so the layouts must still cope with a bigger canvas). A bigger widget
/// only adds blank space, so a new widget has to opt in to this policy.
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

  test('every Android widget is capped at 4 x 2', () {
    expect(androidInfos, isNotEmpty, reason: 'no widget info files found');
    for (final f in androidInfos) {
      final xml = f.readAsStringSync();
      final w = RegExp(r'maxResizeWidth="(\d+)dp"').firstMatch(xml);
      final h = RegExp(r'maxResizeHeight="(\d+)dp"').firstMatch(xml);
      expect(w, isNotNull, reason: '${f.path}: maxResizeWidth missing');
      expect(h, isNotNull, reason: '${f.path}: maxResizeHeight missing');
      expect(int.parse(w!.group(1)!), lessThanOrEqualTo(360), reason: f.path);
      expect(int.parse(h!.group(1)!), lessThanOrEqualTo(160), reason: f.path);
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

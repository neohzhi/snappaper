import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks;
import 'package:flutter_test/flutter_test.dart';

import 'package:snappaper/features/legal/licenses_screen.dart';

void main() {
  test('license header lines are not treated as package names', () {
    for (final junk in [
      '',
      'Apache License',
      'Version 2.0, January 2004',
      'http://www.apache.org/licenses/',
      '## License',
      'MIT License',
    ]) {
      expect(isPlausiblePackageName(junk), isFalse, reason: '"$junk"');
    }
    for (final real in [
      'abseil-cpp',
      '_fe_analyzer_shared',
      'flutter',
      'angle',
    ]) {
      expect(isPlausiblePackageName(real), isTrue, reason: real);
    }
  });

  test('junk-only entries go to "other"; no license text is dropped', () {
    final grouped = groupLicenses([
      const LicenseEntryWithLineBreaks([
        '',
        'Apache License',
      ], 'junk-only text'),
      const LicenseEntryWithLineBreaks([
        '  zeta ',
        'Apache License',
      ], 'zeta text'),
      const LicenseEntryWithLineBreaks(['alpha', 'zeta'], 'shared text'),
    ]);

    expect(grouped.byPackage.keys.toList(), ['alpha', 'zeta']);
    expect(grouped.byPackage['zeta']!.length, 2);
    expect(grouped.other.length, 1);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:xml/xml.dart';

final _androidFormatSpec = RegExp(r'%(?:\d+\$)?[sd]');
final _unescapedApostrophe = RegExp(r"(?<!\\)'");

Set<String> _extractFormatSpecs(String value) =>
    _androidFormatSpec.allMatches(value).map((m) => m.group(0)!).toSet();

void main() {
  final expectedLocales = kSupportedLocales
      .map((l) => l.toLanguageTag())
      .toSet();

  group('Android widget_strings.xml parity', () {
    const resourceDirs = <String>[
      'values-ms',
      'values-ta',
      'values-b+zh+Hans',
      'values-b+zh+Hant',
    ];

    final baseDoc = XmlDocument.parse(
      File('android/app/src/main/res/values/widget_strings.xml')
          .readAsStringSync(),
    );
    final baseStrings = <String, String>{
      for (final e in baseDoc.rootElement.findElements('string'))
        e.getAttribute('name')!: e.innerText,
    };
    final basePlurals = <String, Map<String, String>>{
      for (final e in baseDoc.rootElement.findElements('plurals'))
        e.getAttribute('name')!: {
          for (final item in e.findElements('item'))
            item.getAttribute('quantity')!: item.innerText,
        },
    };

    for (final dir in resourceDirs) {
      test('$dir covers all strings and plurals with valid placeholders', () {
        final file = File('android/app/src/main/res/$dir/widget_strings.xml');
        expect(file.existsSync(), isTrue, reason: file.path);

        final doc = XmlDocument.parse(file.readAsStringSync());
        final strings = <String, String>{
          for (final e in doc.rootElement.findElements('string'))
            e.getAttribute('name')!: e.innerText,
        };
        final plurals = <String, Map<String, String>>{
          for (final e in doc.rootElement.findElements('plurals'))
            e.getAttribute('name')!: {
              for (final item in e.findElements('item'))
                item.getAttribute('quantity')!: item.innerText,
            },
        };

        expect(strings.keys.toSet(), baseStrings.keys.toSet());
        for (final entry in baseStrings.entries) {
          final translated = strings[entry.key]!;
          expect(translated.trim(), isNotEmpty, reason: '$dir:${entry.key}');
          expect(
            _unescapedApostrophe.hasMatch(translated),
            isFalse,
            reason: 'Unescaped apostrophe in $dir:${entry.key}: $translated',
          );
          expect(
            _extractFormatSpecs(translated),
            _extractFormatSpecs(entry.value),
            reason: 'Format specifier mismatch in $dir:${entry.key}',
          );
        }

        expect(plurals.keys.toSet(), basePlurals.keys.toSet());
        for (final entry in basePlurals.entries) {
          final items = plurals[entry.key]!;
          expect(items, isNotEmpty, reason: '$dir:${entry.key}');
          expect(
            items.containsKey('other'),
            isTrue,
            reason: '$dir:${entry.key}',
          );
          final expectedSpecs = _extractFormatSpecs(entry.value['other'] ?? '');
          for (final item in items.entries) {
            expect(item.value.trim(), isNotEmpty);
            expect(
              _unescapedApostrophe.hasMatch(item.value),
              isFalse,
              reason: 'Unescaped apostrophe in $dir:${entry.key}[${item.key}]',
            );
            expect(
              _extractFormatSpecs(item.value),
              expectedSpecs,
              reason:
                  'Format specifier mismatch in $dir:${entry.key}[${item.key}]',
            );
          }
        }
      });
    }
  });

  group('iOS String Catalogs & Xcode project parity', () {
    final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();

    test('knownRegions includes all supported locales', () {
      final match = RegExp(r'knownRegions = \(([^)]*)\);').firstMatch(pbxproj);
      expect(match, isNotNull);
      final regions = RegExp(r'"?([A-Za-z0-9-]+)"?')
          .allMatches(match!.group(1)!)
          .map((m) => m.group(1)!)
          .toSet();
      expect(regions, containsAll(expectedLocales));
    });

    test('Runner InfoPlist.xcstrings translates all usage descriptions', () {
      final file = File('ios/Runner/InfoPlist.xcstrings');
      expect(file.existsSync(), isTrue);
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final strings = json['strings'] as Map<String, dynamic>;

      const requiredKeys = <String>[
        'NSCameraUsageDescription',
        'NSPhotoLibraryUsageDescription',
        'NSPhotoLibraryAddUsageDescription',
      ];
      for (final key in requiredKeys) {
        final entry = strings[key] as Map<String, dynamic>?;
        expect(entry, isNotNull, reason: 'Missing $key');
        final locs = entry!['localizations'] as Map<String, dynamic>;
        expect(locs.keys.toSet(), containsAll(expectedLocales), reason: key);
        for (final locale in expectedLocales) {
          final unit =
              (locs[locale] as Map<String, dynamic>)['stringUnit']
                  as Map<String, dynamic>;
          expect(
            (unit['value'] as String).trim(),
            isNotEmpty,
            reason: '$key [$locale]',
          );
        }
      }

      expect(pbxproj, contains('InfoPlist.xcstrings in Resources'));
    });

    test('SnappaperWidgets Localizable.xcstrings matches Swift keys and Info.plist', () {
      final catalogFile = File('ios/SnappaperWidgets/Localizable.xcstrings');
      expect(catalogFile.existsSync(), isTrue);
      final json =
          jsonDecode(catalogFile.readAsStringSync()) as Map<String, dynamic>;
      final strings = json['strings'] as Map<String, dynamic>;

      for (final entry in strings.entries) {
        final locs =
            (entry.value as Map<String, dynamic>)['localizations']
                as Map<String, dynamic>;
        expect(
          locs.keys.toSet(),
          containsAll(expectedLocales),
          reason: entry.key,
        );
        for (final locale in expectedLocales) {
          final unit =
              (locs[locale] as Map<String, dynamic>)['stringUnit']
                  as Map<String, dynamic>;
          expect(
            (unit['value'] as String).trim(),
            isNotEmpty,
            reason: '${entry.key} [$locale]',
          );
        }
      }

      final swiftRefs = <String>{};
      final refPatterns = <RegExp>[
        RegExp(r'\.string\("([^"]+)"\)'),
        RegExp(r'\.format\("([^"]+)"'),
        RegExp(r'\bstring\("([^"]+)"\)'),
        RegExp(r'\bformat\("([^"]+)"'),
        RegExp(r'LocalizedStringKey\("([^"]+)"\)'),
      ];
      for (final entity in Directory('ios/SnappaperWidgets').listSync()) {
        if (entity is File && entity.path.endsWith('.swift')) {
          final src = entity.readAsStringSync();
          for (final pattern in refPatterns) {
            for (final match in pattern.allMatches(src)) {
              swiftRefs.add(match.group(1)!);
            }
          }
        }
      }
      expect(swiftRefs, isNotEmpty);
      expect(strings.keys.toSet(), containsAll(swiftRefs));

      expect(pbxproj, contains('Localizable.xcstrings in Resources'));

      final plistDoc = XmlDocument.parse(
        File('ios/SnappaperWidgets/Info.plist').readAsStringSync(),
      );
      final dict = plistDoc.rootElement.findElements('dict').single;
      final children = dict.childElements.toList();
      final keyIndex = children.indexWhere(
        (e) => e.name.local == 'key' && e.innerText == 'CFBundleLocalizations',
      );
      expect(keyIndex, greaterThanOrEqualTo(0));
      final widgetLocales = children[keyIndex + 1]
          .findElements('string')
          .map((e) => e.innerText.trim())
          .toSet();
      expect(widgetLocales, expectedLocales);
    });
  });
}

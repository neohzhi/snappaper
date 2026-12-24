import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snappaper/app/theme/app_theme.dart';

double _ratio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  final themes = {'light': AppTheme.light(), 'dark': AppTheme.dark()};

  for (final entry in themes.entries) {
    final c = entry.value.colorScheme;
    group('${entry.key} theme', () {
      final text = <String, (Color, Color)>{
        'body text': (c.onSurface, c.surface),
        'secondary text': (c.onSurfaceVariant, c.surface),
        'SAMPLE tag': (c.onTertiaryContainer, c.tertiaryContainer),
        'consent line': (c.onSecondaryContainer, c.secondaryContainer),
        'button label': (c.onPrimary, c.primary),
        'preview text': (c.onSurface, c.surfaceContainerLow),
      };
      text.forEach((name, pair) {
        test('$name is at least 4.5:1', () {
          expect(_ratio(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
        });
      });

      final icons = <String, (Color, Color)>{
        'slide icon': (c.primary, c.surface),
        'preview icon': (c.primary, c.surfaceContainerLow),
      };
      icons.forEach((name, pair) {
        test('$name is at least 3:1', () {
          expect(_ratio(pair.$1, pair.$2), greaterThanOrEqualTo(3));
        });
      });
    });
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/platform/launch_action.dart';

void main() {
  LaunchAction? parse(String s) => LaunchAction.fromUri(Uri.parse(s));

  group('LaunchAction.fromUri', () {
    test('every plain action', () {
      const names = {
        'scan': LaunchActionKind.scan,
        'import_file': LaunchActionKind.importFile,
        'gallery': LaunchActionKind.gallery,
        'id_card': LaunchActionKind.idCard,
        'search': LaunchActionKind.search,
        'favorites': LaunchActionKind.favorites,
        'library': LaunchActionKind.library,
      };
      for (final e in names.entries) {
        expect(
          parse('snappaper://widget/${e.key}?homeWidget=1')?.kind,
          e.value,
        );
      }
    });

    test('works without the homeWidget marker (Android shortcuts, tests)', () {
      expect(parse('snappaper://widget/scan')?.kind, LaunchActionKind.scan);
    });

    test('open_document needs an id and keeps it exactly', () {
      expect(parse('snappaper://widget/open_document?homeWidget=1'), isNull);
      expect(parse('snappaper://widget/open_document?id='), isNull);
      final a = parse(
        'snappaper://widget/open_document?homeWidget=1&id=a%20b%2Fc',
      );
      expect(a?.kind, LaunchActionKind.openDocument);
      expect(a?.documentId, 'a b/c');
    });

    test('ignores anything that is not ours', () {
      expect(LaunchAction.fromUri(null), isNull);
      expect(parse('https://widget/scan'), isNull);
      expect(parse('snappaper://other/scan'), isNull);
      expect(parse('snappaper://widget/'), isNull);
      expect(parse('snappaper://widget/delete_everything'), isNull);
    });
  });
}

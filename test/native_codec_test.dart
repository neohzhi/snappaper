import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/native/native_codec.dart';
import 'package:snappaper/core/imaging/processing/photo_decode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('snappaper/codec');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(NativeCodec.resetForTest);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Map<String, Object?> reply({
    int w = 2,
    int h = 3,
    int scale = 1,
    Uint8List? bytes,
  }) => {
    'bytes': bytes ?? Uint8List.fromList(List.generate(w * h * 3, (i) => i)),
    'width': w,
    'height': h,
    'fullWidth': w * scale,
    'fullHeight': h * scale,
    'scale': scale,
  };

  group('decode', () {
    test(
      'gives an upright RGB image and says the orientation is applied',
      () async {
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'decode');
          final a = call.arguments as Map;
          expect(a['path'], 'photo.jpg');
          expect(a['allowScale'], isTrue);
          expect(a['halfFrom'], PhotoDecode.halfSizeFrom);
          expect(a['quarterFrom'], PhotoDecode.quarterSizeFrom);
          return reply();
        });
        final p = await NativeCodec.decode('photo.jpg', allowScale: true);
        expect(p, isNotNull);
        expect(p!.orientationApplied, isTrue);
        expect((p.image.width, p.image.height), (2, 3));
        expect(p.image.numChannels, 3);
        final px = p.image.getPixel(1, 0); // bytes 3, 4, 5
        expect((px.r, px.g, px.b), (3, 4, 5));
        final below = p.image.getPixel(0, 1); // bytes 6, 7, 8
        expect((below.r, below.g, below.b), (6, 7, 8));
      },
    );

    test('asks for the sizes of the decode policy it is given', () async {
      Map<Object?, Object?>? seen;
      messenger.setMockMethodCallHandler(channel, (call) async {
        seen = call.arguments as Map;
        return reply();
      });
      await NativeCodec.decode(
        'p.jpg',
        allowScale: true,
        policy: DecodePolicy.preview,
      );
      expect(seen!['halfFrom'], 3600);
      expect(seen!['quarterFrom'], PhotoDecode.quarterSizeFrom);
    });

    test('reports the file size and the scale it was decoded at', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => reply(scale: 2),
      );
      final p = await NativeCodec.decode('p.jpg', allowScale: true);
      expect(p!.scale, 2);
      expect((p.fullWidth, p.fullHeight), (4, 6));
    });

    test(
      'an unreadable file or a wrong answer gives null (Dart takes over)',
      () async {
        messenger.setMockMethodCallHandler(channel, (call) async => null);
        expect(await NativeCodec.decode('x', allowScale: true), isNull);

        messenger.setMockMethodCallHandler(
          channel,
          (call) async => reply(bytes: Uint8List(5)), // not 2 x 3 x 3
        );
        expect(await NativeCodec.decode('x', allowScale: true), isNull);

        messenger.setMockMethodCallHandler(
          channel,
          (call) async => reply(scale: 3), // not a scale the pipeline knows
        );
        expect(await NativeCodec.decode('x', allowScale: true), isNull);
      },
    );

    test(
      'a native error gives null and the next photo may still use it',
      () async {
        messenger.setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(
            code: 'codec_failed',
            message: 'out of memory',
          );
        });
        expect(await NativeCodec.decode('x', allowScale: true), isNull);

        messenger.setMockMethodCallHandler(channel, (call) async => reply());
        expect(await NativeCodec.decode('x', allowScale: true), isNotNull);
      },
    );

    test(
      'a platform without the codec is asked once, then left alone',
      () async {
        // No handler at all: the channel answers MissingPluginException.
        expect(await NativeCodec.decode('x', allowScale: true), isNull);

        var asked = 0;
        messenger.setMockMethodCallHandler(channel, (call) async {
          asked++;
          return reply();
        });
        expect(await NativeCodec.decode('x', allowScale: true), isNull);
        expect(asked, 0);
      },
    );
  });

  group('encodeJpeg', () {
    test('hands the pixels over as packed RGB', () async {
      Map<Object?, Object?>? seen;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'encodeJpeg');
        seen = call.arguments as Map;
        return true;
      });
      final image = img.Image(width: 4, height: 2)
        ..setPixelRgb(0, 0, 10, 20, 30);
      final ok = await NativeCodec.encodeJpeg(image, 'out.jpg', quality: 92);
      expect(ok, isTrue);
      expect(seen!['path'], 'out.jpg');
      expect((seen!['width'], seen!['height']), (4, 2));
      expect(seen!['quality'], 92);
      final bytes = seen!['bytes'] as Uint8List;
      expect(bytes.length, 4 * 2 * 3);
      expect(bytes.sublist(0, 3), [10, 20, 30]);
    });

    test('an image with an alpha channel is sent without it', () async {
      Uint8List? bytes;
      messenger.setMockMethodCallHandler(channel, (call) async {
        bytes = (call.arguments as Map)['bytes'] as Uint8List;
        return true;
      });
      final image = img.Image(width: 3, height: 2, numChannels: 4);
      expect(await NativeCodec.encodeJpeg(image, 'o.jpg', quality: 90), isTrue);
      expect(bytes!.length, 3 * 2 * 3);
    });

    test('false when the native side fails or cannot take the image', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'codec_failed');
      });
      final image = img.Image(width: 2, height: 2);
      expect(
        await NativeCodec.encodeJpeg(image, 'o.jpg', quality: 90),
        isFalse,
      );

      var called = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        called = true;
        return true;
      });
      final hdr = img.Image(width: 2, height: 2, format: img.Format.float32);
      expect(await NativeCodec.encodeJpeg(hdr, 'o.jpg', quality: 90), isFalse);
      expect(called, isFalse);
    });
  });

  group('open, warp and release', () {
    Map<String, Object?> opened({int id = 7, int scale = 2}) => {
      'id': id,
      'bytes': Uint8List.fromList(List.generate(2 * 3 * 3, (i) => i)),
      'width': 2,
      'height': 3,
      'fullWidth': 4,
      'fullHeight': 6,
      'uprightWidth': 6,
      'uprightHeight': 4,
      'scale': scale,
    };

    test('open gives the preview and the size of the full photo', () async {
      Map<Object?, Object?>? seen;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'open');
        seen = call.arguments as Map;
        return opened();
      });
      final p = await NativeCodec.open('p.jpg', allowScale: true);
      expect(p, isNotNull);
      expect(p!.id, 7);
      expect((p.uprightWidth, p.uprightHeight), (6, 4));
      expect((p.preview.image.width, p.preview.image.height), (2, 3));
      expect(p.preview.scale, 2);
      expect(p.preview.orientationApplied, isTrue);
      expect(seen!['halfFrom'], DecodePolicy.preview.halfFrom);
      expect(seen!['allowScale'], isTrue);
    });

    test('a photo the phone cannot open gives null', () async {
      messenger.setMockMethodCallHandler(channel, (call) async => null);
      expect(await NativeCodec.open('x', allowScale: true), isNull);
    });

    test('an open that does not hold together is released again', () async {
      final released = <int>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'release') {
          released.add((call.arguments as Map)['id'] as int);
          return true;
        }
        return opened(scale: 3); // not a scale the pipeline knows
      });
      expect(await NativeCodec.open('x', allowScale: true), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(released, [7]);
    });

    test('warp hands over the corners and gets the flattened page', () async {
      Map<Object?, Object?>? seen;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'warp');
        seen = call.arguments as Map;
        return {
          'bytes': Uint8List.fromList(List.generate(4 * 2 * 3, (i) => i)),
          'width': 4,
          'height': 2,
          'warpMs': 11,
          'packMs': 3,
        };
      });
      const quad = [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9];
      final page = await NativeCodec.warp(7, quad, 4, 2);
      expect(page, isNotNull);
      expect((page!.width, page.height, page.numChannels), (4, 2, 3));
      expect(seen!['id'], 7);
      expect(seen!['quad'], quad);
      expect((seen!['width'], seen!['height']), (4, 2));
      expect(NativeCodec.lastTiming['nWarp'], 11);
    });

    test('warp gives null for a wrong size or an error', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => {'bytes': Uint8List(6), 'width': 1, 'height': 2},
      );
      expect(await NativeCodec.warp(7, List.filled(8, 0.5), 4, 2), isNull);

      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'codec_failed');
      });
      expect(await NativeCodec.warp(7, List.filled(8, 0.5), 4, 2), isNull);
    });

    test('release never throws', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'nope');
      });
      await NativeCodec.release(7);
    });
  });
}

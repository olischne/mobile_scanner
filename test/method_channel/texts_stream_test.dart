import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/src/method_channel/mobile_scanner_method_channel.dart';
import 'package:mobile_scanner/src/mobile_scanner_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('texts stream', () {
    late MethodChannelMobileScanner platform;
    var listening = false;

    setUp(() {
      platform = MethodChannelMobileScanner();
      listening = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            platform.textsEventChannel,
            MockStreamHandler.inline(
              onListen: (_, events) {
                listening = true;
                events
                  ..success({
                    'lines': [
                      {
                        'text': '1495593',
                        'left': 0.2,
                        'top': 0.4,
                        'right': 0.5,
                        'bottom': 0.45,
                      },
                    ],
                    'width': 1080.0,
                    'height': 1920.0,
                    'durationMs': 300,
                  })
                  // An event that is not a read is passed over.
                  ..success({'width': 1.0, 'height': 1.0})
                  ..success({
                    'lines': <Object?>[],
                    'width': 1080.0,
                    'height': 1920.0,
                    'durationMs': 250,
                  });
              },
              onCancel: (_) => listening = false,
            ),
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(platform.textsEventChannel, null);
    });

    test('sends the reads the platform sends', () async {
      final texts = await platform.textStream.take(2).toList();

      expect(texts.map((text) => text.lines.map((line) => line.text)), [
        ['1495593'],
        <String>[],
      ]);
      expect(texts.map((text) => text.duration.inMilliseconds), [300, 250]);
    });

    test('asks the platform for text only while it is listened to', () async {
      expect(listening, isFalse);

      final subscription = platform.textStream.listen((_) {});
      await pumpEventQueue();
      expect(listening, isTrue);

      await subscription.cancel();
      await pumpEventQueue();
      expect(listening, isFalse);
    });
  });

  test('a platform that reads no text has an empty texts stream', () async {
    final platform = _PlatformWithoutText();

    expect(await platform.textStream.isEmpty, isTrue);
  });
}

class _PlatformWithoutText extends MobileScannerPlatform {}

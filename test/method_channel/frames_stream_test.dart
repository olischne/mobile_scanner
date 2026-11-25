import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/src/method_channel/mobile_scanner_method_channel.dart';
import 'package:mobile_scanner/src/mobile_scanner_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('frames stream', () {
    late MethodChannelMobileScanner platform;
    var listening = false;

    setUp(() {
      platform = MethodChannelMobileScanner();
      listening = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            platform.framesEventChannel,
            MockStreamHandler.inline(
              onListen: (_, events) {
                listening = true;
                events
                  ..success({
                    'bytes': Uint8List.fromList([1, 2, 3]),
                    'width': 1080.0,
                    'height': 1920.0,
                  })
                  // An event without an image is passed over.
                  ..success({'width': 1.0, 'height': 1.0})
                  ..success({
                    'bytes': Uint8List.fromList([4, 5]),
                    'width': 1920.0,
                    'height': 1080.0,
                  });
              },
              onCancel: (_) => listening = false,
            ),
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(platform.framesEventChannel, null);
    });

    test('sends the frames the platform sends', () async {
      final frames = await platform.framesStream.take(2).toList();

      expect(frames.map((frame) => frame.bytes), [
        [1, 2, 3],
        [4, 5],
      ]);
      expect(frames.map((frame) => frame.size), const [
        Size(1080, 1920),
        Size(1920, 1080),
      ]);
    });

    test('asks the platform for frames only while it is listened to', () async {
      expect(listening, isFalse);

      final subscription = platform.framesStream.listen((_) {});
      await pumpEventQueue();
      expect(listening, isTrue);

      await subscription.cancel();
      await pumpEventQueue();
      expect(listening, isFalse);
    });
  });

  test('a platform that sends no frames has an empty frames stream', () async {
    final platform = _PlatformWithoutFrames();

    expect(await platform.framesStream.isEmpty, isTrue);
  });
}

class _PlatformWithoutFrames extends MobileScannerPlatform {}

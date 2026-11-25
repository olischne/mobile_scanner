import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/src/objects/scanner_frame.dart';

void main() {
  group('$ScannerFrame.fromNative', () {
    test('reads the bytes and size of a frame', () {
      final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

      final frame = ScannerFrame.fromNative({
        'bytes': bytes,
        'width': 1080.0,
        'height': 1920.0,
      });

      expect(frame?.bytes, same(bytes));
      expect(frame?.size, const Size(1080, 1920));
    });

    test('accepts integer dimensions', () {
      final frame = ScannerFrame.fromNative({
        'bytes': Uint8List(1),
        'width': 640,
        'height': 480,
      });

      expect(frame?.size, const Size(640, 480));
    });

    test('returns null for an event without an image', () {
      expect(ScannerFrame.fromNative({'width': 1.0, 'height': 1.0}), isNull);
      expect(
        ScannerFrame.fromNative({'bytes': Uint8List(1), 'width': 1.0}),
        isNull,
      );
    });
  });
}

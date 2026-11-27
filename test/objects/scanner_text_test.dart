import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/src/objects/scanner_text.dart';

void main() {
  group('$ScannerText.fromNative', () {
    test('reads the lines, size and duration of a read', () {
      final text = ScannerText.fromNative({
        'lines': [
          {
            'text': 'Art.-Nr. 1495593',
            'left': 0.1,
            'top': 0.4,
            'right': 0.7,
            'bottom': 0.45,
          },
        ],
        'width': 1080.0,
        'height': 1920.0,
        'durationMs': 412,
      });

      expect(text?.lines.single.text, 'Art.-Nr. 1495593');
      expect(
        text?.lines.single.boundingBox,
        const Rect.fromLTRB(0.1, 0.4, 0.7, 0.45),
      );
      expect(text?.size, const Size(1080, 1920));
      expect(text?.duration, const Duration(milliseconds: 412));
    });

    test('passes over a line without text', () {
      final text = ScannerText.fromNative({
        'lines': [
          {'left': 0.1, 'top': 0.1, 'right': 0.2, 'bottom': 0.2},
        ],
        'width': 640,
        'height': 480,
        'durationMs': 1,
      });

      expect(text?.lines, isEmpty);
      expect(text?.size, const Size(640, 480));
    });

    test('returns null for an event that is not a read', () {
      expect(
        ScannerText.fromNative({'width': 1.0, 'height': 1.0, 'durationMs': 1}),
        isNull,
      );
      expect(
        ScannerText.fromNative({'lines': <Object?>[], 'width': 1.0}),
        isNull,
      );
    });
  });
}

import 'package:flutter/widgets.dart';

/// A line of text read on a camera frame of a running scanner.
@immutable
class ScannerTextLine {
  /// Create a new [ScannerTextLine] instance.
  const ScannerTextLine({required this.text, required this.boundingBox});

  /// The text of the line.
  final String text;

  /// The line's box, as a fraction of the frame turned upright.
  final Rect boundingBox;
}

/// The text read on a camera frame of a running scanner.
///
/// See `MobileScannerController.texts`.
@immutable
class ScannerText {
  /// Create a new [ScannerText] instance.
  const ScannerText({
    required this.lines,
    required this.size,
    required this.duration,
  });

  /// Create a [ScannerText] from the event the platform sends on the texts
  /// channel, or `null` when the event is not one.
  static ScannerText? fromNative(Map<Object?, Object?> event) {
    final lines = event['lines'];
    final width = event['width'];
    final height = event['height'];
    final durationMs = event['durationMs'];

    if (lines is! List<Object?> ||
        width is! num ||
        height is! num ||
        durationMs is! num) {
      return null;
    }

    return ScannerText(
      lines: <ScannerTextLine>[
        for (final line in lines.whereType<Map<Object?, Object?>>())
          if (line['text'] case final String text)
            ScannerTextLine(
              text: text,
              boundingBox: Rect.fromLTRB(
                (line['left'] as num? ?? 0).toDouble(),
                (line['top'] as num? ?? 0).toDouble(),
                (line['right'] as num? ?? 0).toDouble(),
                (line['bottom'] as num? ?? 0).toDouble(),
              ),
            ),
      ],
      size: Size(width.toDouble(), height.toDouble()),
      duration: Duration(milliseconds: durationMs.toInt()),
    );
  }

  /// The lines read, in the recognizer's order.
  final List<ScannerTextLine> lines;

  /// The size of the frame turned upright, in pixels.
  final Size size;

  /// How long the recognizer took to read the frame.
  final Duration duration;
}

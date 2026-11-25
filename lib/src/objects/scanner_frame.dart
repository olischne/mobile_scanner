import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A camera frame of a running scanner, sent whether or not it holds a barcode.
///
/// See `MobileScannerController.frames`.
@immutable
class ScannerFrame {
  /// Create a new [ScannerFrame] instance.
  const ScannerFrame({required this.bytes, required this.size});

  /// Create a [ScannerFrame] from the event the platform sends on the frames
  /// channel, or `null` when the event holds no image.
  static ScannerFrame? fromNative(Map<Object?, Object?> event) {
    final bytes = event['bytes'];
    final width = event['width'];
    final height = event['height'];

    if (bytes is! Uint8List || width is! num || height is! num) {
      return null;
    }

    return ScannerFrame(
      bytes: bytes,
      size: Size(width.toDouble(), height.toDouble()),
    );
  }

  /// The frame, encoded as a JPEG, turned upright as the preview shows it.
  final Uint8List bytes;

  /// The size of the frame in pixels.
  final Size size;
}

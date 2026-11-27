//
//  TextStreamHandler.swift
//  mobile_scanner
//

import CoreGraphics
import Foundation
import Vision

#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif

/// Reads the text on the frames analyzed for barcodes with Vision, and sends it to Dart while Dart
/// listens to the texts channel.
///
/// Vision reads the same upright image the barcode scanner reads, on its own queue, so reading text
/// never holds up barcode detection, and a frame is skipped while the previous one is still being
/// read. The read is accurate, without language correction, which turns codes and article numbers
/// into words, and prefers German and English.
///
/// Kept in its own file, with a single call from the plugin, so the fork applies to new versions of
/// mobile_scanner with little to merge.
class TextStreamHandler: NSObject, FlutterStreamHandler {

    private let lock = NSLock()
    private var eventSink: FlutterEventSink?
    private var readInFlight = false

    private let readingQueue = DispatchQueue(label: "com.juliansteenbakker.mobile_scanner.textReadingQueue", qos: .userInitiated)

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        lock.lock()
        eventSink = events
        lock.unlock()
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        lock.lock()
        eventSink = nil
        lock.unlock()
        return nil
    }

    /// Reads the text on `image` and sends its lines, each with its box as a fraction of the image,
    /// unless Dart stopped listening or a frame is still being read.
    func readText(_ image: CGImage) {
        guard #available(iOS 13.0, macOS 10.15, *) else { return }

        lock.lock()
        if eventSink == nil || readInFlight {
            lock.unlock()
            return
        }
        readInFlight = true
        lock.unlock()

        readingQueue.async { [weak self] in
            let started = Date()
            let lines = TextStreamHandler.lines(in: image)
            let durationMs = Int(Date().timeIntervalSince(started) * 1000)

            DispatchQueue.main.async {
                guard let self else { return }

                self.lock.lock()
                let sink = self.eventSink
                self.readInFlight = false
                self.lock.unlock()

                sink?([
                    "lines": lines,
                    "width": Double(image.width),
                    "height": Double(image.height),
                    "durationMs": durationMs,
                ])
            }
        }
    }

    /// The lines Vision reads on `image`, with boxes from the top left, as Dart expects them.
    @available(iOS 13.0, macOS 10.15, *)
    private static func lines(in image: CGImage) -> [[String: Any]] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["de-DE", "en-US"]

        do {
            try VNImageRequestHandler(cgImage: image).perform([request])
        } catch {
            return []
        }

        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            // Vision's boxes are fractions of the image from the bottom left.
            let box = observation.boundingBox
            return [
                "text": text,
                "left": Double(box.minX),
                "top": Double(1 - box.maxY),
                "right": Double(box.maxX),
                "bottom": Double(1 - box.minY),
            ]
        }
    }
}

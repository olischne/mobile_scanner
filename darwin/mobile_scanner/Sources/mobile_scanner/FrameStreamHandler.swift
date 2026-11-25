//
//  FrameStreamHandler.swift
//  mobile_scanner
//

import CoreGraphics
import Foundation

#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif

/// Sends camera frames to Dart, with or without barcodes, while Dart listens to the frames channel.
///
/// A frame is encoded on its own queue, so encoding never holds up barcode detection, and a frame is
/// skipped while the previous one is still being encoded.
class FrameStreamHandler: NSObject, FlutterStreamHandler {

    private let lock = NSLock()
    private var eventSink: FlutterEventSink?
    private var frameInFlight = false

    private let encodingQueue = DispatchQueue(label: "com.juliansteenbakker.mobile_scanner.frameEncodingQueue", qos: .userInitiated)

    /// Whether Dart listens for frames, so that frames are only encoded while they are used.
    var isListening: Bool {
        lock.lock()
        defer { lock.unlock() }
        return eventSink != nil
    }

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

    /// Sends `image`, encoded as a JPEG, unless Dart stopped listening or a frame is still being encoded.
    func publishFrame(_ image: CGImage) {
        lock.lock()
        if eventSink == nil || frameInFlight {
            lock.unlock()
            return
        }
        frameInFlight = true
        lock.unlock()

        encodingQueue.async { [weak self] in
            let bytes = image.jpegData(compressionQuality: 0.8)

            DispatchQueue.main.async {
                guard let self else { return }

                self.lock.lock()
                let sink = self.eventSink
                self.frameInFlight = false
                self.lock.unlock()

                guard let bytes, let sink else { return }

                sink([
                    "bytes": FlutterStandardTypedData(bytes: bytes),
                    "width": Double(image.width),
                    "height": Double(image.height),
                ])
            }
        }
    }
}

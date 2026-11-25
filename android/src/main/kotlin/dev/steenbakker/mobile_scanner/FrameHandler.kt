package dev.steenbakker.mobile_scanner

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

/**
 * Sends camera frames to Dart, with or without barcodes, while Dart listens to the frames channel.
 */
class FrameHandler(binaryMessenger: BinaryMessenger) : EventChannel.StreamHandler {

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    private val eventChannel = EventChannel(
        binaryMessenger,
        "dev.steenbakker.mobile_scanner/scanner/frames"
    )

    init {
        eventChannel.setStreamHandler(this)
    }

    /** Whether Dart listens for frames, so that frames are only encoded while they are used. */
    val isListening: Boolean
        get() = eventSink != null

    fun publishFrame(image: ByteArray, width: Int, height: Int) {
        Handler(Looper.getMainLooper()).post {
            eventSink?.success(mapOf(
                "bytes" to image,
                "width" to width.toDouble(),
                "height" to height.toDouble(),
            ))
        }
    }

    fun dispose() {
        eventChannel.setStreamHandler(null)
        eventSink = null
    }

    override fun onListen(event: Any?, eventSink: EventChannel.EventSink?) {
        this.eventSink = eventSink
    }

    override fun onCancel(event: Any?) {
        this.eventSink = null
    }
}

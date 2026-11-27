package dev.steenbakker.mobile_scanner

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Reads the text on the frames analyzed for barcodes with ML Kit, and sends it to Dart while Dart
 * listens to the texts channel.
 *
 * ML Kit reads the same [InputImage] the barcode scanner reads, with no copy or encoding. A frame is
 * read only once the previous read is done, and the frame must stay open until [read] calls back.
 *
 * Kept in its own file, with a few calls from [MobileScanner], so the fork applies to new versions
 * of mobile_scanner with little to merge.
 */
class TextStreamHandler(binaryMessenger: BinaryMessenger) : EventChannel.StreamHandler {

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    private val eventChannel = EventChannel(
        binaryMessenger,
        "dev.steenbakker.mobile_scanner/scanner/texts"
    )

    /** Created when text is first read, and closed with the camera. */
    private var recognizer: TextRecognizer? = null

    /** Whether a frame's text is still being read, during which newer frames are not read for text. */
    private val readInFlight = AtomicBoolean(false)

    init {
        eventChannel.setStreamHandler(this)
    }

    /**
     * Whether the next frame is to be read for text: Dart listens and no read is running. When it is,
     * the caller must pass the frame to [read].
     */
    fun claimFrame(): Boolean = eventSink != null && readInFlight.compareAndSet(false, true)

    /** Gives up a frame [claimFrame] claimed but that could not be read. */
    fun releaseClaim() = readInFlight.set(false)

    /**
     * Reads the text on [inputImage], turned by [rotationDegrees], sends its lines to Dart, each with
     * its box as a fraction of the upright frame, then calls [done] so the frame can be released.
     */
    fun read(inputImage: InputImage, rotationDegrees: Int, done: () -> Unit) {
        val textRecognizer = recognizer
            ?: TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS).also { recognizer = it }
        val quarterTurned = rotationDegrees == 90 || rotationDegrees == 270
        val width = if (quarterTurned) inputImage.height else inputImage.width
        val height = if (quarterTurned) inputImage.width else inputImage.height
        val started = SystemClock.elapsedRealtime()

        fun finish() {
            readInFlight.set(false)
            done()
        }

        try {
            textRecognizer.process(inputImage)
                .addOnSuccessListener { text ->
                    val lines = text.textBlocks.flatMap { it.lines }.mapNotNull { line ->
                        val box = line.boundingBox ?: return@mapNotNull null
                        mapOf(
                            "text" to line.text,
                            "left" to box.left.toDouble() / width,
                            "top" to box.top.toDouble() / height,
                            "right" to box.right.toDouble() / width,
                            "bottom" to box.bottom.toDouble() / height,
                        )
                    }
                    publish(lines, width, height, SystemClock.elapsedRealtime() - started)
                }
                .addOnFailureListener { error -> Log.w(TAG, "Could not read the text of a frame", error) }
                .addOnCompleteListener { finish() }
        } catch (error: Exception) {
            Log.w(TAG, "Could not read the text of a frame", error)
            finish()
        }
    }

    /** Closes the recognizer when the camera stops. */
    fun close() {
        recognizer?.close()
        recognizer = null
        readInFlight.set(false)
    }

    fun dispose() {
        close()
        eventChannel.setStreamHandler(null)
        eventSink = null
    }

    private fun publish(lines: List<Map<String, Any>>, width: Int, height: Int, durationMs: Long) {
        Handler(Looper.getMainLooper()).post {
            eventSink?.success(mapOf(
                "lines" to lines,
                "width" to width.toDouble(),
                "height" to height.toDouble(),
                "durationMs" to durationMs.toInt(),
            ))
        }
    }

    override fun onListen(event: Any?, eventSink: EventChannel.EventSink?) {
        this.eventSink = eventSink
    }

    override fun onCancel(event: Any?) {
        this.eventSink = null
    }

    private companion object {
        const val TAG = "MobileScannerTexts"
    }
}

package com.snappaper.app

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorSpace
import android.graphics.Matrix
import android.graphics.Paint
import android.media.ExifInterface
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicInteger

/**
 * Decodes and encodes photos with the phone's own JPEG codec (libjpeg-turbo
 * behind [BitmapFactory] and [Bitmap.compress]) for the scan pipeline, which
 * spends most of an import in these two steps when they run in Dart.
 *
 * Runs on a background task queue, never on the platform (UI) thread. Every
 * failure is reported as an error and Dart then uses its own codec, so a
 * photo this code cannot read is never lost.
 */
object PhotoCodec {
    const val CHANNEL = "snappaper/codec"

    fun register(messenger: BinaryMessenger) {
        // Several scan workers decode and encode at once: a serial queue made
        // them wait for each other (about 0.4 s per page with three workers).
        val queue = try {
            messenger.makeBackgroundTaskQueue(
                BinaryMessenger.TaskQueueOptions().setIsSerial(false),
            )
        } catch (_: Throwable) {
            messenger.makeBackgroundTaskQueue()
        }
        MethodChannel(messenger, CHANNEL, StandardMethodCodec.INSTANCE, queue)
            .setMethodCallHandler { call, result -> handle(call, result) }
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "decode" -> result.success(decode(call))
                "encodeJpeg" -> {
                    encodeJpeg(call)
                    result.success(true)
                }
                "open" -> result.success(open(call))
                "warp" -> result.success(warp(call))
                "release" -> {
                    release(call.argument<Number>("id")?.toInt())
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        } catch (t: Throwable) { // includes OutOfMemoryError: Dart falls back
            result.error("codec_failed", t.message ?: t.javaClass.simpleName, null)
        }
    }

    /**
     * Arguments: path, allowScale, halfFrom, quarterFrom (the long side in px
     * from which a photo is decoded at 1/2 or 1/4 size, as `PhotoDecode` in
     * Dart defines them). Returns null when the file is not a picture this
     * decoder reads; otherwise a map with the packed RGB `bytes`, `width` and
     * `height` (orientation applied), `fullWidth` and `fullHeight` (the file's
     * own size) and `scale`.
     */
    private fun decode(call: MethodCall): Map<String, Any>? {
        val started = System.currentTimeMillis()
        // How long the call waited (transport and queue) before this started.
        val queueMs = call.argument<Number>("sentAtMs")?.let { started - it.toLong() } ?: -1L
        val path = call.argument<String>("path") ?: return null
        val allowScale = call.argument<Boolean>("allowScale") ?: true
        val halfFrom = call.argument<Int>("halfFrom") ?: 7000
        val quarterFrom = call.argument<Int>("quarterFrom") ?: 14000

        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        val fullW = bounds.outWidth
        val fullH = bounds.outHeight
        if (fullW <= 0 || fullH <= 0) return null

        val longSide = maxOf(fullW, fullH)
        val scale = when {
            !allowScale -> 1
            longSide >= quarterFrom -> 4
            longSide >= halfFrom -> 2
            else -> 1
        }
        val options = BitmapFactory.Options().apply {
            inSampleSize = scale
            inPreferredConfig = Bitmap.Config.ARGB_8888
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                inPreferredColorSpace = ColorSpace.get(ColorSpace.Named.SRGB)
            }
        }
        val bitmap = BitmapFactory.decodeFile(path, options) ?: return null
        val decodedAt = System.currentTimeMillis()
        try {
            val w = bitmap.width
            val h = bitmap.height
            val packed = PixelPack.toRgb(w, h, readOrientation(path)) { y, n, buf ->
                bitmap.getPixels(buf, 0, w, 0, y, w, n)
            }
            return hashMapOf(
                "queueMs" to queueMs,
                "decodeMs" to (decodedAt - started),
                "packMs" to (System.currentTimeMillis() - decodedAt),
                "bytes" to packed.bytes,
                "width" to packed.width,
                "height" to packed.height,
                "fullWidth" to fullW,
                "fullHeight" to fullH,
                "scale" to scale,
            )
        } finally {
            bitmap.recycle()
        }
    }

    /** A decoded full-size photo waiting for its page to be cut out of it. */
    private class Held(
        val bitmap: Bitmap,
        val orientation: Int,
        val uprightW: Int,
        val uprightH: Int,
    ) {
        val since = System.currentTimeMillis()
        var inUse: Int = 0
        var disposed: Boolean = false
    }

    private val held = ConcurrentHashMap<Int, Held>()
    private val nextId = AtomicInteger(1)

    /** A photo nobody collected (Dart crashed) is dropped after this long. */
    private const val HOLD_MS = 120_000L
    private const val MAX_HELD = 8

    private fun tryRetain(id: Int): Held? {
        val h = held[id] ?: return null
        synchronized(h) {
            if (h.disposed || h.bitmap.isRecycled) return null
            h.inUse++
            return h
        }
    }

    private fun releaseUse(h: Held) {
        val shouldRecycle = synchronized(h) {
            h.inUse--
            h.disposed && h.inUse <= 0 && !h.bitmap.isRecycled
        }
        if (shouldRecycle) h.bitmap.recycle()
    }

    private fun evict(id: Int) {
        val h = held.remove(id) ?: return
        val shouldRecycle = synchronized(h) {
            h.disposed = true
            h.inUse <= 0 && !h.bitmap.isRecycled
        }
        if (shouldRecycle) h.bitmap.recycle()
    }

    private fun release(id: Int?) {
        if (id == null) return
        evict(id)
    }

    private fun dropStale() {
        val now = System.currentTimeMillis()
        for ((id, h) in held.entries.toList()) {
            if (now - h.since > HOLD_MS) evict(id)
        }
        while (held.size >= MAX_HELD) {
            val oldest = held.entries
                .filter { synchronized(it.value) { it.value.inUse == 0 } }
                .minByOrNull { it.value.since }
                ?: break
            evict(oldest.key)
        }
    }

    /**
     * Decodes the photo in full and KEEPS it here; hands Dart a smaller upright
     * copy to look for the page in. Arguments as for decode (path, allowScale,
     * halfFrom, quarterFrom: they decide how small the copy is). Returns null
     * when the file cannot be read; otherwise the decode map plus `id` (for
     * [warp] and `release`) and `uprightWidth` / `uprightHeight`, the size of the
     * full photo as it will look upright.
     */
    private fun open(call: MethodCall): Map<String, Any>? {
        val started = System.currentTimeMillis()
        val queueMs = call.argument<Number>("sentAtMs")?.let { started - it.toLong() } ?: -1L
        val path = call.argument<String>("path") ?: return null
        val allowScale = call.argument<Boolean>("allowScale") ?: true
        val halfFrom = call.argument<Int>("halfFrom") ?: 3600
        val quarterFrom = call.argument<Int>("quarterFrom") ?: 14000

        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        val fullW = bounds.outWidth
        val fullH = bounds.outHeight
        if (fullW <= 0 || fullH <= 0) return null
        val longSide = maxOf(fullW, fullH)
        val scale = when {
            !allowScale -> 1
            longSide >= quarterFrom -> 4
            longSide >= halfFrom -> 2
            else -> 1
        }
        dropStale()
        val full = BitmapFactory.decodeFile(path, BitmapFactory.Options().apply {
            inPreferredConfig = Bitmap.Config.ARGB_8888
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                inPreferredColorSpace = ColorSpace.get(ColorSpace.Named.SRGB)
            }
        }) ?: return null
        val decodedAt = System.currentTimeMillis()
        var keep = false
        try {
            val orientation = readOrientation(path)
            val swap = orientation in 5..8
            // The copy for Dart: halved until it is 1/scale of the photo.
            var preview = full
            var left = scale
            while (left > 1) {
                val next = Bitmap.createScaledBitmap(
                    preview,
                    maxOf(1, preview.width / 2),
                    maxOf(1, preview.height / 2),
                    true,
                )
                if (preview !== full) preview.recycle()
                preview = next
                left /= 2
            }
            val packed = try {
                val pw = preview.width
                PixelPack.toRgb(pw, preview.height, orientation) { y, n, buf ->
                    preview.getPixels(buf, 0, pw, 0, y, pw, n)
                }
            } finally {
                if (preview !== full) preview.recycle()
            }
            val id = nextId.getAndIncrement()
            val h = Held(
                full,
                orientation,
                if (swap) full.height else full.width,
                if (swap) full.width else full.height,
            )
            held[id] = h
            keep = true
            return hashMapOf(
                "id" to id,
                "bytes" to packed.bytes,
                "width" to packed.width,
                "height" to packed.height,
                "fullWidth" to fullW,
                "fullHeight" to fullH,
                "uprightWidth" to h.uprightW,
                "uprightHeight" to h.uprightH,
                "scale" to scale,
                "queueMs" to queueMs,
                "decodeMs" to (decodedAt - started),
                "packMs" to (System.currentTimeMillis() - decodedAt),
            )
        } finally {
            if (!keep) full.recycle()
        }
    }

    /**
     * Cuts the page out of a photo kept by [open]. Arguments: id, quad (8
     * numbers: top-left, top-right, bottom-right, bottom-left as shares of the
     * UPRIGHT photo's width and height), width, height of the result. Returns
     * the flattened page as packed RGB (`bytes`, `width`, `height`, `warpMs`).
     * Parts of the page outside the photo come out white.
     */
    private fun warp(call: MethodCall): Map<String, Any> {
        val started = System.currentTimeMillis()
        val id = call.argument<Number>("id")?.toInt() ?: throw IllegalArgumentException("id")
        val photo = tryRetain(id) ?: throw IllegalStateException("The photo is no longer held")
        try {
            val q = call.argument<List<Number>>("quad") ?: throw IllegalArgumentException("quad")
            val outW = call.argument<Int>("width") ?: throw IllegalArgumentException("width")
            val outH = call.argument<Int>("height") ?: throw IllegalArgumentException("height")
            require(q.size == 8) { "quad needs 8 numbers" }
            require(outW in 16..8000 && outH in 16..8000) { "bad page size ${outW}x$outH" }

            val raw = photo.bitmap
            val src = FloatArray(8)
            for (i in 0 until 4) {
                val p = PixelPack.uprightToRaw(
                    photo.orientation,
                    raw.width,
                    raw.height,
                    q[2 * i].toDouble() * photo.uprightW,
                    q[2 * i + 1].toDouble() * photo.uprightH,
                )
                src[2 * i] = p[0].toFloat()
                src[2 * i + 1] = p[1].toFloat()
            }
            val dst = floatArrayOf(
                0f, 0f,
                outW.toFloat(), 0f,
                outW.toFloat(), outH.toFloat(),
                0f, outH.toFloat(),
            )
            val matrix = Matrix()
            if (!matrix.setPolyToPoly(src, 0, dst, 0, 4)) {
                throw IllegalArgumentException("The corners do not form a page")
            }
            val out = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
            try {
                out.eraseColor(-0x1) // white, where the page leaves the photo
                val paint = Paint().apply {
                    isFilterBitmap = true
                    isAntiAlias = true
                }
                Canvas(out).drawBitmap(raw, matrix, paint)
                val warpedAt = System.currentTimeMillis()
                val packed = PixelPack.toRgb(outW, outH, 1) { y, n, buf ->
                    out.getPixels(buf, 0, outW, 0, y, outW, n)
                }
                return hashMapOf(
                    "bytes" to packed.bytes,
                    "width" to packed.width,
                    "height" to packed.height,
                    "warpMs" to (warpedAt - started),
                    "packMs" to (System.currentTimeMillis() - warpedAt),
                )
            } finally {
                out.recycle()
            }
        } finally {
            releaseUse(photo)
        }
    }

    /** Arguments: path, width, height, bytes (packed RGB), quality (1..100). */
    private fun encodeJpeg(call: MethodCall) {
        val path = call.argument<String>("path") ?: throw IllegalArgumentException("path")
        val w = call.argument<Int>("width") ?: throw IllegalArgumentException("width")
        val h = call.argument<Int>("height") ?: throw IllegalArgumentException("height")
        val rgb = call.argument<ByteArray>("bytes") ?: throw IllegalArgumentException("bytes")
        val quality = (call.argument<Int>("quality") ?: 90).coerceIn(1, 100)

        // Written beside the target and renamed, so a cut-short write never
        // leaves a half file under the real name.
        val target = File(path)
        val part = File("$path.part")
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        try {
            PixelPack.fromRgb(w, h, rgb) { y, n, buf ->
                bitmap.setPixels(buf, 0, w, 0, y, w, n)
            }
            FileOutputStream(part).use { out ->
                if (!bitmap.compress(Bitmap.CompressFormat.JPEG, quality, out)) {
                    throw IOException("The picture could not be compressed")
                }
                out.flush()
            }
            if (!part.renameTo(target)) {
                part.copyTo(target, overwrite = true)
                part.delete()
            }
        } catch (t: Throwable) {
            part.delete()
            throw t
        } finally {
            bitmap.recycle()
        }
    }

    private fun readOrientation(path: String): Int {
        val value = try {
            ExifInterface(path).getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL,
            )
        } catch (_: Exception) {
            ExifInterface.ORIENTATION_NORMAL
        }
        return if (value in 1..8) value else ExifInterface.ORIENTATION_NORMAL
    }
}

package com.snappaper.app

import java.util.concurrent.Callable
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Pixel shuffling for [PhotoCodec], kept free of Android classes so it can be
 * unit tested on a plain JVM.
 *
 * Photos are handed to Dart as packed RGB (3 bytes per pixel) with the EXIF
 * orientation already applied, so Dart never has to rotate a 12 MP picture.
 */
internal object PixelPack {
    /** Rows converted at a time: bounds the temporary IntArray (w * ROWS ints). */
    const val ROWS = 128

    /** Pictures at least this tall are converted by several threads. */
    private const val PARALLEL_FROM_ROWS = 2 * ROWS

    /**
     * Shared by every decode: three scan workers decoding at once must not each
     * start their own set of threads. Daemon threads, so they never keep the
     * app process alive.
     */
    private val pool: ExecutorService by lazy {
        Executors.newFixedThreadPool(
            Runtime.getRuntime().availableProcessors().coerceIn(2, 4),
        ) { r -> Thread(r, "pixel-pack").apply { isDaemon = true } }
    }

    private const val OPAQUE = -0x1000000 // 0xFF000000

    class Packed(val bytes: ByteArray, val width: Int, val height: Int)

    /**
     * Where source pixel (sx, sy) of a [w] x [h] picture lands once EXIF
     * [orientation] is applied: dx = a1*sx + b1*sy + c1, dy = a2*sx + b2*sy + c2,
     * returned as [a1, b1, c1, a2, b2, c2]. Values 5..8 swap width and height.
     * Anything outside 1..8 means "as is".
     */
    fun transform(orientation: Int, w: Int, h: Int): IntArray = when (orientation) {
        2 -> intArrayOf(-1, 0, w - 1, 0, 1, 0) // mirrored
        3 -> intArrayOf(-1, 0, w - 1, 0, -1, h - 1) // 180 degrees
        4 -> intArrayOf(1, 0, 0, 0, -1, h - 1) // mirrored vertically
        5 -> intArrayOf(0, 1, 0, 1, 0, 0) // transposed
        6 -> intArrayOf(0, -1, h - 1, 1, 0, 0) // 90 degrees clockwise
        7 -> intArrayOf(0, -1, h - 1, -1, 0, w - 1) // transverse
        8 -> intArrayOf(0, 1, 0, -1, 0, w - 1) // 90 degrees counter-clockwise
        else -> intArrayOf(1, 0, 0, 0, 1, 0)
    }

    /**
     * The point (x, y) of the upright picture (pixel EDGE coordinates, 0..width
     * and 0..height of the upright picture) as a point of the stored, not yet
     * rotated picture of [rawW] x [rawH] px that [orientation] belongs to.
     * The inverse of what [transform] does to pixels, for sub-pixel points.
     */
    fun uprightToRaw(orientation: Int, rawW: Int, rawH: Int, x: Double, y: Double): DoubleArray {
        // transform() works on pixel indices (0..w-1); on edges it is 0..w.
        val t = transform(orientation, rawW + 1, rawH + 1)
        val a1 = t[0]; val b1 = t[1]; val c1 = t[2]
        val a2 = t[3]; val b2 = t[4]; val c2 = t[5]
        val det = (a1 * b2 - b1 * a2).toDouble() // always +1 or -1
        val rx = x - c1
        val ry = y - c2
        return doubleArrayOf((b2 * rx - b1 * ry) / det, (-a2 * rx + a1 * ry) / det)
    }

    /**
     * ARGB rows (as [readRows] fills them: the [n] rows starting at row [y]
     * into the buffer, [w] ints per row) to packed RGB, rotated by EXIF
     * [orientation]. Transparent pixels are blended onto white.
     */
    fun toRgb(
        w: Int,
        h: Int,
        orientation: Int,
        readRows: (y: Int, n: Int, buf: IntArray) -> Unit,
    ): Packed {
        val swap = orientation in 5..8
        val ow = if (swap) h else w
        val oh = if (swap) w else h
        val t = transform(orientation, w, h)
        val a1 = t[0]
        val b1 = t[1]
        val c1 = t[2]
        val a2 = t[3]
        val b2 = t[4]
        val c2 = t[5]
        val out = ByteArray(Math.multiplyExact(Math.multiplyExact(ow, oh), 3))
        val stepX = (a2 * ow + a1) * 3

        // Rows [from, to) of the source. Different source rows land on different
        // output pixels, so ranges can be converted at the same time.
        fun convert(from: Int, to: Int) {
            val rows = minOf(ROWS, to - from)
            val buf = IntArray(w * rows)
            var y = from
            while (y < to) {
                val n = minOf(rows, to - y)
                readRows(y, n, buf)
                for (r in 0 until n) {
                    val sy = y + r
                    var d = ((b2 * sy + c2) * ow + b1 * sy + c1) * 3
                    var i = r * w
                    for (sx in 0 until w) {
                        val p = buf[i++]
                        var red = (p shr 16) and 0xFF
                        var green = (p shr 8) and 0xFF
                        var blue = p and 0xFF
                        val alpha = p ushr 24
                        if (alpha != 0xFF) {
                            val inv = 0xFF - alpha
                            red = (red * alpha + 0xFF * inv + 127) / 0xFF
                            green = (green * alpha + 0xFF * inv + 127) / 0xFF
                            blue = (blue * alpha + 0xFF * inv + 127) / 0xFF
                        }
                        out[d] = red.toByte()
                        out[d + 1] = green.toByte()
                        out[d + 2] = blue.toByte()
                        d += stepX
                    }
                }
                y += n
            }
        }

        val parts = if (h >= PARALLEL_FROM_ROWS) minOf(4, h / ROWS) else 1
        if (parts <= 1) {
            convert(0, h)
        } else {
            val tasks = (0 until parts).map { k ->
                Callable { convert(h * k / parts, h * (k + 1) / parts) }
            }
            // get() hands any failure of a part to the caller.
            pool.invokeAll(tasks).forEach { it.get() }
        }
        return Packed(out, ow, oh)
    }

    /**
     * Packed RGB ([rgb] holds w * h * 3 bytes) to opaque ARGB rows;
     * [writeRows] receives the [n] rows starting at row [y] ([w] ints per row).
     */
    fun fromRgb(
        w: Int,
        h: Int,
        rgb: ByteArray,
        writeRows: (y: Int, n: Int, buf: IntArray) -> Unit,
    ) {
        require(w > 0 && h > 0 && rgb.size.toLong() == w.toLong() * h * 3) {
            "The pixel buffer does not match ${w}x$h"
        }
        val rows = minOf(ROWS, h)
        val buf = IntArray(w * rows)
        var y = 0
        while (y < h) {
            val n = minOf(rows, h - y)
            var s = y * w * 3
            for (i in 0 until n * w) {
                val red = rgb[s].toInt() and 0xFF
                val green = rgb[s + 1].toInt() and 0xFF
                val blue = rgb[s + 2].toInt() and 0xFF
                buf[i] = OPAQUE or (red shl 16) or (green shl 8) or blue
                s += 3
            }
            writeRows(y, n, buf)
            y += n
        }
    }
}

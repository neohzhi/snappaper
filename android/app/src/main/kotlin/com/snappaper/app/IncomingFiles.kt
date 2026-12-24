package com.snappaper.app

import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.concurrent.Executors

/**
 * "Open with" and "Share to" Snappaper.
 *
 * Other apps hand over a content:// link, which Dart cannot open. This copies each shared file
 * into this app's private cache (off the main thread, with size limits) and passes the copies to
 * Dart over a channel. Dart then imports them like any other file.
 *
 * - A file that arrives before Dart is listening (cold start) waits in [pending] until Dart calls
 *   takeInitial; later ones are pushed straight away.
 * - The intent is consumed after reading, so a recreated activity does not import the file again.
 * - Only content:// links are accepted. file:// links are refused.
 */
object IncomingFiles {
    private const val CHANNEL = "snappaper/incoming"
    private const val MAX_FILE_BYTES = 100L * 1024 * 1024
    private const val MAX_TOTAL_BYTES = 300L * 1024 * 1024
    private const val MAX_CACHE_BYTES = 300L * 1024 * 1024
    private const val MAX_FILES = 30
    private const val MAX_TEXT_CHARS = 2_000_000
    private const val BUFFER = 64 * 1024

    private val executor = Executors.newFixedThreadPool(2) { r ->
        Thread(r, "snappaper-incoming").apply { isDaemon = true }
    }

    /** Extensions the app can import (kept in step with ImportService.supported). */
    private val SUPPORTED = setOf("pdf", "docx", "pptx", "xlsx", "csv", "txt", "jpg", "jpeg", "png")

    /** For senders whose names have no extension and whose MIME type Android does not know. */
    private val MIME_FALLBACK = mapOf(
        "application/pdf" to "pdf",
        "text/plain" to "txt",
        "text/csv" to "csv",
        "text/comma-separated-values" to "csv",
        "image/jpeg" to "jpg",
        "image/png" to "png",
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document" to "docx",
        "application/vnd.openxmlformats-officedocument.presentationml.presentation" to "pptx",
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" to "xlsx",
    )

    private var channel: MethodChannel? = null
    private var dartReady = false

    /** Batches (one per intent) that arrived before Dart asked. Main thread only. */
    private val pending = mutableListOf<List<Map<String, Any?>>>()

    private class TooLarge(message: String) : IOException(message)

    fun register(messenger: BinaryMessenger) {
        // A new FlutterEngine always starts with Dart not yet ready.
        dartReady = false
        val ch = MethodChannel(messenger, CHANNEL)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            if (call.method == "takeInitial") {
                dartReady = true
                val out = ArrayList(pending)
                pending.clear()
                result.success(out)
            } else {
                result.notImplemented()
            }
        }
    }

    fun unregister() {
        channel?.setMethodCallHandler(null)
        channel = null
        dartReady = false
    }

    /** Call from onCreate (first launch only) and onNewIntent. */
    fun handle(activity: Activity, intent: Intent?) {
        if (intent == null) return
        // Re-opened from the recents list: the old share was already dealt with.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return

        val uris = urisOf(intent)
        val text = if (intent.action == Intent.ACTION_SEND && uris.isEmpty()) {
            intent.getStringExtra(Intent.EXTRA_TEXT)?.takeIf { it.isNotBlank() }
        } else {
            null
        }
        if (uris.isEmpty() && text == null) return

        // Consume it, so a recreated activity or a later onNewIntent cannot replay it.
        intent.action = Intent.ACTION_MAIN
        intent.data = null
        intent.clipData = null
        intent.removeExtra(Intent.EXTRA_STREAM)
        intent.removeExtra(Intent.EXTRA_TEXT)
        activity.intent = intent

        val appContext = activity.applicationContext
        executor.execute {
            val batch = ArrayList<Map<String, Any?>>()
            val existing = existingCacheBytes(appContext.cacheDir)
            val remaining = (MAX_CACHE_BYTES - existing).coerceAtLeast(0L)
            val budget = longArrayOf(minOf(MAX_TOTAL_BYTES, remaining))
            for (uri in uris.take(MAX_FILES)) {
                batch.add(copyOne(appContext, uri, budget))
            }
            if (uris.size > MAX_FILES) {
                batch.add(mapOf("error" to "Only the first $MAX_FILES files were opened."))
            }
            if (text != null) batch.add(saveText(appContext, text))
            Handler(Looper.getMainLooper()).post { deliver(batch) }
        }
    }

    private fun existingCacheBytes(cacheDir: File): Long {
        var total = 0L
        val entries = cacheDir.listFiles() ?: return 0L
        for (entry in entries) {
            if (!entry.name.startsWith("incoming_")) continue
            total += if (entry.isDirectory) {
                entry.walkTopDown().filter { it.isFile }.sumOf { it.length() }
            } else {
                entry.length()
            }
        }
        return total
    }

    private fun deliver(batch: List<Map<String, Any?>>) {
        if (batch.isEmpty()) return
        val ch = channel
        if (dartReady && ch != null) ch.invokeMethod("files", batch) else pending.add(batch)
    }

    private fun urisOf(intent: Intent): List<Uri> {
        val out = LinkedHashSet<Uri>()
        when (intent.action) {
            Intent.ACTION_VIEW -> intent.data?.let { out.add(it) }
            Intent.ACTION_SEND -> streamExtra(intent)?.let { out.add(it) }
            Intent.ACTION_SEND_MULTIPLE -> out.addAll(streamListExtra(intent))
            else -> return emptyList()
        }
        // Some senders only fill ClipData.
        if (out.isEmpty()) {
            val clip = intent.clipData
            if (clip != null) {
                for (i in 0 until clip.itemCount) clip.getItemAt(i).uri?.let { out.add(it) }
            }
        }
        return out.toList()
    }

    @Suppress("DEPRECATION")
    private fun streamExtra(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra<android.os.Parcelable>(Intent.EXTRA_STREAM) as? Uri
        }

    @Suppress("DEPRECATION")
    private fun streamListExtra(intent: Intent): List<Uri> =
        (if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)
        }) ?: emptyList()

    private fun copyOne(ctx: Context, uri: Uri, budget: LongArray): Map<String, Any?> {
        val resolver = ctx.contentResolver
        val name = fileNameFor(resolver, uri)
        if (uri.scheme != ContentResolver.SCHEME_CONTENT) {
            return failure(name, "“$name” was not shared as a file, so it cannot be opened.")
        }
        var dir: File? = null
        return try {
            // One folder per file: names never collide. The "incoming_" prefix lets the app's
            // temp cleaner remove leftovers.
            dir = File(ctx.cacheDir, "incoming_${System.nanoTime()}").apply { mkdirs() }
            val target = File(dir, name)
            val input = resolver.openInputStream(uri) ?: throw IOException("could not be opened")
            val written = input.use { src ->
                target.outputStream().use { out -> copyLimited(src, out, budget) }
            }
            if (written == 0L) {
                dir.deleteRecursively()
                failure(name, "“$name” is empty.")
            } else {
                mapOf("path" to target.absolutePath, "name" to name)
            }
        } catch (e: TooLarge) {
            dir?.deleteRecursively()
            failure(name, "“$name” ${e.message}.")
        } catch (e: Exception) {
            dir?.deleteRecursively()
            failure(name, "“$name” could not be read (${e.message ?: e.javaClass.simpleName}).")
        }
    }

    private fun saveText(ctx: Context, text: String): Map<String, Any?> {
        val name = "Shared text.txt"
        var dir: File? = null
        return try {
            dir = File(ctx.cacheDir, "incoming_${System.nanoTime()}").apply { mkdirs() }
            val target = File(dir, name)
            target.writeText(text.take(MAX_TEXT_CHARS), Charsets.UTF_8)
            mapOf("path" to target.absolutePath, "name" to name)
        } catch (e: Exception) {
            dir?.deleteRecursively()
            failure(name, "The shared text could not be opened.")
        }
    }

    private fun copyLimited(input: InputStream, out: OutputStream, budget: LongArray): Long {
        val buffer = ByteArray(BUFFER)
        var total = 0L
        while (true) {
            val n = input.read(buffer)
            if (n < 0) break
            total += n
            budget[0] -= n.toLong()
            if (total > MAX_FILE_BYTES) throw TooLarge("is larger than 100 MB")
            if (budget[0] < 0) throw TooLarge("would go over the 300 MB limit for one share")
            out.write(buffer, 0, n)
        }
        return total
    }

    private fun failure(name: String, message: String): Map<String, Any?> =
        mapOf("name" to name, "error" to message)

    private fun fileNameFor(resolver: ContentResolver, uri: Uri): String {
        val raw = displayNameOf(resolver, uri) ?: uri.lastPathSegment ?: "shared"
        val mime = try {
            resolver.getType(uri)
        } catch (_: Exception) {
            null
        }
        return withExtension(sanitize(raw), mime)
    }

    private fun displayNameOf(resolver: ContentResolver, uri: Uri): String? = try {
        resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            val i = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (i >= 0 && c.moveToFirst()) c.getString(i) else null
        }
    } catch (_: Exception) {
        null
    }

    /** A safe single file name: no folders, no characters file systems reject, not too long. */
    private fun sanitize(raw: String): String {
        var s = raw.substringAfterLast('/').substringAfterLast('\\')
        s = s.replace(Regex("[\\u0000-\\u001F:*?\"<>|]"), "_").trim().trim('.')
        if (s.length > 120) {
            val ext = s.substringAfterLast('.', "")
            s = if (ext.length in 1..5) s.take(110) + "." + ext else s.take(120)
        }
        return s.ifEmpty { "shared" }
    }

    /** Adds the extension the MIME type implies when the name lacks a supported one. */
    private fun withExtension(name: String, mime: String?): String {
        val ext = name.substringAfterLast('.', "").lowercase()
        if (ext in SUPPORTED) return name
        val fromMime = mime?.let {
            MIME_FALLBACK[it.lowercase()] ?: MimeTypeMap.getSingleton().getExtensionFromMimeType(it)
        }?.lowercase()
        return if (fromMime != null && fromMime in SUPPORTED) "$name.$fromMime" else name
    }
}

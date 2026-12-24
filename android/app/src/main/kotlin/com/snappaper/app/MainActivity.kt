package com.snappaper.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.webkit.MimeTypeMap
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import kotlin.concurrent.thread

/**
 * "Save to device". file_picker writes without truncating on Android 10+, so Replace leaves the old
 * tail behind. This streams the file from disk and writes it with a truncating mode.
 */
class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null
    private var pendingSource: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // A restored activity (after the system killed the app) gets its old launch intent again.
        // Do not replay a widget tap from earlier.
        if (savedInstanceState != null &&
            intent?.action == HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
        ) {
            intent.action = Intent.ACTION_MAIN
        }
        super.onCreate(savedInstanceState)
        // "Open with" / "Share to": only a fresh launch carries a new file. A restored activity
        // gets its old intent back and must not import it again.
        if (savedInstanceState == null) IncomingFiles.handle(this, intent)
    }

    // singleTop: a file opened while the app is already running arrives here.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        IncomingFiles.handle(this, intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result -> onCall(call, result) }
        // Files opened or shared from other apps.
        IncomingFiles.register(flutterEngine.dartExecutor.binaryMessenger)
        // Photo decode/encode for the scan pipeline (background thread).
        PhotoCodec.register(flutterEngine.dartExecutor.binaryMessenger)
        // Lets the camera screen send the person to this app's Settings page when the camera
        // permission was turned off.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYSTEM_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "openAppSettings") {
                    result.success(openAppSettings())
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        IncomingFiles.unregister()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /// Opens this app's "App info" page. False when no activity can handle it.
    private fun openAppSettings(): Boolean {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
        )
        return try {
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "saveFile") {
            result.notImplemented()
            return
        }
        val source = call.argument<String>("path")
        val name = call.argument<String>("name")
        val mime = call.argument<String>("mime")
        if (source.isNullOrEmpty() || name.isNullOrEmpty() || !File(source).exists()) {
            result.error("bad_args", "The file to save was not found.", null)
            return
        }
        if (pendingResult != null) {
            result.error("busy", "Another save is already in progress.", null)
            return
        }
        pendingResult = result
        pendingSource = source
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime?.takeIf { it.isNotEmpty() } ?: guessMime(name)
            putExtra(Intent.EXTRA_TITLE, name)
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, SAVE_REQUEST)
        } catch (e: Exception) {
            finish(null, "no_picker", e.message)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val uri = data?.data
        val source = pendingSource
        if (resultCode != Activity.RESULT_OK || uri == null || source == null) {
            finish(null) // cancelled
            return
        }
        // Copy off the main thread; the file can be large.
        thread(name = "snappaper-save") {
            try {
                val file = File(source)
                copyTo(uri, file)
                verifySize(uri, file.length())
                post { finish(uri.toString()) }
            } catch (e: Exception) {
                post { finish(null, "write_failed", e.message ?: e.javaClass.simpleName) }
            }
        }
    }

    private fun copyTo(uri: Uri, source: File) {
        val resolver = contentResolver
        // "wt" truncates. A few providers reject it; then fall back to "w"
        // and cut the file to the new length afterwards.
        val truncating = try {
            resolver.openOutputStream(uri, "wt")
        } catch (_: Exception) {
            null
        }
        if (truncating != null) {
            truncating.use { out -> FileInputStream(source).use { it.copyTo(out, BUFFER) } }
            return
        }
        val pfd = resolver.openFileDescriptor(uri, "w")
            ?: throw java.io.IOException("The destination could not be opened for writing.")
        pfd.use {
            FileOutputStream(it.fileDescriptor).use { out ->
                FileInputStream(source).use { input -> input.copyTo(out, BUFFER) }
                out.flush()
                try {
                    out.channel.truncate(source.length())
                } catch (_: Exception) {
                    // Best effort: some providers do not allow it.
                }
            }
        }
    }

    /// Catches a file that was not fully replaced (stale tail or cut short).
    /// Skipped when the provider cannot report a size.
    private fun verifySize(uri: Uri, expected: Long) {
        val actual = try {
            contentResolver.openFileDescriptor(uri, "r")?.use { it.statSize } ?: -1L
        } catch (_: Exception) {
            -1L
        }
        if (actual >= 0 && actual != expected) {
            throw java.io.IOException(
                "The saved file has the wrong size ($actual instead of $expected bytes)."
            )
        }
    }

    private fun finish(path: String?, code: String? = null, message: String? = null) {
        val r = pendingResult
        pendingResult = null
        pendingSource = null
        if (code != null) r?.error(code, message, null) else r?.success(path)
    }

    private fun post(block: () -> Unit) = Handler(Looper.getMainLooper()).post(block)

    private fun guessMime(name: String): String {
        val ext = name.substringAfterLast('.', "").lowercase()
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext)
            ?: "application/octet-stream"
    }

    companion object {
        private const val CHANNEL = "snappaper/save"
        private const val SYSTEM_CHANNEL = "snappaper/system"
        private const val SAVE_REQUEST = 0x5A17
        private const val BUFFER = 64 * 1024
    }
}

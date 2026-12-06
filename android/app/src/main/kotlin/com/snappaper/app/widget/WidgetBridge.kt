package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Talks to Dart over the "snappaper/widgets" channel.
 *
 *  - attach        Dart is listening; returns the launch action that is still waiting (or null).
 *  - take          same, without changing anything else: Dart calls it whenever the app returns to
 *                  the foreground, so a tap whose push was missed is still picked up.
 *  - sync(json)    library summary for the widgets; redraws the Library widget.
 *  - canPin        can this launcher add a widget from inside the app?
 *  - pin(kind)     ask the launcher to add the "quick", "library" or "recent" widget.
 *  - launchAction  (native -> Dart) a widget/shortcut was tapped while the app was already running.
 *
 * Delivery is at-least-once, never twice. Every tap is parked in [pending] with a sequence number;
 * it is pushed to Dart right away when Dart is attached, and removed only when Dart confirms. If the
 * push is not confirmed (no handler yet, an error) it stays parked and "attach"/"take" return it. Dart
 * ignores a sequence number it has already handled. The intent is scrubbed so a restored activity
 * cannot replay it.
 *
 * Debug: `adb logcat -s SnappaperWidgets flutter`
 */
object WidgetBridge {
    const val CHANNEL = "snappaper/widgets"

    private var channel: MethodChannel? = null
    private var appContext: Context? = null
    private var attached = false
    private var pending: Map<String, Any?>? = null
    private var seq = 0
    private const val TAG = "SnappaperWidgets"

    fun register(messenger: BinaryMessenger, context: Context) {
        appContext = context.applicationContext
        attached = false // a new engine means a new Dart side that has not attached yet
        channel = MethodChannel(messenger, CHANNEL).also { ch ->
            ch.setMethodCallHandler { call, result -> onCall(call, result) }
        }
    }

    fun detach() {
        attached = false
        channel?.setMethodCallHandler(null)
        channel = null
    }

    /** Call with every intent the activity receives (create and new-intent). */
    fun onIntent(intent: Intent?) {
        if (intent == null) return
        val name = WidgetActions.dartName(intent.action) ?: return
        seq += 1
        val action = mapOf(
            "action" to name,
            "docId" to intent.getStringExtra(WidgetActions.EXTRA_DOC_ID),
            "seq" to seq,
        )
        // Consume: the same intent must not fire again (config change, restore from recents).
        intent.action = Intent.ACTION_MAIN
        intent.removeExtra(WidgetActions.EXTRA_DOC_ID)

        pending = action // the newest tap wins; cleared only when Dart confirms
        val ch = channel
        Log.d(TAG, "tap $name seq=$seq attached=$attached")
        if (attached && ch != null) {
            ch.invokeMethod("launchAction", action, object : MethodChannel.Result {
                override fun success(result: Any?) {
                    if (pending === action) pending = null
                    Log.d(TAG, "delivered seq=${action["seq"]}")
                }

                override fun error(code: String, message: String?, details: Any?) {
                    Log.w(TAG, "push failed seq=${action["seq"]}: $code $message")
                }

                override fun notImplemented() {
                    Log.w(TAG, "push not handled by Dart yet, seq=${action["seq"]} stays queued")
                }
            })
        }
    }

    private fun takePending(): Map<String, Any?>? {
        val p = pending
        pending = null
        return p
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "attach" -> {
                    attached = true
                    result.success(takePending())
                }
                "take" -> result.success(takePending())
                "sync" -> {
                    val json = call.arguments as? String
                    val ctx = appContext
                    if (json == null || ctx == null) {
                        result.success(false)
                    } else {
                        val ok = WidgetStore(ctx).write(json)
                        if (ok) {
                            LibraryWidget.refreshAll(ctx)
                            RecentWidget.refreshAll(ctx)
                        }
                        result.success(ok)
                    }
                }
                "canPin" -> result.success(canPin())
                "pin" -> result.success(pin(call.arguments as? String))
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("widget_error", e.message ?: e.javaClass.simpleName, null)
        }
    }

    private fun canPin(): Boolean {
        val ctx = appContext ?: return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return AppWidgetManager.getInstance(ctx).isRequestPinAppWidgetSupported
    }

    private fun pin(kind: String?): Boolean {
        val ctx = appContext ?: return false
        if (!canPin()) return false
        val provider = when (kind) {
            "quick" -> QuickActionsWidget::class.java
            "library" -> LibraryWidget::class.java
            "recent" -> RecentWidget::class.java
            else -> return false
        }
        return AppWidgetManager.getInstance(ctx)
            .requestPinAppWidget(ComponentName(ctx, provider), null, null)
    }
}

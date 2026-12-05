package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Talks to Dart over the "snappaper/widgets" channel.
 *
 *  - attach        Dart is listening; returns the launch action that arrived before it was (or null).
 *  - sync(json)    library summary for the widgets; redraws the Library widget.
 *  - canPin        can this launcher add a widget from inside the app?
 *  - pin(kind)     ask the launcher to add the "quick" or "library" widget.
 *  - launchAction  (native -> Dart) a widget/shortcut was tapped while the app was already running.
 *
 * A widget tap on a cold start arrives before Dart exists, so it is parked in [pending] and handed
 * over by "attach". Each action is delivered once: [onIntent] clears the intent afterwards so a
 * restored activity cannot replay it.
 */
object WidgetBridge {
    const val CHANNEL = "snappaper/widgets"

    private var channel: MethodChannel? = null
    private var appContext: Context? = null
    private var attached = false
    private var pending: Map<String, String?>? = null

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
        val action = mapOf(
            "action" to name,
            "docId" to intent.getStringExtra(WidgetActions.EXTRA_DOC_ID),
        )
        // Consume: the same intent must not fire again (config change, restore from recents).
        intent.action = Intent.ACTION_MAIN
        intent.removeExtra(WidgetActions.EXTRA_DOC_ID)

        val ch = channel
        if (attached && ch != null) {
            ch.invokeMethod("launchAction", action)
        } else {
            pending = action // the newest tap wins
        }
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "attach" -> {
                    attached = true
                    val p = pending
                    pending = null
                    result.success(p)
                }
                "sync" -> {
                    val json = call.arguments as? String
                    val ctx = appContext
                    if (json == null || ctx == null) {
                        result.success(false)
                    } else {
                        val ok = WidgetStore(ctx).write(json)
                        if (ok) LibraryWidget.refreshAll(ctx)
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
            else -> return false
        }
        return AppWidgetManager.getInstance(ctx)
            .requestPinAppWidget(ComponentName(ctx, provider), null, null)
    }
}

package com.snappaper.app.widget

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import com.snappaper.app.MainActivity

/**
 * The one-tap actions a widget or launcher shortcut can ask the app for.
 *
 * Each action is a plain intent action on [MainActivity]. The Dart name is the lower-case
 * suffix ("IMPORT_FILE" -> "import_file"); keep it in step with LaunchActionKind in Dart.
 */
object WidgetActions {
    private const val PREFIX = "com.snappaper.app.action."

    const val SCAN = PREFIX + "SCAN"
    const val IMPORT_FILE = PREFIX + "IMPORT_FILE"
    const val GALLERY = PREFIX + "GALLERY"
    const val ID_CARD = PREFIX + "ID_CARD"
    const val SEARCH = PREFIX + "SEARCH"
    const val FAVORITES = PREFIX + "FAVORITES"
    const val OPEN_DOCUMENT = PREFIX + "OPEN_DOCUMENT"
    const val LIBRARY = PREFIX + "LIBRARY"

    const val EXTRA_DOC_ID = "com.snappaper.app.extra.DOC_ID"

    private val known = setOf(
        SCAN, IMPORT_FILE, GALLERY, ID_CARD, SEARCH, FAVORITES, OPEN_DOCUMENT, LIBRARY,
    )

    /** The name Dart understands, or null when [action] is not one of ours. */
    fun dartName(action: String?): String? =
        if (action != null && action in known) action.removePrefix(PREFIX).lowercase() else null

    /**
     * A PendingIntent that opens the app with [action].
     *
     * PendingIntents are matched on action/data/class/request code, NOT on extras. Rows that open
     * different documents would otherwise collapse into one PendingIntent (every row opening the
     * same document), so each row passes its own [slot] as the request code. Extras are refreshed
     * on every redraw (FLAG_UPDATE_CURRENT).
     *
     * No data URI on purpose: Flutter treats an intent's data as a deep link and would push it into
     * the navigator as a route.
     *
     * CLEAR_TOP + SINGLE_TOP: if a system picker or share sheet is open on top of the app, close it
     * and deliver the tap to the one running MainActivity instead of starting a second one.
     */
    fun pendingIntent(
        context: Context,
        action: String,
        docId: String? = null,
        slot: Int = 0,
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            this.action = action
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (docId != null) putExtra(EXTRA_DOC_ID, docId)
        }
        return PendingIntent.getActivity(
            context,
            slot,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}

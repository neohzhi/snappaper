package com.snappaper.app.widget

import android.app.PendingIntent
import android.content.Context
import android.net.Uri
import com.snappaper.app.MainActivity
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * The one-tap actions a widget or launcher shortcut can ask the app for.
 *
 * A tap opens the app with a URI: snappaper://widget/<action>?homeWidget=1[&id=<document id>].
 * The home_widget plugin builds the PendingIntent (including the Android 14/15 background-launch
 * options) and hands the URI to Dart (HomeWidget.widgetClicked / initiallyLaunchedFromHomeWidget).
 * The action names match LaunchActionKind in Dart and the iOS widget links.
 *
 * The same URI shape is used by shortcuts.xml, which needs the literal action
 * "es.antonborri.home_widget.action.LAUNCH".
 */
object WidgetActions {
    const val SCAN = "scan"
    const val IMPORT_FILE = "import_file"
    const val GALLERY = "gallery"
    const val ID_CARD = "id_card"
    const val SEARCH = "search"
    const val FAVORITES = "favorites"
    const val OPEN_DOCUMENT = "open_document"
    const val LIBRARY = "library"

    fun uri(action: String, docId: String? = null): Uri {
        val b = Uri.Builder()
            .scheme("snappaper")
            .authority("widget")
            .appendPath(action)
            .appendQueryParameter("homeWidget", "1")
        if (docId != null) b.appendQueryParameter("id", docId)
        return b.build()
    }

    /** A different URI (a different document id) is a different PendingIntent, so rows never mix. */
    fun pendingIntent(context: Context, action: String, docId: String? = null): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri(action, docId))
}

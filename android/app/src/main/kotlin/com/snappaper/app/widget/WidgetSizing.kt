package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.os.Bundle

/**
 * The widget's size in dp as the launcher reports it.
 *
 * In PORTRAIT the widget is MIN_WIDTH wide and MAX_HEIGHT tall; in LANDSCAPE it is MAX_WIDTH wide
 * and MIN_HEIGHT tall. (Reading MIN_HEIGHT in portrait gives the landscape height: too short, so
 * content that fits gets dropped.) 0 means the launcher did not say, and the caller uses a default.
 */
object WidgetSizing {
    data class Size(val widthDp: Float, val heightDp: Float)

    fun read(context: Context, options: Bundle?): Size {
        if (options == null) return Size(0f, 0f)
        val landscape =
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        val w = options.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH
            else AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH,
            0,
        )
        val h = options.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT
            else AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT,
            0,
        )
        return Size(w.toFloat(), h.toFloat())
    }
}

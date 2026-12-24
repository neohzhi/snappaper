package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.widget.RemoteViews

/**
 * The widget's size in dp as the launcher reports it.
 *
 * In PORTRAIT the widget is MIN_WIDTH wide and MAX_HEIGHT tall; in LANDSCAPE it is MAX_WIDTH wide
 * and MIN_HEIGHT tall. (Reading MIN_HEIGHT in portrait gives the landscape height: too short, so
 * content that fits gets dropped.) 0 means the launcher did not say, and the caller uses a default.
 */
object WidgetSizing {
    private const val MAX_RESPONSIVE_SIZES = 16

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

    /**
     * Exact sizes reported by Android 12+ (API 31+) launchers via OPTION_APPWIDGET_SIZES.
     * Filtered to sensible minimums (>= 40dp), deduplicated, and capped at 16 entries.
     */
    @Suppress("DEPRECATION")
    fun readReportedSizes(options: Bundle?): List<Size> {
        if (options == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return emptyList()
        val sizes: ArrayList<SizeF>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES, SizeF::class.java)
        } else {
            options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES)
        }
        return sizes
            ?.mapNotNull { s ->
                if (s.width >= 40f && s.height >= 40f) Size(s.width, s.height) else null
            }
            ?.distinct()
            ?.take(MAX_RESPONSIVE_SIZES)
            .orEmpty()
    }

    /**
     * Builds a responsive RemoteViews map from exact OPTION_APPWIDGET_SIZES on Android 12+ so
     * rotations, folds, and split-screen changes switch instantaneously without waiting for a
     * broadcast and without risking a fixed-lattice mismatch. Falls back to a single RemoteViews
     * for [read] when unavailable or on API < 31.
     */
    fun buildResponsive(
        context: Context,
        options: Bundle?,
        make: (Size) -> RemoteViews,
    ): RemoteViews {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val reported = readReportedSizes(options)
            if (reported.isNotEmpty()) {
                val map = LinkedHashMap<SizeF, RemoteViews>(reported.size)
                for (size in reported) {
                    map[SizeF(size.widthDp, size.heightDp)] = make(size)
                }
                return RemoteViews(map)
            }
        }
        return make(read(context, options))
    }
}

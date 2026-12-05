package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.widget.RemoteViews
import com.snappaper.app.R

/**
 * Quick scan bar: Scan / Import / ID card / To PDF. Needs no data, so it never goes stale and
 * never shows anything private. 2 cells wide gets the compact two-button layout.
 */
class QuickActionsWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        newOptions: Bundle,
    ) {
        render(context, manager, id)
    }

    companion object {
        /** Below this width (dp) the four-button bar would be cramped. */
        private const val COMPACT_BELOW_DP = 220

        fun render(context: Context, manager: AppWidgetManager, id: Int) {
            try {
                val minWidth = manager.getAppWidgetOptions(id)
                    .getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
                val compact = minWidth in 1 until COMPACT_BELOW_DP
                val views = RemoteViews(
                    context.packageName,
                    if (compact) R.layout.widget_quick_compact else R.layout.widget_quick_full,
                )
                views.setOnClickPendingIntent(
                    R.id.tile_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
                )
                views.setOnClickPendingIntent(
                    R.id.tile_import, WidgetActions.pendingIntent(context, WidgetActions.IMPORT_FILE),
                )
                if (!compact) {
                    views.setOnClickPendingIntent(
                        R.id.tile_id, WidgetActions.pendingIntent(context, WidgetActions.ID_CARD),
                    )
                    views.setOnClickPendingIntent(
                        R.id.tile_pdf, WidgetActions.pendingIntent(context, WidgetActions.GALLERY),
                    )
                }
                manager.updateAppWidget(id, views)
            } catch (_: Exception) {
                // A widget that fails to draw must never take the app process down with it.
            }
        }
    }
}

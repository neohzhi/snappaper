package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.widget.RemoteViews
import com.snappaper.app.R

/**
 * Quick scan bar: Scan / Import / ID card / To PDF. Needs no data, so it never goes stale and never
 * shows anything private. Three layouts, chosen from the real size (see [QuickPlan]):
 *  - wide and short (about 4x1): four buttons in a row
 *  - wide and tall (about 4x2 and up): 2x2 grid, tiles stretch to fill the height
 *  - narrow: Scan + Import, tiles stretch
 */
class QuickActionsWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id, manager.getAppWidgetOptions(id))
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        newOptions: Bundle,
    ) {
        render(context, manager, id, newOptions)
    }

    companion object {
        fun render(context: Context, manager: AppWidgetManager, id: Int, options: Bundle?) {
            try {
                val views = WidgetSizing.buildResponsive(context, options) { size ->
                    build(context, size)
                }
                manager.updateAppWidget(id, views)
            } catch (_: Exception) {
                // A widget that fails to draw must never take the app process down with it.
            }
        }

        private fun build(context: Context, size: WidgetSizing.Size): RemoteViews {
            val layout = QuickPlan.layout(size.widthDp, size.heightDp)
            val views = RemoteViews(
                context.packageName,
                when (layout) {
                    QuickPlan.Layout.ROW4 -> R.layout.widget_quick_full
                    QuickPlan.Layout.GRID -> R.layout.widget_quick_grid
                    QuickPlan.Layout.COMPACT -> R.layout.widget_quick_compact
                },
            )
            views.setOnClickPendingIntent(
                R.id.tile_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
            )
            views.setOnClickPendingIntent(
                R.id.tile_import, WidgetActions.pendingIntent(context, WidgetActions.IMPORT_FILE),
            )
            if (layout != QuickPlan.Layout.COMPACT) {
                views.setOnClickPendingIntent(
                    R.id.tile_id, WidgetActions.pendingIntent(context, WidgetActions.ID_CARD),
                )
                views.setOnClickPendingIntent(
                    R.id.tile_pdf, WidgetActions.pendingIntent(context, WidgetActions.GALLERY),
                )
            }
            return views
        }
    }
}

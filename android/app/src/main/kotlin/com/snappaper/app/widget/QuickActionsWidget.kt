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
                val snap = WidgetStore(context).read()
                val lctx = context.localizedForWidget(snap.localeTag)
                val views = WidgetSizing.buildResponsive(context, options) { size ->
                    build(context, lctx, size)
                }
                manager.updateAppWidget(id, views)
            } catch (_: Exception) {
                // A widget that fails to draw must never take the app process down with it.
            }
        }

        private fun build(context: Context, lctx: Context, size: WidgetSizing.Size): RemoteViews {
            val layout = QuickPlan.layout(size.widthDp, size.heightDp)
            val views = RemoteViews(
                context.packageName,
                when (layout) {
                    QuickPlan.Layout.ROW4 -> R.layout.widget_quick_full
                    QuickPlan.Layout.GRID -> R.layout.widget_quick_grid
                    QuickPlan.Layout.COMPACT -> R.layout.widget_quick_compact
                },
            )
            views.setTextViewText(R.id.tile_scan_label, lctx.getString(R.string.sp_widget_scan))
            views.setContentDescription(R.id.tile_scan, lctx.getString(R.string.sp_widget_scan_cd))
            views.setTextViewText(R.id.tile_import_label, lctx.getString(R.string.sp_widget_import))
            views.setContentDescription(R.id.tile_import, lctx.getString(R.string.sp_widget_import_cd))
            views.setOnClickPendingIntent(
                R.id.tile_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
            )
            views.setOnClickPendingIntent(
                R.id.tile_import, WidgetActions.pendingIntent(context, WidgetActions.IMPORT_FILE),
            )
            if (layout != QuickPlan.Layout.COMPACT) {
                views.setTextViewText(R.id.tile_id_label, lctx.getString(R.string.sp_widget_id))
                views.setContentDescription(R.id.tile_id, lctx.getString(R.string.sp_widget_id_cd))
                views.setTextViewText(R.id.tile_pdf_label, lctx.getString(R.string.sp_widget_pdf))
                views.setContentDescription(R.id.tile_pdf, lctx.getString(R.string.sp_widget_pdf_cd))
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

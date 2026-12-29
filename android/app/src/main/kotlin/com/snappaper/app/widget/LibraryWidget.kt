package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.widget.RemoteViews
import com.snappaper.app.R

/**
 * Library widget. What it shows is decided by [LibraryPlan] from the real size:
 *
 *  - short (about 4x1): one row. Title, one summary line ("42 documents · 5 starred", ellipsized,
 *    never clipped), Search and Scan buttons.
 *  - 2+ rows: header, then counters that fill the height, plus a row of Import / ID card / To PDF
 *    when there is room. Empty library: a "Scan your first page" button.
 *
 * Never shows a document title. (Titles live in the separate Recent scans widget.)
 */
class LibraryWidget : AppWidgetProvider() {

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
                    build(context, lctx, snap, size)
                }
                manager.updateAppWidget(id, views)
            } catch (_: Exception) {
                // Never let a drawing problem crash the app process.
            }
        }

        private fun build(
            context: Context,
            lctx: Context,
            snap: WidgetStore.Snapshot,
            size: WidgetSizing.Size,
        ): RemoteViews {
            val res = lctx.resources
            val plan = LibraryPlan.plan(
                widthDp = size.widthDp,
                heightDp = size.heightDp,
                fontScale = context.resources.configuration.fontScale,
                total = snap.total,
            )
            val card = plan.mode == LibraryPlan.Mode.CARD
            val views = RemoteViews(
                context.packageName,
                if (card) R.layout.widget_library_card else R.layout.widget_library_row,
            )

            views.setContentDescription(R.id.btn_scan, lctx.getString(R.string.sp_widget_scan_cd))
            views.setOnClickPendingIntent(
                R.id.sp_root, WidgetActions.pendingIntent(context, WidgetActions.LIBRARY),
            )
            views.setOnClickPendingIntent(
                R.id.btn_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
            )
            views.setVisible(R.id.btn_search, plan.showSearch)
            if (plan.showSearch) {
                views.setContentDescription(
                    R.id.btn_search, lctx.getString(R.string.sp_widget_search_cd),
                )
                views.setOnClickPendingIntent(
                    R.id.btn_search, WidgetActions.pendingIntent(context, WidgetActions.SEARCH),
                )
            }

            if (!card) {
                // One summary line that ellipsizes instead of being clipped by a box.
                views.setTextViewText(R.id.subtitle, summaryLine(lctx, snap))
                return views
            }

            views.setTextViewText(R.id.subtitle, lastScanLine(lctx, snap))

            // Every block that depends on the size is set in both directions (see setVisible).
            views.setVisible(R.id.empty_row, plan.body == LibraryPlan.Body.EMPTY)
            views.setVisible(R.id.stats, plan.body == LibraryPlan.Body.STATS)
            views.setVisible(R.id.actions, plan.showActions)
            views.setVisible(R.id.act_id, plan.showActions && plan.actionCount >= 3)

            when (plan.body) {
                LibraryPlan.Body.EMPTY -> {
                    views.setTextViewText(R.id.empty_title, lctx.getString(R.string.sp_widget_empty_title))
                    views.setTextViewText(R.id.empty_meta, lctx.getString(R.string.sp_widget_empty_meta))
                    views.setOnClickPendingIntent(
                        R.id.empty_row, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
                    )
                }
                LibraryPlan.Body.STATS -> {
                    views.setTextViewText(R.id.stat_docs_value, snap.total.toString())
                    views.setTextViewText(
                        R.id.stat_docs_label,
                        res.getQuantityString(R.plurals.sp_widget_documents, snap.total),
                    )
                    views.setTextViewText(R.id.stat_fav_value, snap.favorites.toString())
                    views.setTextViewText(
                        R.id.stat_fav_label, lctx.getString(R.string.sp_widget_starred),
                    )
                    views.setOnClickPendingIntent(
                        R.id.stat_docs, WidgetActions.pendingIntent(context, WidgetActions.LIBRARY),
                    )
                    views.setOnClickPendingIntent(
                        R.id.stat_fav, WidgetActions.pendingIntent(context, WidgetActions.FAVORITES),
                    )
                }
                LibraryPlan.Body.NONE -> Unit
            }

            if (plan.showActions) {
                views.setTextViewText(R.id.act_import_label, lctx.getString(R.string.sp_widget_import))
                views.setContentDescription(R.id.act_import, lctx.getString(R.string.sp_widget_import_cd))
                views.setTextViewText(R.id.act_pdf_label, lctx.getString(R.string.sp_widget_pdf))
                views.setContentDescription(R.id.act_pdf, lctx.getString(R.string.sp_widget_pdf_cd))
                views.setOnClickPendingIntent(
                    R.id.act_import, WidgetActions.pendingIntent(context, WidgetActions.IMPORT_FILE),
                )
                views.setOnClickPendingIntent(
                    R.id.act_pdf, WidgetActions.pendingIntent(context, WidgetActions.GALLERY),
                )
                if (plan.actionCount >= 3) {
                    views.setTextViewText(R.id.act_id_label, lctx.getString(R.string.sp_widget_id))
                    views.setContentDescription(R.id.act_id, lctx.getString(R.string.sp_widget_id_cd))
                    views.setOnClickPendingIntent(
                        R.id.act_id, WidgetActions.pendingIntent(context, WidgetActions.ID_CARD),
                    )
                }
            }
            return views
        }

        /** "42 documents · 5 starred", "42 documents", or the empty prompt. */
        private fun summaryLine(lctx: Context, snap: WidgetStore.Snapshot): String {
            if (snap.total == 0) return lctx.getString(R.string.sp_widget_empty_subtitle)
            val docs = lctx.resources.getQuantityString(
                R.plurals.sp_widget_documents_count, snap.total, snap.total,
            )
            return if (snap.favorites > 0) {
                lctx.getString(R.string.sp_widget_stats_line, docs, snap.favorites)
            } else {
                docs
            }
        }
    }
}

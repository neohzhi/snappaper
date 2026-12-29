package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.widget.RemoteViews
import com.snappaper.app.R

/**
 * Recent scans: the latest documents, tap one to open it. This is the only widget that ever shows
 * a document title, so it is a separate widget the person chooses to add.
 *
 *  - short (about 4x1): the latest scan as one tile + a Scan button
 *  - 2+ rows: header with Scan, then as many recent documents as the height fits (see [RecentPlan])
 */
class RecentWidget : AppWidgetProvider() {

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

    /** The last Recent scans widget is gone: no titles are kept for it. */
    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        try {
            WidgetStore(context).withholdRecent()
        } catch (_: Exception) {
            // Best effort; Dart also stops sending titles the next time the app opens.
        }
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
            val plan = RecentPlan.plan(
                heightDp = size.heightDp,
                fontScale = context.resources.configuration.fontScale,
                recentCount = snap.recent.size,
            )
            val card = plan.mode == RecentPlan.Mode.CARD
            // Titles withheld while scans exist: say so and open the app, which sends them. This
            // is not "nothing scanned yet", so it must not offer the camera.
            val withheld = !snap.recentShared && snap.total > 0
            val promptTitle =
                if (withheld) R.string.sp_widget_withheld_title else R.string.sp_widget_empty_title
            val promptMeta =
                if (withheld) R.string.sp_widget_withheld_meta else R.string.sp_widget_empty_meta
            val promptAction = if (withheld) WidgetActions.LIBRARY else WidgetActions.SCAN
            val views = RemoteViews(
                context.packageName,
                if (card) R.layout.widget_recent_card else R.layout.widget_recent_row,
            )
            views.setContentDescription(R.id.btn_scan, lctx.getString(R.string.sp_widget_scan_cd))
            views.setOnClickPendingIntent(
                R.id.sp_root, WidgetActions.pendingIntent(context, WidgetActions.LIBRARY),
            )
            views.setOnClickPendingIntent(
                R.id.btn_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
            )

            if (!card) {
                // One tile: the latest scan, or the prompt that explains what to do.
                views.setVisible(R.id.row_1, true)
                if (snap.recent.isNotEmpty()) {
                    bindDoc(
                        context, lctx, views, R.id.row_1, R.id.row_1_title, R.id.row_1_meta,
                        snap.recent[0],
                    )
                } else {
                    bindPrompt(
                        context, lctx, views, R.id.row_1, R.id.row_1_title, R.id.row_1_meta,
                        promptTitle, promptMeta, promptAction,
                    )
                }
                return views
            }

            views.setTextViewText(R.id.title, lctx.getString(R.string.sp_widget_recent_label))
            views.setTextViewText(R.id.subtitle, lastScanLine(lctx, snap))
            // Both blocks are set in both directions (see setVisible), and the list is emptied
            // before it is refilled because a re-applied update would otherwise add to the old rows.
            views.removeAllViews(R.id.rows)
            views.setVisible(R.id.rows, plan.rows > 0)
            views.setVisible(R.id.msg_row, plan.rows == 0)
            if (plan.rows > 0) {
                for (doc in snap.recent.take(plan.rows)) {
                    val item = RemoteViews(context.packageName, R.layout.widget_recent_item)
                    bindDoc(context, lctx, item, R.id.item, R.id.item_title, R.id.item_meta, doc)
                    views.addView(R.id.rows, item)
                }
                // Empty positions keep every row at the height of a full list.
                repeat(plan.slots - plan.rows) {
                    views.addView(
                        R.id.rows, RemoteViews(context.packageName, R.layout.widget_recent_spacer),
                    )
                }
            } else {
                bindPrompt(
                    context, lctx, views, R.id.msg_row, R.id.msg_title, R.id.msg_meta,
                    promptTitle, promptMeta, promptAction,
                )
            }
            return views
        }

        private fun bindDoc(
            context: Context,
            lctx: Context,
            views: RemoteViews,
            tileId: Int,
            titleId: Int,
            metaId: Int,
            doc: WidgetStore.Recent,
        ) {
            val meta = lctx.getString(
                R.string.sp_widget_row_meta,
                lctx.resources.getQuantityString(R.plurals.sp_widget_pages, doc.pages, doc.pages),
                dayLabel(lctx, doc.updatedAt),
            )
            views.setTextViewText(
                titleId,
                doc.title.ifBlank { lctx.getString(R.string.sp_widget_untitled) },
            )
            views.setTextViewText(metaId, meta)
            views.setOnClickPendingIntent(
                tileId,
                WidgetActions.pendingIntent(context, WidgetActions.OPEN_DOCUMENT, doc.id),
            )
        }

        private fun bindPrompt(
            context: Context,
            lctx: Context,
            views: RemoteViews,
            tileId: Int,
            titleId: Int,
            metaId: Int,
            titleRes: Int,
            metaRes: Int,
            action: String,
        ) {
            views.setTextViewText(titleId, lctx.getString(titleRes))
            views.setTextViewText(metaId, lctx.getString(metaRes))
            views.setOnClickPendingIntent(tileId, WidgetActions.pendingIntent(context, action))
        }
    }
}

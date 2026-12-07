package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews
import com.snappaper.app.R
import java.util.Calendar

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

    companion object {
        fun render(context: Context, manager: AppWidgetManager, id: Int, options: Bundle?) {
            try {
                manager.updateAppWidget(id, build(context, options))
            } catch (_: Exception) {
                // Never let a drawing problem crash the app process.
            }
        }

        private fun build(context: Context, options: Bundle?): RemoteViews {
            val snap = WidgetStore(context).read()
            val size = WidgetSizing.read(context, options)
            val plan = RecentPlan.plan(
                heightDp = size.heightDp,
                fontScale = context.resources.configuration.fontScale,
                recentCount = snap.recent.size,
            )
            val card = plan.mode == RecentPlan.Mode.CARD
            val views = RemoteViews(
                context.packageName,
                if (card) R.layout.widget_recent_card else R.layout.widget_recent_row,
            )
            views.setOnClickPendingIntent(
                R.id.sp_root, WidgetActions.pendingIntent(context, WidgetActions.LIBRARY),
            )
            views.setOnClickPendingIntent(
                R.id.btn_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
            )

            if (!card) {
                // One tile: the latest scan, or the prompt that explains what to do.
                views.setViewVisibility(R.id.row_1, View.VISIBLE)
                if (snap.recent.isNotEmpty()) {
                    bindDoc(
                        context, views, R.id.row_1, R.id.row_1_title, R.id.row_1_meta,
                        snap.recent[0],
                    )
                } else {
                    bindPrompt(
                        context, views, R.id.row_1, R.id.row_1_title, R.id.row_1_meta,
                        R.string.sp_widget_empty_title, R.string.sp_widget_empty_meta,
                        WidgetActions.SCAN,
                    )
                }
                return views
            }

            views.setTextViewText(R.id.title, context.getString(R.string.sp_widget_recent_label))
            views.setTextViewText(
                R.id.subtitle,
                if (snap.total == 0) context.getString(R.string.sp_widget_empty_subtitle)
                else snap.lastScanAt?.let {
                    context.getString(R.string.sp_widget_last_scan, dayLabel(context, it))
                } ?: "",
            )
            // The launcher may re-apply this over the widget it already shows, so every block is
            // set explicitly (visibility) and the list is emptied before it is refilled.
            views.removeAllViews(R.id.rows)
            if (plan.rows > 0) {
                views.setViewVisibility(R.id.rows, View.VISIBLE)
                views.setViewVisibility(R.id.msg_row, View.GONE)
                for (doc in snap.recent.take(plan.rows)) {
                    val item = RemoteViews(context.packageName, R.layout.widget_recent_item)
                    bindDoc(context, item, R.id.item, R.id.item_title, R.id.item_meta, doc)
                    views.addView(R.id.rows, item)
                }
                // Empty positions keep every row at the height of a full list.
                repeat(plan.slots - plan.rows) {
                    views.addView(
                        R.id.rows, RemoteViews(context.packageName, R.layout.widget_recent_spacer),
                    )
                }
            } else {
                views.setViewVisibility(R.id.rows, View.GONE)
                views.setViewVisibility(R.id.msg_row, View.VISIBLE)
                bindPrompt(
                    context, views, R.id.msg_row, R.id.msg_title, R.id.msg_meta,
                    R.string.sp_widget_empty_title, R.string.sp_widget_empty_meta,
                    WidgetActions.SCAN,
                )
            }
            return views
        }

        private fun bindDoc(
            context: Context,
            views: RemoteViews,
            tileId: Int,
            titleId: Int,
            metaId: Int,
            doc: WidgetStore.Recent,
        ) {
            val meta = context.getString(
                R.string.sp_widget_row_meta,
                context.resources.getQuantityString(R.plurals.sp_widget_pages, doc.pages, doc.pages),
                dayLabel(context, doc.updatedAt),
            )
            views.setTextViewText(
                titleId,
                doc.title.ifBlank { context.getString(R.string.sp_widget_app_name) },
            )
            views.setTextViewText(metaId, meta)
            views.setOnClickPendingIntent(
                tileId,
                WidgetActions.pendingIntent(context, WidgetActions.OPEN_DOCUMENT, doc.id),
            )
        }

        private fun bindPrompt(
            context: Context,
            views: RemoteViews,
            tileId: Int,
            titleId: Int,
            metaId: Int,
            titleRes: Int,
            metaRes: Int,
            action: String,
        ) {
            views.setTextViewText(titleId, context.getString(titleRes))
            views.setTextViewText(metaId, context.getString(metaRes))
            views.setOnClickPendingIntent(tileId, WidgetActions.pendingIntent(context, action))
        }

        /** "Today", "Yesterday", otherwise a short local date such as "5 Dec". */
        private fun dayLabel(context: Context, millis: Long): String {
            val now = Calendar.getInstance()
            val then = Calendar.getInstance().apply { timeInMillis = millis }
            fun dayOf(c: Calendar) = c.get(Calendar.YEAR) * 1000 + c.get(Calendar.DAY_OF_YEAR)
            val today = dayOf(now)
            val day = dayOf(then)
            if (day == today) return context.getString(R.string.sp_widget_today)
            now.add(Calendar.DAY_OF_YEAR, -1)
            if (day == dayOf(now)) return context.getString(R.string.sp_widget_yesterday)
            val flags = DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_ABBREV_MONTH or
                (if (then.get(Calendar.YEAR) != Calendar.getInstance().get(Calendar.YEAR))
                    DateUtils.FORMAT_SHOW_YEAR else DateUtils.FORMAT_NO_YEAR)
            return DateUtils.formatDateTime(context, millis, flags)
        }
    }
}

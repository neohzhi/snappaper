package com.snappaper.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Bundle
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews
import com.snappaper.app.R
import java.util.Calendar

/**
 * Library widget: header with Scan and Search buttons, then whatever fits below it.
 *
 *  - Library empty: one "Scan your first page" row.
 *  - "Show recent documents" off (default): two counters, no titles.
 *  - "Show recent documents" on: up to three latest documents, each opens that document.
 *
 * How many rows fit is worked out from the widget's real height and the system font scale, so
 * nothing is clipped on small grids or with large text.
 */
class LibraryWidget : AppWidgetProvider() {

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
        private const val HEADER_DP = 66f // padding + header + gap above the body
        private const val ROW_DP = 48f // one row incl. its gap

        private val rowIds = intArrayOf(R.id.row_1, R.id.row_2, R.id.row_3)
        private val rowTitleIds = intArrayOf(R.id.row_1_title, R.id.row_2_title, R.id.row_3_title)
        private val rowMetaIds = intArrayOf(R.id.row_1_meta, R.id.row_2_meta, R.id.row_3_meta)

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            for (id in manager.getAppWidgetIds(ComponentName(context, LibraryWidget::class.java))) {
                render(context, manager, id)
            }
        }

        fun render(context: Context, manager: AppWidgetManager, id: Int) {
            try {
                manager.updateAppWidget(id, build(context, manager, id))
            } catch (_: Exception) {
                // Never let a drawing problem crash the app process.
            }
        }

        private fun build(context: Context, manager: AppWidgetManager, id: Int): RemoteViews {
            val snap = WidgetStore(context).read()
            val res = context.resources
            val views = RemoteViews(context.packageName, R.layout.widget_recent)

            // How many body rows fit?
            val minHeightDp = manager.getAppWidgetOptions(id)
                .getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
            val fontScale = res.configuration.fontScale.coerceAtLeast(1f)
            val fit = if (minHeightDp <= 0) 2
            else ((minHeightDp - HEADER_DP) / (ROW_DP * fontScale)).toInt().coerceIn(0, 3)

            // Always-on taps.
            views.setOnClickPendingIntent(
                R.id.sp_root, WidgetActions.pendingIntent(context, WidgetActions.LIBRARY),
            )
            views.setOnClickPendingIntent(
                R.id.btn_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
            )
            views.setOnClickPendingIntent(
                R.id.btn_search, WidgetActions.pendingIntent(context, WidgetActions.SEARCH),
            )

            views.setViewVisibility(R.id.stats, View.GONE)
            for (rid in rowIds) views.setViewVisibility(rid, View.GONE)

            if (snap.total == 0) {
                views.setTextViewText(R.id.subtitle, context.getString(R.string.sp_widget_empty_subtitle))
                if (fit >= 1) {
                    showRow(
                        views, 0,
                        context.getString(R.string.sp_widget_empty_title),
                        context.getString(R.string.sp_widget_empty_meta),
                        WidgetActions.pendingIntent(context, WidgetActions.SCAN),
                    )
                }
                return views
            }

            views.setTextViewText(
                R.id.subtitle,
                snap.lastScanAt?.let {
                    context.getString(R.string.sp_widget_last_scan, dayLabel(context, it))
                } ?: "",
            )
            if (fit < 1) return views

            if (snap.showRecent && snap.recent.isNotEmpty()) {
                for ((i, doc) in snap.recent.take(fit).withIndex()) {
                    val meta = context.getString(
                        R.string.sp_widget_row_meta,
                        res.getQuantityString(R.plurals.sp_widget_pages, doc.pages, doc.pages),
                        dayLabel(context, doc.updatedAt),
                    )
                    showRow(
                        views, i,
                        doc.title.ifBlank { context.getString(R.string.sp_widget_app_name) },
                        meta,
                        WidgetActions.pendingIntent(
                            context, WidgetActions.OPEN_DOCUMENT, doc.id, slot = i + 1,
                        ),
                    )
                }
            } else {
                views.setViewVisibility(R.id.stats, View.VISIBLE)
                views.setTextViewText(R.id.stat_docs_value, snap.total.toString())
                views.setTextViewText(
                    R.id.stat_docs_label,
                    res.getQuantityString(R.plurals.sp_widget_documents, snap.total),
                )
                views.setTextViewText(R.id.stat_fav_value, snap.favorites.toString())
                views.setTextViewText(
                    R.id.stat_fav_label, context.getString(R.string.sp_widget_starred),
                )
                views.setOnClickPendingIntent(
                    R.id.stat_docs, WidgetActions.pendingIntent(context, WidgetActions.LIBRARY),
                )
                views.setOnClickPendingIntent(
                    R.id.stat_fav, WidgetActions.pendingIntent(context, WidgetActions.FAVORITES),
                )
            }
            return views
        }

        private fun showRow(
            views: RemoteViews,
            index: Int,
            title: String,
            meta: String,
            tap: android.app.PendingIntent,
        ) {
            views.setViewVisibility(rowIds[index], View.VISIBLE)
            views.setTextViewText(rowTitleIds[index], title)
            views.setTextViewText(rowMetaIds[index], meta)
            views.setOnClickPendingIntent(rowIds[index], tap)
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

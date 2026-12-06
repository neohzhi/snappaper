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
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            for (id in manager.getAppWidgetIds(ComponentName(context, LibraryWidget::class.java))) {
                render(context, manager, id, manager.getAppWidgetOptions(id))
            }
        }

        fun render(context: Context, manager: AppWidgetManager, id: Int, options: Bundle?) {
            try {
                manager.updateAppWidget(id, build(context, options))
            } catch (_: Exception) {
                // Never let a drawing problem crash the app process.
            }
        }

        private fun build(context: Context, options: Bundle?): RemoteViews {
            val snap = WidgetStore(context).read()
            val res = context.resources
            val size = WidgetSizing.read(context, options)
            val plan = LibraryPlan.plan(
                widthDp = size.widthDp,
                heightDp = size.heightDp,
                fontScale = res.configuration.fontScale,
                total = snap.total,
            )
            val card = plan.mode == LibraryPlan.Mode.CARD
            val views = RemoteViews(
                context.packageName,
                if (card) R.layout.widget_library_card else R.layout.widget_library_row,
            )

            views.setOnClickPendingIntent(
                R.id.sp_root, WidgetActions.pendingIntent(context, WidgetActions.LIBRARY),
            )
            views.setOnClickPendingIntent(
                R.id.btn_scan, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
            )
            views.setViewVisibility(R.id.btn_search, if (plan.showSearch) View.VISIBLE else View.GONE)
            if (plan.showSearch) {
                views.setOnClickPendingIntent(
                    R.id.btn_search, WidgetActions.pendingIntent(context, WidgetActions.SEARCH),
                )
            }

            if (!card) {
                // One summary line that ellipsizes instead of being clipped by a box.
                views.setTextViewText(R.id.subtitle, summaryLine(context, snap))
                return views
            }

            views.setTextViewText(
                R.id.subtitle,
                if (snap.total == 0) context.getString(R.string.sp_widget_empty_subtitle)
                else snap.lastScanAt?.let {
                    context.getString(R.string.sp_widget_last_scan, dayLabel(context, it))
                } ?: "",
            )

            when (plan.body) {
                LibraryPlan.Body.EMPTY -> {
                    views.setViewVisibility(R.id.empty_row, View.VISIBLE)
                    views.setOnClickPendingIntent(
                        R.id.empty_row, WidgetActions.pendingIntent(context, WidgetActions.SCAN),
                    )
                }
                LibraryPlan.Body.STATS -> {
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
                LibraryPlan.Body.NONE -> Unit
            }

            if (plan.showActions) {
                views.setViewVisibility(R.id.actions, View.VISIBLE)
                views.setOnClickPendingIntent(
                    R.id.act_import, WidgetActions.pendingIntent(context, WidgetActions.IMPORT_FILE),
                )
                views.setOnClickPendingIntent(
                    R.id.act_pdf, WidgetActions.pendingIntent(context, WidgetActions.GALLERY),
                )
                if (plan.actionCount >= 3) {
                    views.setOnClickPendingIntent(
                        R.id.act_id, WidgetActions.pendingIntent(context, WidgetActions.ID_CARD),
                    )
                } else {
                    views.setViewVisibility(R.id.act_id, View.GONE)
                }
            }
            return views
        }

        /** "42 documents · 5 starred", "42 documents", or the empty prompt. */
        private fun summaryLine(context: Context, snap: WidgetStore.Snapshot): String {
            if (snap.total == 0) return context.getString(R.string.sp_widget_empty_subtitle)
            val docs = context.resources.getQuantityString(
                R.plurals.sp_widget_documents_count, snap.total, snap.total,
            )
            return if (snap.favorites > 0) {
                context.getString(R.string.sp_widget_stats_line, docs, snap.favorites)
            } else {
                docs
            }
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

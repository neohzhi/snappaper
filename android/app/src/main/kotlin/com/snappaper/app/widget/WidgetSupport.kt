package com.snappaper.app.widget

import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.os.LocaleList
import android.text.format.DateFormat
import android.view.View
import android.widget.RemoteViews
import com.snappaper.app.R
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

private val SUPPORTED_WIDGET_LOCALES = setOf("en", "ms", "ta", "zh-Hans", "zh-Hant")

/** Pure so it can be unit-tested: maps a canonical BCP-47 tag to a Locale, or null for System Default. */
internal fun resolveWidgetLocale(localeTag: String?): Locale? {
    val trimmed = localeTag?.trim() ?: return null
    if (trimmed.isEmpty() || trimmed !in SUPPORTED_WIDGET_LOCALES) return null
    return Locale.forLanguageTag(trimmed)
}

/** Returns a Context bound to the user's explicit in-app language, or [this] when following the OS. */
internal fun Context.localizedForWidget(localeTag: String?): Context {
    val locale = resolveWidgetLocale(localeTag) ?: return this
    val config = Configuration(resources.configuration)
    config.setLocale(locale)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
        config.setLocales(LocaleList(locale))
    }
    return createConfigurationContext(config)
}

private fun Configuration.activeWidgetLocale(): Locale =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !locales.isEmpty) {
        locales[0]
    } else {
        @Suppress("DEPRECATION")
        locale ?: Locale.getDefault()
    }

/** Which words a date gets in a widget: "Today", "Yesterday", "5 Dec" or "5 Dec 2025". */
internal enum class DayBucket { TODAY, YESTERDAY, THIS_YEAR, EARLIER_YEAR }

/** Pure so it can be tested: the calendar day of [thenMillis] compared with the day of [nowMillis]. */
internal fun dayBucket(
    thenMillis: Long,
    nowMillis: Long,
    zone: TimeZone = TimeZone.getDefault(),
): DayBucket {
    fun at(millis: Long) = Calendar.getInstance(zone).apply { timeInMillis = millis }
    fun dayOf(c: Calendar) = c.get(Calendar.YEAR) * 1000 + c.get(Calendar.DAY_OF_YEAR)
    val now = at(nowMillis)
    val then = at(thenMillis)
    val yesterday = at(nowMillis).apply { add(Calendar.DAY_OF_YEAR, -1) }
    return when {
        dayOf(then) == dayOf(now) -> DayBucket.TODAY
        dayOf(then) == dayOf(yesterday) -> DayBucket.YESTERDAY
        then.get(Calendar.YEAR) == now.get(Calendar.YEAR) -> DayBucket.THIS_YEAR
        else -> DayBucket.EARLIER_YEAR
    }
}

/** "Today", "Yesterday", otherwise a short local date such as "5 Dec" (with the year if not this one). */
internal fun dayLabel(context: Context, millis: Long): String {
    val locale = context.resources.configuration.activeWidgetLocale()
    return when (dayBucket(millis, System.currentTimeMillis())) {
        DayBucket.TODAY -> context.getString(R.string.sp_widget_today)
        DayBucket.YESTERDAY -> context.getString(R.string.sp_widget_yesterday)
        DayBucket.THIS_YEAR -> {
            val pattern = DateFormat.getBestDateTimePattern(locale, "MMMd")
            SimpleDateFormat(pattern, locale).format(Date(millis))
        }
        DayBucket.EARLIER_YEAR -> {
            val pattern = DateFormat.getBestDateTimePattern(locale, "yMMMd")
            SimpleDateFormat(pattern, locale).format(Date(millis))
        }
    }
}

/** Header line under a card widget's title: the empty prompt, or when the last scan was. */
internal fun lastScanLine(context: Context, snap: WidgetStore.Snapshot): String =
    if (snap.total == 0) {
        context.getString(R.string.sp_widget_empty_subtitle)
    } else {
        snap.lastScanAt?.let { context.getString(R.string.sp_widget_last_scan, dayLabel(context, it)) }
            ?: ""
    }

/**
 * Shows or hides a block. A launcher may re-apply a new RemoteViews over the widget it already
 * shows when the layout is the same, and then only the actions sent are applied: a block hidden or
 * shown for an earlier size stays that way. So a widget calls this for every block that can change,
 * in both directions, never only to show one.
 */
internal fun RemoteViews.setVisible(viewId: Int, visible: Boolean) {
    setViewVisibility(viewId, if (visible) View.VISIBLE else View.GONE)
}

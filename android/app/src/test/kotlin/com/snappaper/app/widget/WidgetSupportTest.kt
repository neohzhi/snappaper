package com.snappaper.app.widget

import java.util.Calendar
import java.util.TimeZone
import org.junit.Assert.assertEquals
import org.junit.Test

class WidgetSupportTest {
    private val utc = TimeZone.getTimeZone("UTC")

    private fun millis(y: Int, m: Int, d: Int, h: Int = 12, min: Int = 0): Long =
        Calendar.getInstance(utc).apply {
            clear()
            set(y, m - 1, d, h, min)
        }.timeInMillis

    private fun bucket(then: Long, now: Long) = dayBucket(then, now, utc)

    @Test fun sameDayIsToday() {
        assertEquals(DayBucket.TODAY, bucket(millis(2026, 12, 7, 0, 1), millis(2026, 12, 7, 23, 59)))
    }

    @Test fun previousCalendarDayIsYesterdayEvenWithinAFewMinutes() {
        assertEquals(DayBucket.YESTERDAY, bucket(millis(2026, 12, 6, 23, 59), millis(2026, 12, 7, 0, 1)))
    }

    @Test fun newYearsDayLooksBackToLastYearsEveAsYesterday() {
        assertEquals(DayBucket.YESTERDAY, bucket(millis(2025, 12, 31), millis(2026, 1, 1)))
    }

    @Test fun earlierThisYearIsAShortDate() {
        assertEquals(DayBucket.THIS_YEAR, bucket(millis(2026, 1, 3), millis(2026, 12, 7)))
        assertEquals(DayBucket.THIS_YEAR, bucket(millis(2026, 12, 5), millis(2026, 12, 7)))
    }

    @Test fun otherYearCarriesTheYear() {
        assertEquals(DayBucket.EARLIER_YEAR, bucket(millis(2025, 12, 5), millis(2026, 12, 7)))
    }

    @Test fun leapDayAndMarchFirstAreDifferentDays() {
        assertEquals(DayBucket.YESTERDAY, bucket(millis(2028, 2, 29), millis(2028, 3, 1)))
        assertEquals(DayBucket.THIS_YEAR, bucket(millis(2028, 2, 28), millis(2028, 3, 1)))
    }

    @Test fun aClockAheadOfNowIsStillAShortDateNotToday() {
        assertEquals(DayBucket.THIS_YEAR, bucket(millis(2026, 12, 9), millis(2026, 12, 7)))
    }

    @Test fun theZoneDecidesWhereMidnightIs() {
        val tokyo = TimeZone.getTimeZone("Asia/Tokyo")
        val then = millis(2026, 12, 7, 20, 0) // 05:00 on the 8th in Tokyo
        val now = millis(2026, 12, 8, 1, 0) // 10:00 on the 8th in Tokyo
        assertEquals(DayBucket.YESTERDAY, dayBucket(then, now, utc))
        assertEquals(DayBucket.TODAY, dayBucket(then, now, tokyo))
    }

    @Test fun resolveWidgetLocaleMatchesCanonicalTagsOnly() {
        assertEquals(null, resolveWidgetLocale(null))
        assertEquals(null, resolveWidgetLocale(""))
        assertEquals(null, resolveWidgetLocale("   "))
        assertEquals(null, resolveWidgetLocale("fr-FR"))
        assertEquals("en", resolveWidgetLocale("en")?.language)
        assertEquals("ms", resolveWidgetLocale("ms")?.language)
        assertEquals("ta", resolveWidgetLocale("ta")?.language)
        assertEquals("zh-Hans", resolveWidgetLocale("zh-Hans")?.toLanguageTag())
        assertEquals("zh-Hant", resolveWidgetLocale("zh-Hant")?.toLanguageTag())
    }
}

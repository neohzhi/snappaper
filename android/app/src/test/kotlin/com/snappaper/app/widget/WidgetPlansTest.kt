package com.snappaper.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WidgetPlansTest {

    private fun lib(w: Float = 320f, h: Float, fs: Float = 1f, total: Int = 42) =
        LibraryPlan.plan(w, h, fs, total)

    private fun rec(h: Float, fs: Float = 1f, recent: Int = RecentPlan.MAX_ROWS) =
        RecentPlan.plan(h, fs, recent)

    // ---- Library ----

    @Test fun oneCellTallIsTheSingleRow() {
        for (h in listOf(70f, 90f, 110f, 130f)) {
            assertEquals("h=$h", LibraryPlan.Mode.ROW, lib(h = h).mode)
        }
    }

    @Test fun twoCellsShowCountersThatFill() {
        val p = lib(h = 180f)
        assertEquals(LibraryPlan.Mode.CARD, p.mode)
        assertEquals(LibraryPlan.Body.STATS, p.body)
    }

    @Test fun tallerAddsTheActionRowAndNeverRemovesCounters() {
        var sawActions = false
        for (h in 140..500 step 5) {
            val p = lib(h = h.toFloat())
            if (p.mode == LibraryPlan.Mode.CARD) assertEquals("h=$h", LibraryPlan.Body.STATS, p.body)
            if (sawActions) assertTrue("actions vanished at h=$h", p.showActions)
            if (p.showActions) sawActions = true
        }
        assertTrue(sawActions)
    }

    @Test fun emptyLibraryAsksForTheFirstScan() {
        assertEquals(LibraryPlan.Body.EMPTY, lib(h = 180f, total = 0).body)
    }

    @Test fun narrowDropsSearchAndIdCard() {
        val p = lib(w = 150f, h = 300f)
        assertFalse(p.showSearch)
        assertEquals(2, p.actionCount)
        assertTrue(lib(w = 320f, h = 300f).showSearch)
    }

    @Test fun hugeFontFallsBackToTheRowInsteadOfClipping() {
        assertEquals(LibraryPlan.Mode.ROW, lib(h = 180f, fs = 2f).mode)
    }

    @Test fun unknownSizeActsLikeFourByTwo() {
        assertEquals(LibraryPlan.Mode.CARD, lib(w = 0f, h = 0f).mode)
    }

    // ---- Recent scans ----

    @Test fun recentShortIsOneTile() {
        assertEquals(RecentPlan.Mode.ROW, rec(h = 100f).mode)
    }

    @Test fun recentRowsFollowTheHeightWithoutAFixedCap() {
        // 50dp per row after about 82dp of header and padding: the old limit of three is not special.
        assertEquals(1, rec(h = 180f).rows)
        assertEquals(2, rec(h = 230f).rows)
        assertEquals(3, rec(h = 280f).rows)
        assertEquals(5, rec(h = 380f).rows)
        assertEquals(8, rec(h = 500f).rows)
    }

    @Test fun recentRowsNeverShrinkAsTheWidgetGetsTaller() {
        var last = 0
        for (h in 100..1500 step 5) {
            val p = rec(h = h.toFloat())
            if (p.mode == RecentPlan.Mode.CARD) {
                assertTrue("rows shrank at h=$h", p.rows >= last)
                assertTrue("slots out of range at h=$h", p.slots in 1..RecentPlan.MAX_ROWS)
                assertTrue("more rows than slots at h=$h", p.rows <= p.slots)
                last = p.rows
            }
        }
        assertEquals(RecentPlan.MAX_ROWS, last)
    }

    @Test fun recentStopsAtTheCeiling() {
        val p = rec(h = 5000f, recent = RecentPlan.MAX_ROWS + 4)
        assertEquals(RecentPlan.MAX_ROWS, p.rows)
        assertEquals(RecentPlan.MAX_ROWS, p.slots)
    }

    @Test fun recentNeverMoreRowsThanDocuments() {
        assertEquals(2, rec(h = 400f, recent = 2).rows)
    }

    @Test fun recentFewDocumentsKeepFullListRowHeight() {
        // One document in a tall widget: one row plus empty positions, not one stretched tile.
        val p = rec(h = 400f, recent = 1)
        assertEquals(1, p.rows)
        assertEquals(rec(h = 400f).slots, p.slots)
        assertTrue(p.slots > 1)
    }

    @Test fun recentLargerFontShowsFewerRowsInsteadOfClipping() {
        assertTrue(rec(h = 400f, fs = 2f).slots < rec(h = 400f, fs = 1f).slots)
    }

    @Test fun recentNothingScannedShowsThePromptTile() {
        val p = rec(h = 200f, recent = 0)
        assertEquals(RecentPlan.Mode.CARD, p.mode)
        assertEquals(0, p.rows)
    }

    // ---- Quick scan bar ----

    @Test fun quickLayoutsFollowSize() {
        assertEquals(QuickPlan.Layout.ROW4, QuickPlan.layout(320f, 80f))
        assertEquals(QuickPlan.Layout.GRID, QuickPlan.layout(320f, 170f))
        assertEquals(QuickPlan.Layout.COMPACT, QuickPlan.layout(150f, 80f))
        assertEquals(QuickPlan.Layout.COMPACT, QuickPlan.layout(150f, 300f))
        assertEquals(QuickPlan.Layout.ROW4, QuickPlan.layout(0f, 0f))
    }
}

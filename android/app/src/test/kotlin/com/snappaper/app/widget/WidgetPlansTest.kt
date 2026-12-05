package com.snappaper.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WidgetPlansTest {

    private fun lib(
        w: Float = 320f,
        h: Float,
        fs: Float = 1f,
        total: Int = 42,
        recent: Int = 0,
        wants: Boolean = false,
    ) = LibraryPlan.plan(w, h, fs, total, recent, wants)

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

    @Test fun recentRowsGrowWithHeightInStrictOrder() {
        val small = lib(h = 200f, total = 5, recent = 3, wants = true)
        assertEquals(LibraryPlan.Body.RECENT, small.body)
        assertEquals(2, small.recentRows)
        assertFalse(small.showActions)
        val big = lib(h = 320f, total = 5, recent = 3, wants = true)
        assertEquals(3, big.recentRows)
        assertTrue(big.showActions)
    }

    @Test fun recentOffNeverShowsRows() {
        assertEquals(LibraryPlan.Body.STATS, lib(h = 320f, total = 5, recent = 3, wants = false).body)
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

    // ---- Quick scan bar ----

    @Test fun quickLayoutsFollowSize() {
        assertEquals(QuickPlan.Layout.ROW4, QuickPlan.layout(320f, 80f))
        assertEquals(QuickPlan.Layout.GRID, QuickPlan.layout(320f, 170f))
        assertEquals(QuickPlan.Layout.COMPACT, QuickPlan.layout(150f, 80f))
        assertEquals(QuickPlan.Layout.COMPACT, QuickPlan.layout(150f, 300f))
        assertEquals(QuickPlan.Layout.ROW4, QuickPlan.layout(0f, 0f))
    }
}

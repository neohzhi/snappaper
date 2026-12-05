package com.snappaper.app.widget

import kotlin.math.max

/**
 * Decides what each widget shows at its current size. Pure Kotlin (no Android classes) so it can be
 * unit-tested on the JVM. RemoteViews cannot measure anything, so this ESTIMATES the layouts in
 * res/layout/widget_*.xml. Numbers mirror those files: change one, change the other.
 *
 * Estimates lean pessimistic. Dropping a block leaves the rest stretched (no blank band, because the
 * visible block has layout_weight 1); keeping one that does not fit would clip it.
 */
internal object QuickPlan {
    enum class Layout { ROW4, GRID, COMPACT }

    const val NARROW_BELOW_DP = 220f
    const val TALL_FROM_DP = 135f

    /** Assumed when the launcher reports nothing: a 4x1 cell. */
    const val FALLBACK_WIDTH_DP = 320f
    const val FALLBACK_HEIGHT_DP = 80f

    fun layout(widthDp: Float, heightDp: Float): Layout {
        val w = if (widthDp > 0f) widthDp else FALLBACK_WIDTH_DP
        val h = if (heightDp > 0f) heightDp else FALLBACK_HEIGHT_DP
        return when {
            w < NARROW_BELOW_DP -> Layout.COMPACT // two big tiles, any height
            h >= TALL_FROM_DP -> Layout.GRID // 2x2, tiles stretch
            else -> Layout.ROW4
        }
    }
}

internal object LibraryPlan {
    enum class Mode { ROW, CARD }
    enum class Body { NONE, STATS, RECENT, EMPTY }

    data class Plan(
        val mode: Mode,
        val showSearch: Boolean,
        val body: Body,
        /** Recent documents to show (only for [Body.RECENT]). */
        val recentRows: Int,
        val showActions: Boolean,
        /** 3 = Import, ID card, To PDF; 2 = without ID card (narrow). */
        val actionCount: Int,
    )

    // ---- Mirrors of widget_library_card.xml (dp) ----
    private const val PAD = 12f * 2
    private const val HEADER = 44f
    private const val BODY_TOP_GAP = 8f
    private const val SAFETY = 6f
    private const val ACTIONS = 56f + 6f // tile height + gap above it
    private const val LINE = 1.17f // sp -> dp line height factor (Roboto, with font padding)

    const val FALLBACK_WIDTH_DP = 320f
    const val FALLBACK_HEIGHT_DP = 180f // a 4x2 cell
    const val NARROW_BELOW_DP = 200f // no Search button / no ID card tile under this

    fun plan(
        widthDp: Float,
        heightDp: Float,
        fontScale: Float,
        total: Int,
        recentCount: Int,
        wantsRecent: Boolean,
    ): Plan {
        val w = if (widthDp > 0f) widthDp else FALLBACK_WIDTH_DP
        val h = if (heightDp > 0f) heightDp else FALLBACK_HEIGHT_DP
        val fs = max(fontScale, 1f)
        val showSearch = w >= NARROW_BELOW_DP
        val actionCount = if (w >= NARROW_BELOW_DP) 3 else 2
        val row = Plan(Mode.ROW, showSearch, Body.NONE, 0, false, actionCount)

        val header = max(HEADER, (16f + 12f) * LINE * fs)
        var remaining = h - (PAD + header + BODY_TOP_GAP + SAFETY)

        val statsH = 16f + (26f + 12f) * LINE * fs
        val rowH = 6f + max(44f, (14f + 12f) * LINE * fs + 10f)
        val emptyH = max(48f, (16f + 12f) * LINE * fs + 14f)

        val wantRecent = wantsRecent && total > 0 && recentCount > 0
        val body: Body
        var rows = 0
        var actions = false
        when {
            total == 0 -> {
                if (emptyH > remaining) return row
                body = Body.EMPTY
                remaining -= emptyH
                if (ACTIONS <= remaining) actions = true
            }
            wantRecent && rowH <= remaining -> {
                body = Body.RECENT
                val cap = minOf(recentCount, 3)
                // Strict priority, never skipping ahead: row 1, row 2, actions, row 3.
                var blocked = false
                rows = 1
                remaining -= rowH
                if (cap >= 2) {
                    if (rowH <= remaining) { rows = 2; remaining -= rowH } else blocked = true
                }
                if (!blocked) {
                    if (ACTIONS <= remaining) { actions = true; remaining -= ACTIONS } else blocked = true
                }
                if (!blocked && cap >= 3 && rowH <= remaining) rows = 3
            }
            statsH <= remaining -> {
                body = Body.STATS
                remaining -= statsH
                if (ACTIONS <= remaining) actions = true
            }
            else -> return row // not even the counters fit: use the one-row layout
        }
        return Plan(Mode.CARD, showSearch, body, rows, actions, actionCount)
    }
}

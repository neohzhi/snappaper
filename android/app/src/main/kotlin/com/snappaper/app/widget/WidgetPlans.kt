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
    enum class Body { NONE, STATS, EMPTY }

    data class Plan(
        val mode: Mode,
        val showSearch: Boolean,
        val body: Body,
        val showActions: Boolean,
        /** 3 = Import, ID card, To PDF; 2 = without ID card (narrow). */
        val actionCount: Int,
    )

    // Mirrors of widget_library_card.xml (dp).
    private const val PAD = 12f * 2
    private const val HEADER = 44f
    private const val BODY_TOP_GAP = 8f
    private const val SAFETY = 6f
    private const val LINE = 1.17f // sp -> dp line height factor (Roboto, with font padding)

    const val FALLBACK_WIDTH_DP = 320f
    const val FALLBACK_HEIGHT_DP = 180f // a 4x2 cell
    const val NARROW_BELOW_DP = 200f // no Search button / no ID card tile under this

    fun plan(widthDp: Float, heightDp: Float, fontScale: Float, total: Int): Plan {
        val w = if (widthDp > 0f) widthDp else FALLBACK_WIDTH_DP
        val h = if (heightDp > 0f) heightDp else FALLBACK_HEIGHT_DP
        val fs = max(fontScale, 1f)
        val showSearch = w >= NARROW_BELOW_DP
        val actionCount = if (w >= NARROW_BELOW_DP) 3 else 2
        val row = Plan(Mode.ROW, showSearch, Body.NONE, false, actionCount)

        val header = max(HEADER, (16f + 12f) * LINE * fs)
        var remaining = h - (PAD + header + BODY_TOP_GAP + SAFETY)

        val statsH = 16f + (22f + 12f) * LINE * fs
        val emptyH = max(48f, (16f + 12f) * LINE * fs + 14f)

        val body: Body
        if (total == 0) {
            if (emptyH > remaining) return row
            body = Body.EMPTY
            remaining -= emptyH
        } else {
            if (statsH > remaining) return row // not even the counters fit: one-row layout
            body = Body.STATS
            remaining -= statsH
        }
        val actionsH = 6f + max(56f, 24f + 4f + 12f * LINE * fs + 8f)
        return Plan(Mode.CARD, showSearch, body, actionsH <= remaining, actionCount)
    }
}

/**
 * Recent scans widget: as many of the latest documents as the height allows, or a prompt when
 * nothing is scanned yet.
 *
 * The rows are not in the XML: RecentWidget adds one widget_recent_item per document at runtime, so
 * the count follows the plan instead of a fixed number of views.
 */
internal object RecentPlan {
    enum class Mode { ROW, CARD }

    /**
     * [rows] = documents to list in CARD mode; 0 means show the "scan your first page" tile.
     * [slots] = equal-height positions the list is divided into (rows plus empty ones at the
     * bottom). With few documents in a tall widget the rows keep the height they would have in a
     * full list instead of stretching into huge tiles.
     */
    data class Plan(val mode: Mode, val rows: Int, val slots: Int)

    // Mirrors of widget_recent_card.xml and widget_recent_item.xml (dp).
    private const val PAD = 12f * 2
    private const val HEADER = 44f
    // 2dp above the list + 6dp above the first row. Pessimistic by one row gap, which is the
    // safety margin: a row too few leaves air, a row too many clips.
    private const val BODY_TOP_GAP = 8f
    private const val SAFETY = 6f
    private const val LINE = 1.17f

    /** Ceiling on rows. Same value as WidgetSnapshot.maxRecent (Dart) and WidgetStore.MAX_RECENT. */
    const val MAX_ROWS = 10

    /** Only the height decides: titles are one ellipsized line, so width never adds or removes a row. */
    fun plan(heightDp: Float, fontScale: Float, recentCount: Int): Plan {
        val h = if (heightDp > 0f) heightDp else LibraryPlan.FALLBACK_HEIGHT_DP
        val fs = max(fontScale, 1f)
        val header = max(HEADER, (16f + 12f) * LINE * fs)
        val remaining = h - (PAD + header + BODY_TOP_GAP + SAFETY)
        val rowH = 6f + max(44f, (14f + 12f) * LINE * fs + 10f)
        val fit = (remaining / rowH).toInt()
        if (fit < 1) return Plan(Mode.ROW, 0, 0)
        val slots = minOf(fit, MAX_ROWS)
        return Plan(Mode.CARD, minOf(slots, recentCount), slots)
    }
}

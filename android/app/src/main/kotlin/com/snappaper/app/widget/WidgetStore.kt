package com.snappaper.app.widget

import android.content.Context
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject

/**
 * What the widgets show. Dart saves it with HomeWidget.saveWidgetData (the plugin keeps it in its own
 * SharedPreferences file) whenever the library changes; this class only reads and parses it.
 *
 * Titles are kept only while a Recent scans widget exists (Dart stops sending them, and
 * [withholdRecent] drops them when the last one is removed); no other widget reads them. The file
 * is private to the app and excluded from backup and device transfer (data_extraction_rules.xml).
 */
class WidgetStore(context: Context) {
    private val prefs = HomeWidgetPlugin.getData(context.applicationContext)

    data class Recent(val id: String, val title: String, val pages: Int, val updatedAt: Long)

    data class Snapshot(
        val total: Int,
        val favorites: Int,
        val lastScanAt: Long?,
        val recent: List<Recent>,
        /** False when Dart left the titles out on purpose (no Recent scans widget was placed). */
        val recentShared: Boolean = true,
        /** Canonical BCP-47 tag when an explicit in-app language is chosen, or null for System Default. */
        val localeTag: String? = null,
    ) {
        companion object {
            val EMPTY = Snapshot(0, 0, null, emptyList())
        }
    }

    fun read(): Snapshot = prefs.getString(KEY, null)?.let(::parse) ?: Snapshot.EMPTY

    /**
     * Drops the titles right away. Called when the last Recent scans widget is removed, so they do
     * not stay on disk while the app is closed. The counts stay: the other widgets use them. A
     * snapshot that cannot be read is removed whole.
     */
    fun withholdRecent() {
        val json = prefs.getString(KEY, null) ?: return
        try {
            val o = JSONObject(json)
            o.remove("recent")
            o.put("recentShared", false)
            prefs.edit().putString(KEY, o.toString()).apply()
        } catch (_: Exception) {
            prefs.edit().remove(KEY).apply()
        }
    }

    /** Unknown fields are ignored; unusable input returns null (the widget then shows the empty state). */
    private fun parse(json: String): Snapshot? = try {
        val o = JSONObject(json)
        val list = mutableListOf<Recent>()
        val arr = o.optJSONArray("recent")
        if (arr != null) {
            for (i in 0 until minOf(arr.length(), MAX_RECENT)) {
                val r = arr.optJSONObject(i) ?: continue
                val id = r.optString("id", "")
                if (id.isEmpty()) continue
                list += Recent(
                    id = id,
                    title = r.optString("title", "").take(MAX_TITLE),
                    pages = r.optInt("pages", 0),
                    updatedAt = r.optLong("updatedAt", 0L),
                )
            }
        }
        Snapshot(
            total = o.optInt("total", 0).coerceAtLeast(0),
            favorites = o.optInt("favorites", 0).coerceAtLeast(0),
            lastScanAt = if (o.has("lastScanAt") && !o.isNull("lastScanAt")) o.optLong("lastScanAt") else null,
            recent = list,
            recentShared = o.optBoolean("recentShared", true),
            localeTag = o.optString("locale", "").takeIf { it.isNotBlank() },
        )
    } catch (_: Exception) {
        null
    }

    companion object {
        /** Same key Dart saves under (HomeWidgetBridge.snapshotKey). */
        private const val KEY = "snappaper.widget.snapshot"
        /** Same ceiling as WidgetSnapshot.maxRecent (Dart) and RecentPlan.MAX_ROWS. */
        private const val MAX_RECENT = 10
        private const val MAX_TITLE = 60
    }
}

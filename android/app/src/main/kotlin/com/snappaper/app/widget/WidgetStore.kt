package com.snappaper.app.widget

import android.content.Context
import org.json.JSONObject

/**
 * What the widgets show, written by the Dart side whenever the library changes.
 *
 * Privacy: titles are only ever stored when the person turned "Show recent documents" on. The
 * Dart side already leaves them out otherwise; this class drops them again as a second guard.
 * The file is excluded from backup and device transfer (see data_extraction_rules.xml).
 */
class WidgetStore(context: Context) {
    private val prefs = context.applicationContext
        .getSharedPreferences(FILE, Context.MODE_PRIVATE)

    data class Recent(val id: String, val title: String, val pages: Int, val updatedAt: Long)

    data class Snapshot(
        val total: Int,
        val favorites: Int,
        val lastScanAt: Long?,
        val showRecent: Boolean,
        val recent: List<Recent>,
    ) {
        companion object {
            val EMPTY = Snapshot(0, 0, null, false, emptyList())
        }
    }

    /** Validates [json] and keeps it. Returns false (and keeps the old data) if it is unusable. */
    fun write(json: String): Boolean {
        val parsed = parse(json) ?: return false
        // Store the sanitised form, not the raw input.
        prefs.edit().putString(KEY, encode(parsed)).apply()
        return true
    }

    fun read(): Snapshot = prefs.getString(KEY, null)?.let(::parse) ?: Snapshot.EMPTY

    private fun parse(json: String): Snapshot? = try {
        val o = JSONObject(json)
        val show = o.optBoolean("showRecent", false)
        val list = mutableListOf<Recent>()
        if (show) {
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
        }
        Snapshot(
            total = o.optInt("total", 0).coerceAtLeast(0),
            favorites = o.optInt("favorites", 0).coerceAtLeast(0),
            lastScanAt = if (o.has("lastScanAt") && !o.isNull("lastScanAt")) o.optLong("lastScanAt") else null,
            showRecent = show,
            recent = list,
        )
    } catch (_: Exception) {
        null
    }

    private fun encode(s: Snapshot): String {
        val o = JSONObject()
        o.put("total", s.total)
        o.put("favorites", s.favorites)
        if (s.lastScanAt != null) o.put("lastScanAt", s.lastScanAt)
        o.put("showRecent", s.showRecent)
        val arr = org.json.JSONArray()
        for (r in s.recent) {
            arr.put(
                JSONObject()
                    .put("id", r.id).put("title", r.title)
                    .put("pages", r.pages).put("updatedAt", r.updatedAt),
            )
        }
        o.put("recent", arr)
        return o.toString()
    }

    companion object {
        private const val FILE = "snappaper_widgets"
        private const val KEY = "snapshot"
        private const val MAX_RECENT = 3
        private const val MAX_TITLE = 60
    }
}

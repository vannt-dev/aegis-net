package com.aegisnet.app

import android.content.Context
import java.util.Calendar

/**
 * Rules that apply at a time of day: the allowed times of blocked services,
 * and quiet hours.
 *
 * Dart applies them, once a minute while the app is open. With the app closed
 * nothing of Dart runs, so the tunnel service looks at the clock instead and
 * has Dart apply them when one starts or ends (see [HeadlessRestore]).
 *
 * Dart leaves the times as one string, `1020-1140:0,...`: start and end in
 * minutes since midnight, then whether that time is applied. 0 is no and 1 is
 * yes; a larger number is yes until that Unix second.
 */
object TimeWindows {
    /// How long to wait before asking Dart again when nothing came of it.
    const val RETRY_MS = 5 * 60_000L

    /// The Dart side keeps its settings in this file, keys prefixed "flutter.".
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val KEY_WINDOWS = "flutter.time_windows"

    fun load(context: Context): String = try {
        context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString(KEY_WINDOWS, null).orEmpty()
    } catch (e: Exception) {
        ""
    }

    fun isDueNow(stored: String): Boolean {
        if (stored.isEmpty()) return false
        val now = Calendar.getInstance()
        val minute = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        return isDue(stored, minute, now.timeInMillis / 1000)
    }

    /// Whether a time has started without being applied, or is over and still
    /// applied. An entry that cannot be read is skipped.
    fun isDue(stored: String?, minuteOfDay: Int, nowSecs: Long): Boolean =
        stored.orEmpty().splitToSequence(',').any { entry ->
            val (times, state) = entry.split(':').takeIf { it.size == 2 } ?: return@any false
            val (start, end) = times.split('-').map { it.toIntOrNull() }
                .takeIf { it.size == 2 } ?: return@any false
            val until = state.toLongOrNull()
            if (start == null || end == null || until == null) return@any false
            val inside = if (start <= end) {
                minuteOfDay in start until end
            } else {
                minuteOfDay >= start || minuteOfDay < end
            }
            inside != (until == 1L || until > nowSecs)
        }
}

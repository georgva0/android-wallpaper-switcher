package com.example.wallpaper_app

import android.content.Context

/**
 * Persisted rotation state. It lives in SharedPreferences rather than in Dart
 * memory because the midnight alarm may fire while the Flutter engine is not
 * running.
 */
internal class WallpaperState(context: Context) {

    private val appContext = context.applicationContext
    private val prefs = appContext
        .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    var paths: List<String>
        get() = prefs.getString(KEY_PATHS, null)
            ?.split('\n')
            ?.filter { it.isNotBlank() }
            ?: emptyList()
        set(value) = prefs.edit()
            .putString(KEY_PATHS, value.joinToString("\n"))
            .apply()

    /** Index of the image currently on the home screen, or -1 if none. */
    var activeIndex: Int
        get() = prefs.getInt(KEY_INDEX, -1)
        set(value) = prefs.edit().putInt(KEY_INDEX, value).apply()

    var rotationEnabled: Boolean
        get() = prefs.getBoolean(KEY_ENABLED, false)
        set(value) = prefs.edit().putBoolean(KEY_ENABLED, value).apply()

    var lastChangeAtMillis: Long
        get() = prefs.getLong(KEY_LAST_CHANGE, 0L)
        set(value) = prefs.edit().putLong(KEY_LAST_CHANGE, value).apply()

    var nextChangeAtMillis: Long
        get() = prefs.getLong(KEY_NEXT_CHANGE, 0L)
        set(value) = prefs.edit().putLong(KEY_NEXT_CHANGE, value).apply()

    /** Whether the same image should also cover the lock screen. */
    var lockScreenEnabled: Boolean
        get() = prefs.getBoolean(KEY_LOCK_SCREEN, true)
        set(value) = prefs.edit().putBoolean(KEY_LOCK_SCREEN, value).apply()

    /** Keeps [activeIndex] inside the current list of images. */
    fun clampIndex() {
        if (activeIndex !in paths.indices) {
            activeIndex = -1
        }
    }

    fun snapshot(): Map<String, Any> = mapOf(
        "activeIndex" to activeIndex,
        "rotationEnabled" to rotationEnabled,
        "lockScreenEnabled" to lockScreenEnabled,
        "nextChangeAtMillis" to nextChangeAtMillis,
        "lastChangeAtMillis" to lastChangeAtMillis,
        "exactAlarmsAllowed" to AlarmScheduler.canScheduleExactAlarms(appContext),
        "wallpaperCount" to paths.size,
    )

    private companion object {
        const val PREFS_NAME = "wallpaper_app_state"
        const val KEY_PATHS = "paths"
        const val KEY_INDEX = "active_index"
        const val KEY_ENABLED = "rotation_enabled"
        const val KEY_LOCK_SCREEN = "lock_screen_enabled"
        const val KEY_LAST_CHANGE = "last_change_at"
        const val KEY_NEXT_CHANGE = "next_change_at"
    }
}

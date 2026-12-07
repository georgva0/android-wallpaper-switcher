package com.example.wallpaper_app

import android.content.Context

/** Applies a specific image, or advances to the next one in the folder. */
internal object Rotation {

    fun applyIndex(context: Context, index: Int): Boolean {
        val state = WallpaperState(context)
        val paths = state.paths
        if (index !in paths.indices) {
            return false
        }
        if (!WallpaperApplier.apply(context, paths[index], state.lockScreenEnabled)) {
            return false
        }
        state.activeIndex = index
        state.lastChangeAtMillis = System.currentTimeMillis()
        return true
    }

    /**
     * Moves to the next image, wrapping around at the end of the folder.
     * Returns true when a new wallpaper was applied.
     */
    fun rotateToNext(context: Context): Boolean {
        val state = WallpaperState(context)
        val paths = state.paths
        if (paths.isEmpty()) {
            return false
        }
        val current = state.activeIndex
        val next = if (current in paths.indices) {
            (current + 1) % paths.size
        } else {
            0
        }
        return applyIndex(context, next)
    }
}

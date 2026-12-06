package com.example.wallpaper_app

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel

/**
 * Lets the alarm deliver state changes to a running Flutter UI, so the screen
 * updates live when midnight passes while the app is open.
 */
internal object WallpaperBridge {

    const val CHANNEL = "wallpaper_app/control"

    @Volatile
    var channel: MethodChannel? = null

    fun emit(context: android.content.Context) {
        val snapshot = WallpaperState(context).snapshot()
        Handler(Looper.getMainLooper()).post {
            channel?.invokeMethod("onWallpaperChanged", snapshot)
        }
    }
}

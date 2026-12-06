package com.example.wallpaper_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/** Runs at 00:00 local time: swaps the wallpaper, then arms tomorrow's alarm. */
class MidnightReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val pendingResult = goAsync()
        val appContext = context.applicationContext

        Thread {
            try {
                val state = WallpaperState(appContext)
                if (!state.rotationEnabled) {
                    state.nextChangeAtMillis = 0L
                    return@Thread
                }

                val changed = Rotation.rotateToNext(appContext)
                Log.i(TAG, "Midnight rotation applied=$changed")
                if (changed) {
                    WallpaperBridge.emit(appContext)
                }

                // Chain the next night. Re-read the flag: the user may have
                // switched rotation off while this was running.
                if (WallpaperState(appContext).rotationEnabled) {
                    AlarmScheduler.schedule(appContext)
                }
            } catch (t: Throwable) {
                Log.e(TAG, "Midnight rotation failed", t)
            } finally {
                pendingResult.finish()
            }
        }.apply {
            name = "midnight-wallpaper"
            isDaemon = true
        }.start()
    }

    companion object {
        private const val TAG = "MidnightReceiver"
        const val ACTION_ROTATE = "com.example.wallpaper_app.action.ROTATE"
    }
}

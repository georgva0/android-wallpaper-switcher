package com.example.wallpaper_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Alarms are dropped when the device reboots or the app is updated, so re-arm
 * the next midnight when that happens (and when the clock/timezone changes,
 * because "midnight" is wall-clock based).
 */
class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action !in HANDLED_ACTIONS) {
            return
        }
        val appContext = context.applicationContext
        if (!WallpaperState(appContext).rotationEnabled) {
            return
        }
        Log.i(TAG, "Re-arming midnight alarm after $action")
        AlarmScheduler.schedule(appContext)
    }

    private companion object {
        const val TAG = "BootReceiver"
        val HANDLED_ACTIONS = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
        )
    }
}

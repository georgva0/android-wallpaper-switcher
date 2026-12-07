package com.example.wallpaper_app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WallpaperBridge.CHANNEL,
        )
        WallpaperBridge.channel = channel

        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "snapshot" -> result.success(WallpaperState(this).snapshot())

                    "syncCatalog" -> {
                        val paths = call.argument<List<String>>("paths").orEmpty()
                        val requestedIndex = call.argument<Int>("activeIndex")
                        val state = WallpaperState(this)
                        state.paths = paths
                        if (requestedIndex != null && requestedIndex in paths.indices) {
                            state.activeIndex = requestedIndex
                        }
                        state.clampIndex()
                        if (state.rotationEnabled && paths.isNotEmpty()) {
                            AlarmScheduler.schedule(this)
                        }
                        result.success(state.snapshot())
                    }

                    "applyIndex" -> {
                        val index = call.argument<Int>("index") ?: -1
                        val state = WallpaperState(this)
                        val applied = Rotation.applyIndex(this, index)
                        if (applied) {
                            WallpaperBridge.emit(this)
                        }
                        result.success(state.snapshot() + ("applied" to applied))
                    }

                    "setRotation" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val state = WallpaperState(this)
                        state.rotationEnabled = enabled
                        if (enabled && state.paths.isNotEmpty()) {
                            AlarmScheduler.schedule(this)
                        } else {
                            AlarmScheduler.cancel(this)
                        }
                        result.success(state.snapshot())
                    }

                    "setLockScreen" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        val state = WallpaperState(this)
                        state.lockScreenEnabled = enabled
                        // Re-apply the active image so the choice takes effect
                        // immediately instead of at the next midnight.
                        if (state.activeIndex in state.paths.indices) {
                            Rotation.applyIndex(this, state.activeIndex)
                            WallpaperBridge.emit(this)
                        }
                        result.success(state.snapshot())
                    }

                    "openExactAlarmSettings" -> result.success(openExactAlarmSettings())

                    else -> result.notImplemented()
                }
            } catch (t: Throwable) {
                result.error("native_error", t.message ?: t.javaClass.simpleName, null)
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        WallpaperBridge.channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** Android 12+ asks the user to allow exact alarms. */
    private fun openExactAlarmSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return false
        }
        return try {
            startActivity(
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:$packageName")
                },
            )
            true
        } catch (e: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_SETTINGS))
                true
            } catch (_: Exception) {
                false
            }
        }
    }
}

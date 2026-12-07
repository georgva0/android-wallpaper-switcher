package com.example.wallpaper_app

import android.app.WallpaperManager
import android.content.Context
import android.os.Build
import android.util.Log

/**
 * Applies images that ship inside the app bundle.
 *
 * Flutter packages declared assets under `assets/flutter_assets/`, which makes
 * them readable straight from the Android [android.content.res.AssetManager] -
 * no Flutter engine has to be running for the midnight alarm to use them.
 */
internal object WallpaperApplier {

    private const val TAG = "WallpaperApplier"
    private const val FLUTTER_ASSET_PREFIX = "flutter_assets/"

    /** Apply the same image to both the home and the lock screen. */
    private const val TARGET_FLAGS =
        WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK

    fun apply(context: Context, assetPath: String): Boolean {
        val key = assetKey(assetPath)
        return try {
            setFromAsset(context, key, TARGET_FLAGS)
            true
        } catch (t: Throwable) {
            // A few OEM builds reject FLAG_LOCK; the home screen still matters.
            Log.w(TAG, "Both-screens apply failed for $assetPath, retrying home only", t)
            try {
                setFromAsset(context, key, WallpaperManager.FLAG_SYSTEM)
                true
            } catch (fallback: Throwable) {
                Log.e(TAG, "Unable to apply $assetPath as the wallpaper", fallback)
                false
            }
        }
    }

    private fun setFromAsset(context: Context, key: String, flags: Int) {
        val manager = WallpaperManager.getInstance(context)
        context.assets.open(key).use { stream ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                manager.setStream(stream, null, true, flags)
            } else {
                @Suppress("DEPRECATION")
                manager.setStream(stream)
            }
        }
    }

    private fun assetKey(assetPath: String): String =
        if (assetPath.startsWith(FLUTTER_ASSET_PREFIX)) {
            assetPath
        } else {
            FLUTTER_ASSET_PREFIX + assetPath.removePrefix("/")
        }
}

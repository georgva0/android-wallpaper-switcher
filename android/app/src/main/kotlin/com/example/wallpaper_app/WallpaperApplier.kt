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

    fun apply(context: Context, assetPath: String): Boolean {
        return try {
            val key = if (assetPath.startsWith(FLUTTER_ASSET_PREFIX)) {
                assetPath
            } else {
                FLUTTER_ASSET_PREFIX + assetPath.removePrefix("/")
            }
            val manager = WallpaperManager.getInstance(context)
            context.assets.open(key).use { stream ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    manager.setStream(stream, null, true, WallpaperManager.FLAG_SYSTEM)
                } else {
                    @Suppress("DEPRECATION")
                    manager.setStream(stream)
                }
            }
            true
        } catch (t: Throwable) {
            Log.e(TAG, "Unable to apply $assetPath as the wallpaper", t)
            false
        }
    }
}

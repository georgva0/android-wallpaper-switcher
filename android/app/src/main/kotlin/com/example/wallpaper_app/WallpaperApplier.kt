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

    /** The home screen on its own. */
    private const val HOME_FLAGS = WallpaperManager.FLAG_SYSTEM

    /** Home and lock screen, both showing the same image. */
    private const val HOME_AND_LOCK_FLAGS =
        WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK

    /**
     * @param includeLockScreen when false only the home screen is changed and
     *   an existing lock screen wallpaper is left untouched.
     */
    fun apply(
        context: Context,
        assetPath: String,
        includeLockScreen: Boolean = true,
    ): Boolean {
        val key = assetKey(assetPath)
        if (!includeLockScreen) {
            return tryApply(context, key, HOME_FLAGS, assetPath)
        }
        return try {
            setFromAsset(context, key, HOME_AND_LOCK_FLAGS)
            true
        } catch (t: Throwable) {
            // A few OEM builds reject FLAG_LOCK; the home screen still matters.
            Log.w(TAG, "Both-screens apply failed for $assetPath, retrying home only", t)
            tryApply(context, key, HOME_FLAGS, assetPath)
        }
    }

    private fun tryApply(
        context: Context,
        key: String,
        flags: Int,
        assetPath: String,
    ): Boolean = try {
        setFromAsset(context, key, flags)
        true
    } catch (t: Throwable) {
        Log.e(TAG, "Unable to apply $assetPath as the wallpaper", t)
        false
    }

    private fun setFromAsset(context: Context, key: String, flags: Int) {
        val manager = WallpaperManager.getInstance(context)

        // On tablets the screen aspect is far from the portrait 9:19.5 image,
        // so hand the system a composed bitmap instead of letting it crop the
        // picture down to a strip. Null means the image fits already.
        val fitted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            WallpaperComposer.buildFitBitmap(context, key)
        } else {
            null
        }
        if (fitted != null) {
            try {
                manager.setBitmap(fitted, null, true, flags)
            } finally {
                fitted.recycle()
            }
            return
        }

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

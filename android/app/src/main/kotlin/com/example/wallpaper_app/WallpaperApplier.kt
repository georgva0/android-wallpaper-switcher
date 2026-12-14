package com.example.wallpaper_app

import android.app.WallpaperManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.os.Build
import android.util.DisplayMetrics
import android.util.Log
import android.view.WindowManager

/**
 * Applies images that ship inside the app bundle.
 *
 * Flutter packages declared assets under `assets/flutter_assets/`, which makes
 * them readable straight from the Android [android.content.res.AssetManager] -
 * no Flutter engine has to be running for the midnight alarm to use them.
 *
 * The bundled artwork is portrait (1080x2340). On a landscape display the
 * launcher's cover scaling would show only a thin horizontal band of it, so
 * the bitmap is turned a quarter turn before it is handed over. In portrait
 * the compressed asset is streamed straight through, with no decode.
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
        if (screenIsLandscape(context)) {
            val bitmap = context.assets.open(key).use { BitmapFactory.decodeStream(it) }
            if (bitmap != null) {
                val turned = turnedQuarter(bitmap)
                try {
                    setBitmap(manager, turned, flags)
                } finally {
                    if (turned !== bitmap) turned.recycle()
                    bitmap.recycle()
                }
                return
            }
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

    /** The display is wider than it is tall, i.e. the image needs turning. */
    private fun screenIsLandscape(context: Context): Boolean {
        val windowManager =
            context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager ?: return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = windowManager.maximumWindowMetrics.bounds
            bounds.width() > bounds.height()
        } else {
            val metrics = DisplayMetrics()
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.getRealMetrics(metrics)
            metrics.widthPixels > metrics.heightPixels
        }
    }

    private fun turnedQuarter(bitmap: Bitmap): Bitmap {
        val matrix = Matrix().apply { postRotate(90f) }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    private fun setBitmap(manager: WallpaperManager, bitmap: Bitmap, flags: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            manager.setBitmap(bitmap, null, true, flags)
        } else {
            @Suppress("DEPRECATION")
            manager.setBitmap(bitmap)
        }
    }

    private fun assetKey(assetPath: String): String =
        if (assetPath.startsWith(FLUTTER_ASSET_PREFIX)) {
            assetPath
        } else {
            FLUTTER_ASSET_PREFIX + assetPath.removePrefix("/")
        }
}

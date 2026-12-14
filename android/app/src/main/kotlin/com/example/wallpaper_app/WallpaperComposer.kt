package com.example.wallpaper_app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.util.Log
import kotlin.math.max
import kotlin.math.min

/**
 * Builds a display-sized wallpaper for screens whose aspect ratio differs a
 * lot from the image, e.g. a 1080x2340 portrait wallpaper on a landscape
 * tablet. The launcher scales wallpapers to cover the screen, which would
 * leave only a thin band of the picture visible.
 *
 * The composed image shows the whole picture, fitted and centred, with the
 * leftover space filled by a darkened, blurred copy of itself.
 */
internal object WallpaperComposer {

    private const val TAG = "WallpaperComposer"

    /** Below this aspect mismatch the system's cover-scale crop is minor. */
    private const val ASPECT_TOLERANCE = 1.25f

    /** Share of the shorter display edge left free around the fitted image. */
    private const val MARGIN = 0.06f

    /** How dark the ambient background is drawn. */
    private const val AMBIENT_DIM = 0.55f

    /** Longest display edge we compose at, to bound memory on huge panels. */
    private const val MAX_DIMENSION = 3200

    /**
     * Returns a bitmap sized for the current display, or null when the image
     * already matches the screen closely enough to be used as is (phones).
     */
    fun buildFitBitmap(context: Context, assetKey: String): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        context.assets.open(assetKey).use { BitmapFactory.decodeStream(it, null, bounds) }
        val sourceWidth = bounds.outWidth
        val sourceHeight = bounds.outHeight
        if (sourceWidth <= 0 || sourceHeight <= 0) {
            return null
        }

        val metrics = context.resources.displayMetrics
        var displayWidth = metrics.widthPixels
        var displayHeight = metrics.heightPixels
        if (displayWidth <= 0 || displayHeight <= 0) {
            return null
        }

        val screenAspect = displayWidth.toFloat() / displayHeight
        val imageAspect = sourceWidth.toFloat() / sourceHeight
        val mismatch = max(screenAspect / imageAspect, imageAspect / screenAspect)
        if (mismatch < ASPECT_TOLERANCE) {
            return null
        }

        val longestSide = max(displayWidth, displayHeight)
        if (longestSide > MAX_DIMENSION) {
            val shrink = MAX_DIMENSION.toFloat() / longestSide
            displayWidth = (displayWidth * shrink).toInt()
            displayHeight = (displayHeight * shrink).toInt()
        }

        val options = BitmapFactory.Options().apply {
            inSampleSize = sampleSize(sourceWidth, sourceHeight, displayWidth * 2, displayHeight * 2)
        }
        val source = context.assets.open(assetKey).use {
            BitmapFactory.decodeStream(it, null, options)
        } ?: return null

        return try {
            compose(source, displayWidth, displayHeight)
        } catch (t: Throwable) {
            Log.w(TAG, "Could not compose a fitted wallpaper", t)
            null
        } finally {
            source.recycle()
        }
    }

    private fun compose(source: Bitmap, width: Int, height: Int): Bitmap {
        val result = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(result)
        val filter = Paint(Paint.FILTER_BITMAP_FLAG)

        // Ambient backdrop: a tiny copy blown back up reads as a smooth blur
        // without needing RenderScript or a third-party library.
        val phoneWidth = 16
        val phoneHeight = max(1, (phoneWidth * source.height / source.width.toFloat()).toInt())
        val tiny = Bitmap.createScaledBitmap(source, phoneWidth, phoneHeight, true)
        canvas.drawBitmap(tiny, null, coverRect(phoneWidth, phoneHeight, width, height), filter)
        tiny.recycle()
        canvas.drawRect(
            0f,
            0f,
            width.toFloat(),
            height.toFloat(),
            Paint().apply {
                color = Color.BLACK
                alpha = (AMBIENT_DIM * 255).toInt()
            },
        )

        // The whole picture, fitted inside the display with a small margin.
        val inset = MARGIN * min(width, height)
        val available = RectF(inset, inset, width - inset, height - inset)
        canvas.drawBitmap(source, null, fitRect(source.width, source.height, available), filter)
        return result
    }

    /** Destination rect that fills [dstW] x [dstH] while keeping aspect (cover). */
    private fun coverRect(srcW: Int, srcH: Int, dstW: Int, dstH: Int): RectF {
        val scale = max(dstW.toFloat() / srcW, dstH.toFloat() / srcH)
        val drawnW = srcW * scale
        val drawnH = srcH * scale
        val left = (dstW - drawnW) / 2f
        val top = (dstH - drawnH) / 2f
        return RectF(left, top, left + drawnW, top + drawnH)
    }

    /** Destination rect that fits inside [available] while keeping aspect (contain). */
    private fun fitRect(srcW: Int, srcH: Int, available: RectF): RectF {
        val scale = min(available.width() / srcW, available.height() / srcH)
        val drawnW = srcW * scale
        val drawnH = srcH * scale
        val left = available.left + (available.width() - drawnW) / 2f
        val top = available.top + (available.height() - drawnH) / 2f
        return RectF(left, top, left + drawnW, top + drawnH)
    }

    private fun sampleSize(srcW: Int, srcH: Int, maxW: Int, maxH: Int): Int {
        var sample = 1
        while (srcW / (sample * 2) > maxW || srcH / (sample * 2) > maxH) {
            sample *= 2
        }
        return sample
    }
}

package com.vasugajjar.music_player.widget

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Shader
import android.net.Uri
import android.os.Handler
import android.os.Looper
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.math.max
import kotlin.math.min

/** A cover as it came, and as the widget shows it. */
class Cover(val file: ByteArray, private val picture: Bitmap) {
    /** Square with round corners. */
    val rounded: Bitmap by lazy {
        val size = min(SIZE, min(picture.width, picture.height))
        val scale = size.toFloat() / min(picture.width, picture.height)
        // Video stills are wide. Show their middle.
        val place = Matrix().apply {
            setScale(scale, scale)
            postTranslate((size - picture.width * scale) / 2, (size - picture.height * scale) / 2)
        }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG).apply {
            shader = BitmapShader(picture, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply { setLocalMatrix(place) }
        }
        Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888).also {
            val radius = size * CORNER
            Canvas(it).drawRoundRect(0f, 0f, size.toFloat(), size.toFloat(), radius, radius, paint)
        }
    }

    /** Enough of them to pick colours from, as 0xAARRGGBB. The same number that Flutter uses. */
    fun pixels(): IntArray {
        val scale = min(1f, COLOUR_SIZE / max(picture.width, picture.height))
        val small = Bitmap.createScaledBitmap(
            picture,
            max(1, (picture.width * scale).toInt()),
            max(1, (picture.height * scale).toInt()),
            true,
        )
        return IntArray(small.width * small.height).also {
            small.getPixels(it, 0, small.width, 0, 0, small.width, small.height)
        }
    }

    companion object {
        /** In pixels: enough for the widget at its largest, and little enough to hand to the launcher. */
        private const val SIZE = 400
        private const val CORNER = 0.125f
        private const val COLOUR_SIZE = 112f

        fun of(file: ByteArray): Cover? =
            BitmapFactory.decodeByteArray(file, 0, file.size)?.let { Cover(file, it) }
    }
}

/** Fetches covers. OkHttp for the same reason as in `YouTubeStreams`. */
object Covers {
    private const val TIMEOUT_SECONDS = 10L

    private val executor = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())
    private val client by lazy { OkHttpClient.Builder().callTimeout(TIMEOUT_SECONDS, TimeUnit.SECONDS).build() }

    /** Calls [onDone] on the main thread, with null if there is no picture at [address]. */
    fun fetch(address: String, onDone: (Cover?, IntArray?) -> Unit) = executor.execute {
        val cover = try {
            Cover.of(read(Uri.parse(address)))
        } catch (_: IOException) {
            null
        } catch (_: IllegalArgumentException) {
            null // Not an address.
        }
        val pixels = cover?.pixels()
        cover?.rounded // Not on the main thread later.
        main.post { onDone(cover, pixels) }
    }

    private fun read(address: Uri): ByteArray {
        // Saved songs have theirs on the phone.
        if (address.scheme == "file") return File(address.path!!).readBytes()
        return client.newCall(Request.Builder().url(address.toString()).build()).execute().use {
            if (!it.isSuccessful) throw IOException("No cover: ${it.code}")
            it.body.bytes()
        }
    }
}

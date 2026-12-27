package com.vasugajjar.music_player.widget

import android.content.Context
import android.util.AtomicFile
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** The song on the widget, as `launcher_widget.dart` describes it. */
data class Song(
    val title: String,
    val artist: String,
    /** The address of its cover, or null if that couldn't be loaded. */
    val cover: String?,
    val background: Int,
    /** Text and buttons on [background]. */
    val ink: Int,
    /** Whether Play would do anything. Otherwise it opens the app, which says why. */
    val canPlay: Boolean,
)

/** Keeps the last [Song] and its cover, to draw the widget while the app isn't running. */
class SongStore(context: Context) {
    // Not in backups: another phone starts with an empty home screen.
    private val folder = File(context.noBackupFilesDir, "launcher_widget")
    private val songFile = AtomicFile(File(folder, "song.json"))
    private val coverFile = AtomicFile(File(folder, "cover"))

    fun load(): Song? = try {
        val json = JSONObject(songFile.readFully().decodeToString())
        Song(
            title = json.getString("title"),
            artist = json.getString("artist"),
            cover = if (json.isNull("cover")) null else json.getString("cover"),
            background = json.getInt("background"),
            ink = json.getInt("ink"),
            canPlay = json.getBoolean("canPlay"),
        )
    } catch (_: IOException) {
        null
    } catch (_: JSONException) {
        null
    }

    fun save(song: Song) {
        val json = JSONObject()
            .put("title", song.title)
            .put("artist", song.artist)
            .put("cover", song.cover ?: JSONObject.NULL)
            .put("background", song.background)
            .put("ink", song.ink)
            .put("canPlay", song.canPlay)
        songFile.replace(json.toString().encodeToByteArray())
    }

    fun loadCover(): ByteArray? = try {
        coverFile.readFully()
    } catch (_: IOException) {
        null
    }

    fun saveCover(picture: ByteArray) = coverFile.replace(picture)

    private fun AtomicFile.replace(bytes: ByteArray) = writer.execute {
        try {
            folder.mkdirs()
            val stream = startWrite()
            try {
                stream.write(bytes)
                finishWrite(stream)
            } catch (e: IOException) {
                failWrite(stream)
            }
        } catch (_: IOException) {
            // The phone is full. The widget is right for as long as the app runs.
        }
    }

    private companion object {
        /** One after the other, and not while the app draws. */
        val writer: ExecutorService = Executors.newSingleThreadExecutor()
    }
}

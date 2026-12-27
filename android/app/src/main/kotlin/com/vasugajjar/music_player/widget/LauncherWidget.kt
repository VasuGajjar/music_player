package com.vasugajjar.music_player.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.util.LruCache
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The widget on the home screen: what it shows, and who hears of what is tapped on it. The other end is
 * `launcher_widget.dart`, which also has how the two find each other. Main thread only.
 */
object LauncherWidget {
    /** Opens the app at the player. */
    const val ACTION_OPEN = "com.vasugajjar.music_player.OPEN_PLAYER"

    // The buttons, as Dart knows them.
    const val OPEN = "open"
    const val PLAY = "play"
    const val PAUSE = "pause"
    const val NEXT = "next"
    const val PREVIOUS = "previous"

    private const val CHANNEL = "com.vasugajjar.music_player/launcher_widget"

    private class Tap(val button: String, val onDone: () -> Unit)

    /** Null while the app isn't running. */
    private var channel: MethodChannel? = null

    /** Whether Dart hears what is said on [channel]. Taps from before that wait in [early]. */
    private var attached = false
    private val early = mutableListOf<Tap>()

    private var song: Song? = null
    private var cover: Cover? = null

    /** Covers that Dart asked for, but hasn't told to show yet. */
    private val fetched = LruCache<String, Cover>(3)

    /** Only known from Dart, never from the last time: when the app is gone, nothing plays. */
    private var playing = false
    private var buffering = false

    val isAttached get() = attached

    fun connect(context: Context, messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "ready" -> {
                        result.success(null)
                        attach(context)
                    }
                    "show" -> {
                        show(context, call)
                        result.success(null)
                    }
                    "cover" -> {
                        val address = call.arguments as String
                        Covers.fetch(address) { cover, pixels ->
                            if (cover != null) fetched.put(address, cover)
                            result.success(pixels)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
        attach(context)
    }

    fun disconnect(context: Context) {
        channel = null
        attached = false
        playing = false
        buffering = false
        forgetEarlyTaps()
        redraw(context)
    }

    /** Passes a tap on to Dart, now or as soon as that listens. Calls [onDone] once Dart has dealt with it. */
    fun tap(button: String, onDone: () -> Unit = {}) {
        val tap = Tap(button, onDone)
        if (attached) send(tap) else early += tap
    }

    /** Lets go of taps that the app didn't start in time for. */
    fun forgetEarlyTaps() {
        val forgotten = early.toList()
        early.clear()
        forgotten.forEach { it.onDone() }
    }

    fun redraw(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        draw(context, manager, manager.getAppWidgetIds(ComponentName(context, LauncherWidgetProvider::class.java)))
    }

    fun draw(context: Context, manager: AppWidgetManager, ids: IntArray) {
        if (ids.isEmpty()) return
        if (song == null) restore(context)
        val views = LauncherWidgetViews(context, song, cover?.rounded, playing, buffering || LauncherWidgetService.isBusy)
        for (id in ids) manager.updateAppWidget(id, views.forSizeOf(manager.getAppWidgetOptions(id)))
    }

    /** Dart may be listening already, or start to later and get this then. */
    private fun attach(context: Context) {
        val current = channel ?: return
        if (song == null) restore(context)
        // Only a cover that is really there, or Dart wouldn't ask for it.
        val kept = song?.takeIf { cover != null }
            ?.let { mapOf("cover" to it.cover, "background" to it.background, "ink" to it.ink) }
        current.invokeMethod("attach", kept, object : Answer() {
            // Anything else means that nobody listens yet.
            override fun success(result: Any?) {
                if (current !== channel) return
                attached = true
                val taps = early.toList()
                early.clear()
                taps.forEach(::send)
            }
        })
    }

    private fun send(tap: Tap) {
        val current = channel ?: return tap.onDone()
        current.invokeMethod("tap", tap.button, object : Answer() {
            override fun success(result: Any?) = tap.onDone()
            override fun error(code: String, message: String?, details: Any?) = tap.onDone()
            override fun notImplemented() = tap.onDone()
        })
    }

    private fun show(context: Context, call: MethodCall) {
        // A colour doesn't fit into Dart's smaller kind of number, so it may arrive as either.
        fun colour(name: String) = call.argument<Number>(name)!!.toInt()
        val shown = Song(
            title = call.argument("title")!!,
            artist = call.argument("artist")!!,
            cover = call.argument("cover"),
            background = colour("background"),
            ink = colour("ink"),
            canPlay = call.argument("canPlay")!!,
        )
        playing = call.argument("playing")!!
        buffering = call.argument("waiting")!!
        if (song == null) restore(context)
        if (shown != song) {
            val store = SongStore(context)
            if (shown.cover != song?.cover || cover == null) {
                cover = shown.cover?.let(fetched::get)
                cover?.let { store.saveCover(it.file) }
            }
            store.save(shown)
            song = shown
        }
        redraw(context)
    }

    private fun restore(context: Context) {
        val store = SongStore(context)
        song = store.load()
        cover = if (song?.cover == null) null else store.loadCover()?.let(Cover::of)
    }

    /** From Dart. Does nothing unless told otherwise. */
    private abstract class Answer : MethodChannel.Result {
        override fun success(result: Any?) = Unit
        override fun error(code: String, message: String?, details: Any?) = Unit
        override fun notImplemented() = Unit
    }
}

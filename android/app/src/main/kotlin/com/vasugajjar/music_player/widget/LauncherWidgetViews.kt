package com.vasugajjar.music_player.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import com.vasugajjar.music_player.MainActivity
import com.vasugajjar.music_player.R

/** Draws the widget, in the smaller or the larger layout. Without a [song] it invites to pick one. */
class LauncherWidgetViews(
    private val context: Context,
    private val song: Song?,
    private val cover: Bitmap?,
    private val playing: Boolean,
    private val busy: Boolean,
) {
    fun forSizeOf(options: Bundle): RemoteViews {
        // Upright, a widget has the least of the widths it may get, and the most of the heights.
        val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
        return if (height >= LARGE_FROM_HEIGHT) large(width) else views(R.layout.launcher_widget_small)
    }

    /** The buttons come first, and the cover gets what is left of the [width]. */
    private fun large(width: Int) = views(R.layout.launcher_widget_large).apply {
        val room = (width - LARGE_WITHOUT_COVER).coerceIn(MIN_COVER, MAX_COVER)
        setInt(R.id.cover, "setMaxWidth", (room * context.resources.displayMetrics.density).toInt())
        setTap(R.id.previous, LauncherWidget.PREVIOUS)
        if (song != null) setInt(R.id.previous, "setColorFilter", song.ink)
    }

    private fun views(layout: Int) = RemoteViews(context.packageName, layout).apply {
        setOnClickPendingIntent(android.R.id.background, openApp())
        if (song == null) {
            setViewVisibility(R.id.buttons, View.GONE)
            return@apply
        }
        setInt(android.R.id.background, "setColorFilter", song.background)
        if (cover != null) {
            setImageViewBitmap(R.id.cover, cover)
            setInt(R.id.cover, "setColorFilter", 0)
        } else {
            setImageViewResource(R.id.cover, R.drawable.launcher_widget_note)
            setInt(R.id.cover, "setColorFilter", song.ink)
        }
        setTextViewText(R.id.title, song.title)
        setTextColor(R.id.title, song.ink)
        setTextViewText(R.id.artist, song.artist)
        setTextColor(R.id.artist, song.ink)

        setViewVisibility(R.id.buttons, View.VISIBLE)
        setImageViewResource(R.id.play, if (playing) R.drawable.launcher_widget_pause else R.drawable.launcher_widget_play)
        setContentDescription(R.id.play, context.getString(if (playing) R.string.pause else R.string.play))
        setInt(R.id.play, "setColorFilter", song.ink)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Still there to be tapped, behind the spinner.
            setInt(R.id.play, "setImageAlpha", if (busy) 0 else 255)
            setViewVisibility(R.id.busy, if (busy) View.VISIBLE else View.GONE)
            setColorStateList(R.id.busy, "setIndeterminateTintList", ColorStateList.valueOf(song.ink))
        } else {
            // The spinner can't be given a colour here, and could be dark on dark.
            setInt(R.id.play, "setImageAlpha", if (busy) 96 else 255)
        }
        when {
            playing -> setTap(R.id.play, LauncherWidget.PAUSE)
            song.canPlay -> setTap(R.id.play, LauncherWidget.PLAY)
            else -> setOnClickPendingIntent(R.id.play, openApp())
        }
        setTap(R.id.next, LauncherWidget.NEXT)
        setInt(R.id.next, "setColorFilter", song.ink)
    }

    private fun RemoteViews.setTap(view: Int, button: String) {
        // While music plays the app is certainly there to hear of it. Otherwise it may have to be started.
        val target = if (playing) LauncherWidgetProvider::class.java else LauncherWidgetService::class.java
        val intent = Intent(context, target).setAction(button)
        setOnClickPendingIntent(
            view,
            when {
                playing -> PendingIntent.getBroadcast(
                    context, 0, intent.addFlags(Intent.FLAG_RECEIVER_FOREGROUND), PendingIntent.FLAG_IMMUTABLE,
                )
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O ->
                    PendingIntent.getForegroundService(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
                else -> PendingIntent.getService(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
            },
        )
    }

    private fun openApp(): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        Intent(context, MainActivity::class.java)
            .setAction(LauncherWidget.ACTION_OPEN)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_IMMUTABLE,
    )

    private companion object {
        // In dp, to go with the layouts.
        const val LARGE_FROM_HEIGHT = 130
        const val LARGE_WITHOUT_COVER = 12 + 12 + 3 * 48 + 12
        const val MIN_COVER = 64
        const val MAX_COVER = 200
    }
}

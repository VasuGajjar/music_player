package com.vasugajjar.music_player.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Bundle

/** Where Android asks for the widget to be drawn, and where its buttons lead while music plays. */
class LauncherWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) = when (val button = intent.action) {
        LauncherWidget.PAUSE, LauncherWidget.NEXT, LauncherWidget.PREVIOUS ->
            // If the app is gone, it was killed as it played. Draw what is true now, with buttons that start it.
            if (LauncherWidget.isAttached) LauncherWidget.tap(button) else LauncherWidget.redraw(context)
        else -> super.onReceive(context, intent)
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        LauncherWidget.draw(context, manager, ids)

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) =
        LauncherWidget.draw(context, manager, intArrayOf(id))
}

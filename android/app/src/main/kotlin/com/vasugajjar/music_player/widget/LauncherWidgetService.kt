package com.vasugajjar.music_player.widget

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import com.vasugajjar.music_player.AppEngine
import com.vasugajjar.music_player.R

/**
 * Where the widget's buttons lead while nothing plays, when the app may well be gone. In the foreground, or
 * Android wouldn't let it start, nor let the music start from it. Ends when `audio_service` has taken over.
 */
class LauncherWidgetService : Service() {
    private val main = Handler(Looper.getMainLooper())

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForeground(NOTIFICATION_ID, notification())
        // Before the app starts, which takes a moment.
        isBusy = true
        LauncherWidget.redraw(this)
        val button = intent?.action
        if (button == null) {
            stopSelf(startId)
        } else {
            AppEngine.start(this)
            LauncherWidget.tap(button) { stopSelf(startId) }
            main.postDelayed({ stopSelf(startId) }, PATIENCE_MILLIS)
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        main.removeCallbacksAndMessages(null)
        isBusy = false
        LauncherWidget.forgetEarlyTaps()
        LauncherWidget.redraw(this)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun notification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // The one that audio_service makes, in case this is first.
            val channel = NotificationChannel(PLAYBACK_CHANNEL, "Playback", NotificationManager.IMPORTANCE_LOW)
            channel.setShowBadge(false)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
            Notification.Builder(this, PLAYBACK_CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(R.drawable.ic_stat_music)
            .setContentTitle(getString(R.string.launcher_widget_starting))
            .build()
    }

    companion object {
        /** Whether a tap is being dealt with. */
        var isBusy = false
            private set

        private const val NOTIFICATION_ID = 1
        private const val PLAYBACK_CHANNEL = "com.vasugajjar.music_player.playback"

        /** How long a song may take to start before this gives up on it. */
        private const val PATIENCE_MILLIS = 30_000L
    }
}

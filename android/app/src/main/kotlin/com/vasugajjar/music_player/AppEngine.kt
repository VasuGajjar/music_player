package com.vasugajjar.music_player

import android.content.Context
import com.ryanheise.audioservice.AudioServicePlugin
import com.vasugajjar.music_player.widget.LauncherWidget
import io.flutter.embedding.engine.FlutterEngine

/** What runs the Dart side of the app. There is one, with or without a screen. */
object AppEngine {
    private var prepared: FlutterEngine? = null

    /** Starts the app without a screen, unless it runs already. */
    fun start(context: Context) = prepare(context, AudioServicePlugin.getFlutterEngine(context))

    /** Offers [engine] what Dart needs from this side. */
    fun prepare(context: Context, engine: FlutterEngine) {
        if (engine === prepared) return
        prepared = engine
        // The engine outlives activities and services, so nothing here may hold on to them.
        val app = context.applicationContext
        val messenger = engine.dartExecutor.binaryMessenger
        YouTubeStreams.register(messenger)
        LauncherWidget.connect(app, messenger)
        engine.addEngineLifecycleListener(object : FlutterEngine.EngineLifecycleListener {
            override fun onPreEngineRestart() = Unit

            override fun onEngineWillDestroy() {
                if (engine !== prepared) return
                prepared = null
                LauncherWidget.disconnect(app)
            }
        })
    }
}

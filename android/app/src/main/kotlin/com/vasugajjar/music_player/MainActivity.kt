package com.vasugajjar.music_player

import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import com.vasugajjar.music_player.widget.LauncherWidget
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AppEngine.prepare(this, flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        val intent = intent
        super.onCreate(savedInstanceState)
        // Android may bring the app back with the intent from last time. That tap is long over.
        val isOld = savedInstanceState != null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!isOld) passOn(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        passOn(intent)
    }

    private fun passOn(intent: Intent) {
        if (intent.action == LauncherWidget.ACTION_OPEN) LauncherWidget.tap(LauncherWidget.OPEN)
    }
}

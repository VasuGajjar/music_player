package com.vasugajjar.music_player

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    // The engine outlives this activity while music plays, so nothing here may hold on to `this`.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        YouTubeStreams.register(flutterEngine.dartExecutor.binaryMessenger)
    }
}

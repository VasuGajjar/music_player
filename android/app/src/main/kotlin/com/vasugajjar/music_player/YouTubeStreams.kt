package com.vasugajjar.music_player

import android.net.Uri
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import okhttp3.OkHttpClient
import okhttp3.RequestBody.Companion.toRequestBody
import org.schabi.newpipe.extractor.MediaFormat
import org.schabi.newpipe.extractor.NewPipe
import org.schabi.newpipe.extractor.ServiceList
import org.schabi.newpipe.extractor.downloader.Downloader
import org.schabi.newpipe.extractor.downloader.Request
import org.schabi.newpipe.extractor.downloader.Response
import org.schabi.newpipe.extractor.exceptions.ContentNotAvailableException
import org.schabi.newpipe.extractor.exceptions.ReCaptchaException
import org.schabi.newpipe.extractor.services.youtube.YoutubeParsingHelper
import org.schabi.newpipe.extractor.stream.AudioStream
import org.schabi.newpipe.extractor.stream.AudioTrackType
import org.schabi.newpipe.extractor.stream.DeliveryMethod
import java.io.IOException
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Finds where a song's audio can be streamed from, the way NewPipe does: NewPipeExtractor talks to
 * YouTube, we only supply the HTTP client. Everything else about YouTube lives in Dart.
 */
object YouTubeStreams {
    private const val CHANNEL = "com.vasugajjar.music_player/youtube_streams"
    private const val TIMEOUT_SECONDS = 10L

    private val executor = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())

    fun register(messenger: BinaryMessenger) {
        NewPipe.init(Http)
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method != "resolve") return@setMethodCallHandler result.notImplemented()
            val videoId = call.arguments as String
            // The extractor blocks on the network, so keep it off the UI thread.
            executor.execute {
                try {
                    val stream = resolve(videoId)
                    main.post { result.success(stream) }
                } catch (e: Exception) {
                    main.post { result.error(codeOf(e), e.message ?: e.javaClass.simpleName, null) }
                }
            }
        }
    }

    /** The codes `NewPipeStreamResolver` understands. */
    private fun codeOf(e: Exception) = when (e) {
        is ContentNotAvailableException -> "unavailable"
        is ReCaptchaException -> "blocked"
        is IOException -> "network"
        else -> "extractor"
    }

    private fun resolve(videoId: String): Map<String, Any?> {
        val extractor = ServiceList.YouTube.getStreamExtractor("https://www.youtube.com/watch?v=$videoId")
        extractor.fetchPage()
        // M4A plays everywhere, and one format means a resumed song always continues the same file.
        val stream = extractor.audioStreams
            .filter { it.isUrl && it.deliveryMethod == DeliveryMethod.PROGRESSIVE_HTTP && it.format == MediaFormat.M4A }
            .filter { it.audioTrackType == null || it.audioTrackType == AudioTrackType.ORIGINAL }
            .maxByOrNull(AudioStream::getAverageBitrate)
            ?: throw ContentNotAvailableException("No audio stream for $videoId")
        return mapOf(
            "url" to stream.content,
            "headers" to headersFor(stream.content),
            "itag" to stream.itag,
            "contentLength" to stream.itagItem?.contentLength,
            "durationMs" to stream.itagItem?.approxDurationMs,
        )
    }

    /** What YouTube's servers expect with [url], by the `c=` client it was made for, as in NewPipe's player. */
    private fun headersFor(url: String): Map<String, String> = when (Uri.parse(url).getQueryParameter("c")) {
        "VISIONOS" -> mapOf("User-Agent" to YoutubeParsingHelper.getVisionOsUserAgent(null))
        "WEB" -> mapOf(
            "User-Agent" to Http.USER_AGENT,
            "Origin" to "https://www.youtube.com",
            "Referer" to "https://www.youtube.com/",
        )
        else -> mapOf("User-Agent" to Http.USER_AGENT)
    }

    /**
     * The counterpart of NewPipe's `DownloaderImpl`. OkHttp tries IPv4 and IPv6 side by side; Android's own
     * client would wait for a dead IPv6 connection to time out first, for every server.
     */
    private object Http : Downloader() {
        const val USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:153.0) Gecko/20100101 Firefox/153.0"

        private val client = OkHttpClient.Builder()
            .connectTimeout(TIMEOUT_SECONDS, TimeUnit.SECONDS)
            .readTimeout(TIMEOUT_SECONDS, TimeUnit.SECONDS)
            .build()

        override fun execute(request: Request): Response {
            val builder = okhttp3.Request.Builder()
                .url(request.url())
                .method(request.httpMethod(), request.dataToSend()?.toRequestBody())
                .header("User-Agent", USER_AGENT)
            // The extractor's own headers replace ours, such as a client's user agent.
            request.headers().forEach { (name, values) ->
                builder.removeHeader(name)
                values.forEach { builder.addHeader(name, it) }
            }
            return client.newCall(builder.build()).execute().use {
                if (it.code == 429) throw ReCaptchaException("YouTube asked for a captcha", request.url())
                Response(it.code, it.message, it.headers.toMultimap(), it.body.string(), it.request.url.toString())
            }
        }
    }
}

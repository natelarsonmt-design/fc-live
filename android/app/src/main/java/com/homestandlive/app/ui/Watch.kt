package com.homestandlive.app.ui

import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.view.ViewGroup
import android.webkit.JavascriptInterface
import android.webkit.WebChromeClient
import android.webkit.WebView
import androidx.annotation.OptIn
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CastConnected
import androidx.compose.material.icons.filled.PlayArrow
import androidx.browser.customtabs.CustomTabsIntent
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import com.homestandlive.app.cast.Cast
import com.homestandlive.app.cast.rememberCastSession
import com.homestandlive.app.data.YouTubeLookup
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import java.net.URI

/**
 * The video area at the top of a game page. Watch plays at once, whatever
 * the link:
 * - a direct HLS stream plays inline in ExoPlayer, or on the TV when a Cast
 *   device is connected (connecting mid-game moves it to the TV);
 * - a YouTube video plays in YouTube's official embedded player;
 * - a YouTube channel link plays the game's broadcast on that channel,
 *   looked up as soon as the page opens; if none fits (or the school
 *   doesn't allow embedding) the YouTube app opens on its own;
 * - a streaming network's page (subscription sites, ESPN) opens straight
 *   away in an in-app browser tab, where the viewer's login lives.
 *
 * [autoPlay] starts it as the page opens (the Watch button on Home).
 * [fullScreen] fills the screen instead of a 16:9 card (the phone turned
 * sideways); [onVideo] tells the page whether a video is showing here.
 */
@Composable
fun VideoArea(game: Game, autoPlay: Boolean = false, fullScreen: Boolean = false, onVideo: (Boolean) -> Unit = {}) {
    val ctx = LocalContext.current
    val castSession by rememberCastSession()
    var playing by rememberSaveable(game.id) { mutableStateOf(false) }
    var onTv by rememberSaveable(game.id) { mutableStateOf(false) }
    val hls = game.hlsURL
    val channel = remember(game.videoURL) { YouTubeLookup.channelURL(game.videoURL) }
    var found by remember(game.id) { mutableStateOf<String?>(null) }
    var looked by remember(game.id) { mutableStateOf(channel == null) }
    var embedFailed by remember(game.id) { mutableStateOf(false) }
    val videoID = youTubeVideoID(game.videoURL) ?: found
    var startAt by remember(game.id) { mutableStateOf<Int?>(null) }
    var timed by remember(game.id) { mutableStateOf(false) }

    // Find the channel's broadcast of this game before Watch is tapped.
    LaunchedEffect(game.id, channel, game.status) {
        if (channel == null || hls != null) return@LaunchedEffect
        YouTubeLookup.find(game)?.let { found = it }
        looked = true
    }

    // A doubleheader's second game, in a stream carrying both: start at its tip.
    LaunchedEffect(game.id, videoID, game.status) {
        timed = false
        startAt = videoID?.let { YouTubeLookup.startOffset(it, game) }
        timed = true
    }

    // Connecting to a TV while a stream plays here sends it there (AirPlay-style).
    LaunchedEffect(castSession, playing) {
        if (castSession == null) onTv = false
        else if (playing && hls != null && !onTv) onTv = Cast.play(ctx, game, hls)
    }

    // No broadcast to embed: hand straight to YouTube, no extra tap.
    LaunchedEffect(playing, looked, videoID, embedFailed) {
        if (!playing || hls != null) return@LaunchedEffect
        if (embedFailed && videoID != null) openExternal(ctx, "https://www.youtube.com/watch?v=$videoID")
        else if (videoID == null && looked) game.videoURL?.let { openExternal(ctx, it) }
    }

    fun watch() {
        when {
            hls != null -> {
                if (castSession != null) onTv = Cast.play(ctx, game, hls)
                playing = true
            }
            videoID != null || channel != null -> playing = true
            else -> game.videoURL?.let { openInApp(ctx, it) }
        }
    }
    LaunchedEffect(game.id) { if (autoPlay) watch() }

    // A WebView inside a rounded Compose clip is drawn into an offscreen
    // layer, which some GPUs leave blank (sound, no picture). The embed
    // rounds its own corners in CSS instead.
    val showingTv = onTv && castSession != null
    val embedding = playing && hls == null && videoID != null && !embedFailed && !showingTv
    val showingVideo = playing && !showingTv && (hls != null || (videoID != null && !embedFailed))
    val report by rememberUpdatedState(onVideo)
    LaunchedEffect(showingVideo) { report(showingVideo) }
    Box(
        modifier = when {
            fullScreen -> Modifier.fillMaxSize().background(Color.Black)
            embedding -> Modifier.fillMaxWidth().aspectRatio(16f / 9f)
            else -> Modifier.fillMaxWidth().aspectRatio(16f / 9f).clip(RoundedCornerShape(16.dp))
        },
    ) {
        when {
            onTv && castSession != null -> PlayingOnTv(Cast.deviceName(ctx)) { onTv = false; playing = true }
            playing && hls != null -> InlinePlayer(hls)
            playing && videoID != null && !embedFailed && !timed -> Finding()
            playing && videoID != null && !embedFailed -> YouTubeEmbed(videoID, startAt) { embedFailed = true }
            playing && !looked -> Finding()
            playing -> YouTubeHandoff(game)
            else -> Poster(game, ::watch)
        }
    }
}

/** True while a game's video fills the screen, so the tab bar steps aside. */
object VideoFullScreen {
    var on by mutableStateOf(false)
}

/** Turning the phone sideways while a video plays: the video fills the
 *  screen (status and navigation bars hidden, a swipe brings them back);
 *  upright again, or leaving the page, puts everything back. */
@Composable
fun FullScreenVideo(on: Boolean) {
    val view = LocalView.current
    DisposableEffect(on) {
        val window = view.context.findActivity()?.window
        val bars = window?.let { WindowCompat.getInsetsController(it, view) }
        if (on) {
            bars?.systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            bars?.hide(WindowInsetsCompat.Type.systemBars())
        }
        VideoFullScreen.on = on
        onDispose {
            if (on) {
                bars?.show(WindowInsetsCompat.Type.systemBars())
                VideoFullScreen.on = false
            }
        }
    }
}

private fun android.content.Context.findActivity(): android.app.Activity? {
    var c: android.content.Context? = this
    while (c is android.content.ContextWrapper) {
        if (c is android.app.Activity) return c
        c = c.baseContext
    }
    return null
}

@Composable
private fun Finding() {
    Box(Modifier.fillMaxSize().background(Color.Black), contentAlignment = Alignment.Center) {
        CircularProgressIndicator(color = HS.gold)
    }
}

@Composable
private fun Poster(game: Game, onWatch: () -> Unit) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(14.dp, Alignment.CenterVertically),
        modifier = Modifier.fillMaxSize().background(HS.heroWash(game.home.school.color)),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(18.dp)) {
            SchoolBadge(game.away.school, 48.dp)
            Text("at", color = Color.White.copy(alpha = 0.6f), fontWeight = FontWeight.SemiBold)
            SchoolBadge(game.home.school, 48.dp)
        }
        Button(onClick = onWatch, colors = ButtonDefaults.buttonColors(containerColor = HS.gold, contentColor = Color.Black)) {
            Icon(Icons.Filled.PlayArrow, null)
            Text(if (game.status == GameStatus.LIVE) "Watch Live" else "Watch", fontWeight = FontWeight.Bold)
        }
    }
}

@Composable
private fun PlayingOnTv(device: String?, onPlayHere: () -> Unit) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterVertically),
        modifier = Modifier.fillMaxSize().background(Color.Black).padding(16.dp),
    ) {
        Icon(Icons.Filled.CastConnected, null, tint = HS.gold, modifier = Modifier.size(40.dp))
        Text("Playing on ${device ?: "your TV"}", fontWeight = FontWeight.Bold)
        Text("Scores and stats stay here.", color = HS.textSecondary, fontSize = 13.sp)
        OutlinedButton(onClick = onPlayHere) { Text("Play on this phone") }
    }
}

@OptIn(UnstableApi::class)
@Composable
private fun InlinePlayer(url: String) {
    val ctx = LocalContext.current
    val player = remember(url) {
        ExoPlayer.Builder(ctx).build().apply {
            setMediaItem(MediaItem.fromUri(url))
            prepare()
            playWhenReady = true
        }
    }
    DisposableEffect(player) { onDispose { player.release() } }
    AndroidView(
        modifier = Modifier.fillMaxSize().background(Color.Black),
        factory = { c ->
            PlayerView(c).apply {
                this.player = player
                layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
                setShowBuffering(PlayerView.SHOW_BUFFERING_WHEN_PLAYING)
            }
        },
    )
}

/** YouTube's official embedded player in a WebView, playing as it loads.
 *  [onFail] runs when YouTube refuses the embed (embedding turned off,
 *  private or removed video). */
@SuppressLint("SetJavaScriptEnabled", "JavascriptInterface")
@Composable
private fun YouTubeEmbed(videoID: String, startAt: Int?, onFail: () -> Unit) {
    val fail by rememberUpdatedState(onFail)
    AndroidView(
        modifier = Modifier.fillMaxSize().background(Color.Black),
        factory = { c ->
            WebView(c).apply {
                settings.javaScriptEnabled = true
                settings.domStorageEnabled = true
                settings.mediaPlaybackRequiresUserGesture = false
                webChromeClient = WebChromeClient()
                setBackgroundColor(android.graphics.Color.TRANSPARENT)
                addJavascriptInterface(object {
                    @JavascriptInterface
                    fun failed(@Suppress("UNUSED_PARAMETER") code: Int) {
                        Handler(Looper.getMainLooper()).post { fail() }
                    }
                }, "HS")
                // An https origin gives the embed the referrer YouTube requires.
                loadDataWithBaseURL("https://homestandlive.com", youTubePage(videoID, startAt), "text/html", "utf-8", null)
            }
        },
        onRelease = { it.destroy() },
    )
}

@Composable
private fun YouTubeHandoff(game: Game) {
    val ctx = LocalContext.current
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(12.dp, Alignment.CenterVertically),
        modifier = Modifier.fillMaxSize().background(Color.Black).padding(20.dp),
    ) {
        Text(
            "This game streams on ${game.home.school.name}'s YouTube channel.",
            textAlign = TextAlign.Center,
            color = Color.White.copy(alpha = 0.85f),
            fontSize = 14.sp,
        )
        game.videoURL?.let { url ->
            Button(
                onClick = { openExternal(ctx, url) },
                colors = ButtonDefaults.buttonColors(containerColor = HS.live, contentColor = Color.White),
            ) { Text("Open in YouTube", fontWeight = FontWeight.Bold) }
        }
        Text("The YouTube app can cast it to your TV, too.", color = HS.textSecondary, fontSize = 12.sp)
    }
}

fun openExternal(ctx: android.content.Context, url: String) {
    try {
        ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    } catch (_: ActivityNotFoundException) {
    }
}

/** A web page in an in-app browser tab (Custom Tab), the way social apps
 *  open links; the system browser when no browser supports tabs. */
fun openInApp(ctx: android.content.Context, url: String) {
    try {
        val tab = CustomTabsIntent.Builder().setShowTitle(true).build()
        if (ctx !is android.app.Activity) tab.intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        tab.launchUrl(ctx, Uri.parse(url))
    } catch (_: Exception) {
        openExternal(ctx, url)
    }
}

/** YouTube's IFrame player: starts playing when ready, and tells the app
 *  (HS.failed on Android, the "hs" message handler on iOS) when it can't.
 *  [start] seconds in, for a doubleheader's second game. */
fun youTubePage(id: String, start: Int? = null) = """
    <!doctype html><html><head>
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <style>html,body{margin:0;height:100%;background:transparent}
    #player{position:absolute;inset:0;width:100%;height:100%;border:0;border-radius:16px;background:#000}</style>
    </head><body>
    <div id="player"></div>
    <script>
    function failed(code) {
      if (window.HS) HS.failed(code);
      else if (window.webkit && webkit.messageHandlers.hs) webkit.messageHandlers.hs.postMessage(code);
    }
    function onYouTubeIframeAPIReady() {
      new YT.Player('player', {
        videoId: '$id',
        width: '100%', height: '100%',
        playerVars: { playsinline: 1, autoplay: 1, rel: 0, start: ${start ?: 0} },
        events: {
          onReady: function (e) { e.target.playVideo(); },
          onError: function (e) { failed(e.data); }
        }
      });
    }
    </script>
    <script src="https://www.youtube.com/iframe_api" onerror="failed(0)"></script>
    </body></html>
""".trimIndent()

/** The 11-character video id from watch, youtu.be, live, embed and shorts
 *  links; null for channel pages. */
fun youTubeVideoID(url: String?): String? {
    if (url == null) return null
    val uri = runCatching { URI(url) }.getOrNull() ?: return null
    val host = uri.host?.lowercase() ?: return null
    val parts = (uri.path ?: "").split("/").filter { it.isNotEmpty() }
    val candidate = when {
        host.endsWith("youtu.be") -> parts.firstOrNull()
        host.endsWith("youtube.com") || host.endsWith("youtube-nocookie.com") ->
            uri.rawQuery?.split("&")?.firstOrNull { it.startsWith("v=") }?.removePrefix("v=")
                ?: if (parts.size >= 2 && parts[0] in setOf("live", "embed", "shorts")) parts[1] else null
        else -> null
    } ?: return null
    return candidate.takeIf { id -> id.length == 11 && id.all { it.isLetterOrDigit() && it.code < 128 || it == '-' || it == '_' } }
}

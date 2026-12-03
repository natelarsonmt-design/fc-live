package com.homestandlive.app.ui

import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.view.ViewGroup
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
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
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
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import java.net.URI

/**
 * The video area at the top of a game page:
 * - a direct HLS stream plays inline in ExoPlayer, or on the TV when a Cast
 *   device is connected (connecting mid-game moves it to the TV);
 * - a YouTube broadcast plays in YouTube's official embedded player;
 * - anything else (a channel page with no single video) opens in YouTube,
 *   which can cast it to the TV itself.
 */
@Composable
fun VideoArea(game: Game) {
    val ctx = LocalContext.current
    val castSession by rememberCastSession()
    var playing by rememberSaveable(game.id) { mutableStateOf(false) }
    var onTv by rememberSaveable(game.id) { mutableStateOf(false) }
    val hls = game.hlsURL

    // Connecting to a TV while a stream plays here sends it there (AirPlay-style).
    LaunchedEffect(castSession, playing) {
        if (castSession == null) onTv = false
        else if (playing && hls != null && !onTv) onTv = Cast.play(ctx, game, hls)
    }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .aspectRatio(16f / 9f)
            .clip(RoundedCornerShape(16.dp)),
    ) {
        when {
            onTv && castSession != null -> PlayingOnTv(Cast.deviceName(ctx)) { onTv = false; playing = true }
            playing && hls != null -> InlinePlayer(hls)
            playing && youTubeVideoID(game.videoURL) != null -> YouTubeEmbed(youTubeVideoID(game.videoURL)!!)
            playing -> YouTubeHandoff(game)
            else -> Poster(game) {
                if (hls != null && castSession != null) onTv = Cast.play(ctx, game, hls)
                playing = true
            }
        }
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

/** YouTube's official embedded player in a WebView. */
@SuppressLint("SetJavaScriptEnabled")
@Composable
private fun YouTubeEmbed(videoID: String) {
    AndroidView(
        modifier = Modifier.fillMaxSize().background(Color.Black),
        factory = { c ->
            WebView(c).apply {
                settings.javaScriptEnabled = true
                settings.domStorageEnabled = true
                settings.mediaPlaybackRequiresUserGesture = false
                webChromeClient = WebChromeClient()
                setBackgroundColor(android.graphics.Color.BLACK)
                // An https origin gives the embed the referrer YouTube requires.
                loadDataWithBaseURL("https://homestandlive.com", youTubePage(videoID), "text/html", "utf-8", null)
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

fun youTubePage(id: String) = """
    <!doctype html><html><head>
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <style>html,body{margin:0;height:100%;background:#000}
    iframe{position:absolute;inset:0;width:100%;height:100%;border:0}</style>
    </head><body>
    <iframe src="https://www.youtube.com/embed/$id?playsinline=1&autoplay=1&rel=0"
      allow="autoplay; encrypted-media; picture-in-picture; fullscreen"
      referrerpolicy="strict-origin-when-cross-origin" allowfullscreen></iframe>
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

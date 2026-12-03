package com.homestandlive.app.cast

import android.content.Context
import android.view.ContextThemeWrapper
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.mediarouter.app.MediaRouteButton
import com.google.android.gms.cast.CastMediaControlIntent
import com.google.android.gms.cast.MediaInfo
import com.google.android.gms.cast.MediaLoadRequestData
import com.google.android.gms.cast.MediaMetadata
import com.google.android.gms.cast.framework.CastButtonFactory
import com.google.android.gms.cast.framework.CastContext
import com.google.android.gms.cast.framework.CastOptions
import com.google.android.gms.cast.framework.CastSession
import com.google.android.gms.cast.framework.OptionsProvider
import com.google.android.gms.cast.framework.SessionManagerListener
import com.google.android.gms.cast.framework.SessionProvider
import com.homestandlive.app.R
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.ui.HS

// Google Cast is the Android side of the iPhone app's AirPlay: start a game
// on the phone, send it to the TV (Chromecast, Google TV, Cast-enabled TVs),
// and keep the score, line score and stats in your hand.
//
// Direct HLS streams play on the TV through Google's Default Media Receiver,
// so there is no receiver app to host. YouTube broadcasts cast from the
// YouTube app, which the game page hands off to.

/** Named in AndroidManifest.xml; Cast reads it at startup. */
class CastOptionsProvider : OptionsProvider {
    override fun getCastOptions(context: Context): CastOptions =
        CastOptions.Builder()
            .setReceiverApplicationId(CastMediaControlIntent.DEFAULT_MEDIA_RECEIVER_APPLICATION_ID)
            .build()

    override fun getAdditionalSessionProviders(context: Context): List<SessionProvider>? = null
}

object Cast {
    /** Null on devices without Google Play services (Cast unavailable). */
    @Suppress("DEPRECATION")
    fun context(ctx: Context): CastContext? = runCatching { CastContext.getSharedInstance(ctx) }.getOrNull()

    fun session(ctx: Context): CastSession? =
        context(ctx)?.sessionManager?.currentCastSession?.takeIf { it.isConnected }

    /** Starts `url` on the connected TV. Returns false when nothing is connected. */
    fun play(ctx: Context, game: Game, url: String): Boolean {
        val client = session(ctx)?.remoteMediaClient ?: return false
        val meta = MediaMetadata(MediaMetadata.MEDIA_TYPE_GENERIC).apply {
            putString(MediaMetadata.KEY_TITLE, game.longTitle)
            putString(MediaMetadata.KEY_SUBTITLE, game.postseason ?: game.sport.title)
        }
        val info = MediaInfo.Builder(url)
            .setStreamType(if (game.status == GameStatus.LIVE) MediaInfo.STREAM_TYPE_LIVE else MediaInfo.STREAM_TYPE_BUFFERED)
            .setContentType(if (url.contains(".m3u8")) "application/x-mpegURL" else "video/mp4")
            .setMetadata(meta)
            .build()
        client.load(MediaLoadRequestData.Builder().setMediaInfo(info).setAutoplay(true).build())
        return true
    }

    fun deviceName(ctx: Context): String? = session(ctx)?.castDevice?.friendlyName
}

/** The connected Cast session, updated as the user connects and disconnects. */
@Composable
fun rememberCastSession(): State<CastSession?> {
    val ctx = LocalContext.current
    val state = remember { mutableStateOf(Cast.session(ctx)) }
    DisposableEffect(Unit) {
        val manager = Cast.context(ctx)?.sessionManager
        val listener = object : SessionManagerListener<CastSession> {
            private fun sync() { state.value = Cast.session(ctx) }
            override fun onSessionStarting(session: CastSession) = sync()
            override fun onSessionStarted(session: CastSession, sessionId: String) = sync()
            override fun onSessionStartFailed(session: CastSession, error: Int) = sync()
            override fun onSessionEnding(session: CastSession) = sync()
            override fun onSessionEnded(session: CastSession, error: Int) { state.value = null }
            override fun onSessionResuming(session: CastSession, sessionId: String) = sync()
            override fun onSessionResumed(session: CastSession, wasSuspended: Boolean) = sync()
            override fun onSessionResumeFailed(session: CastSession, error: Int) = sync()
            override fun onSessionSuspended(session: CastSession, reason: Int) = sync()
        }
        manager?.addSessionManagerListener(listener, CastSession::class.java)
        onDispose { manager?.removeSessionManagerListener(listener, CastSession::class.java) }
    }
    return state
}

/** The system Cast button; opens Google's device picker. */
@Composable
fun CastButton(modifier: Modifier = Modifier) {
    AndroidView(
        modifier = modifier.size(40.dp),
        factory = { ctx ->
            MediaRouteButton(ContextThemeWrapper(ctx, R.style.Theme_Homestand)).apply {
                runCatching { CastButtonFactory.setUpMediaRouteButton(ctx.applicationContext, this) }
                setAlwaysVisible(true)
            }
        },
    )
}

/** "Watch here or cast to your TV" strip with the Cast button built in. */
@Composable
fun CastHint(
    text: String = "Watch here, or cast the game to your TV. Scores and stats stay on your phone.",
    modifier: Modifier = Modifier,
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(HS.surface)
            .padding(12.dp),
    ) {
        Box(Modifier.clip(CircleShape).background(HS.sky.copy(alpha = 0.25f)), contentAlignment = Alignment.Center) {
            CastButton()
        }
        Text(text, color = HS.textSecondary, fontSize = 13.sp, modifier = Modifier.weight(1f))
    }
}

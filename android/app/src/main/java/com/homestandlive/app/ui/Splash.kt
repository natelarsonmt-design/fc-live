package com.homestandlive.app.ui

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.provider.Settings
import android.view.HapticFeedbackConstants
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.EaseIn
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.R
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * Launch: the logo punches in, then a bass boom (with a heavy haptic) as the
 * camera zooms through the home plate into Home. Same motion and sound as
 * the iPhone app (iOS/HomestandApp.swift PhoneSplash). The boom follows the
 * ringer: silent and vibrate modes skip it. "Remove animations" skips the zoom.
 */
@Composable
fun LaunchSplash(done: () -> Unit) {
    val ctx = LocalContext.current
    val view = LocalView.current
    val reduceMotion = remember { animationsOff(ctx) }
    val shown = remember { Animatable(0f) }
    val zoom = remember { Animatable(0f) }

    LaunchedEffect(Unit) {
        val boom = LaunchBoom(ctx)
        launch { shown.animateTo(1f, spring(dampingRatio = 0.75f, stiffness = Spring.StiffnessLow)) }
        delay(950)
        boom.play()
        view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        zoom.animateTo(1f, tween(if (reduceMotion) 350 else 700, easing = EaseIn))
        delay(50)
        done()
    }

    val z = zoom.value
    Box(
        contentAlignment = Alignment.Center,
        modifier = Modifier
            .fillMaxSize()
            .graphicsLayer { alpha = 1f - z }
            .background(HS.background),
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(18.dp),
            modifier = Modifier
                .padding(horizontal = 24.dp)
                .graphicsLayer {
                    val s = shown.value
                    val punch = 0.82f + 0.18f * s
                    val scale = if (reduceMotion) punch else punch + z * 21f
                    scaleX = scale
                    scaleY = scale
                    alpha = s.coerceIn(0f, 1f)
                    transformOrigin = TransformOrigin(0.14f, 0.42f)
                },
        ) {
            BrandLockup(height = 64.dp)
            Text(
                Brand.TAGLINE.uppercase(),
                color = HS.textSecondary,
                fontSize = 11.sp,
                fontWeight = FontWeight.SemiBold,
                letterSpacing = 2.sp,
                modifier = Modifier.graphicsLayer { alpha = 1f - z },
            )
        }
    }
}

private fun animationsOff(ctx: Context): Boolean =
    Settings.Global.getFloat(ctx.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f

/** The opening boom (res/raw/boom.m4a, the same file as the iPhone app). */
private class LaunchBoom(private val ctx: Context) {
    private val player: MediaPlayer? = runCatching {
        val audio = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return@runCatching null
        MediaPlayer.create(
            ctx, R.raw.boom,
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build(),
            audio.generateAudioSessionId(),
        )
    }.getOrNull()

    fun play() {
        val p = player ?: return
        p.setOnCompletionListener { it.release() }
        runCatching { p.start() }
    }
}

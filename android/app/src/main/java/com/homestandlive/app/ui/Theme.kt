package com.homestandlive.app.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.R
import com.homestandlive.app.model.School

// Port of Shared/Theme.swift: the Homestand brand and the navy + gold look.

object Brand {
    const val NAME = "Homestand Live"
    const val WORDMARK_LEAD = "Homestand"
    const val WORDMARK_ACCENT = "LIVE"
    const val TAGLINE = "Small-college sports, wherever you watch"

    const val DISCLAIMER =
        "Homestand Live is an independent app. It is not affiliated with, endorsed by, " +
            "or sponsored by the NAIA, any athletic conference, or any member school. " +
            "School names identify the teams; schedules, scores and stats come from " +
            "publicly available sources."
}

object HS {
    val background = Color(0xFF0B1220)
    val gold = Color(0xFFF2B01E)
    val sky = Color(0xFF4FA3E3)
    val live = Color(0xFFE5484D)
    val stamp = Color(0xFFD42A3A)
    val surface = Color.White.copy(alpha = 0.08f)
    val textSecondary = Color.White.copy(alpha = 0.65f)

    /** Hero wash tinted by the featured game's home school color. */
    fun heroWash(base: Color) = Brush.verticalGradient(
        listOf(base.copy(alpha = 0.85f), base.copy(alpha = 0.45f), background)
    )
}

fun hexColor(hex: String): Color {
    val v = hex.removePrefix("#").toLongOrNull(16) ?: 0x3D4759
    return Color(0xFF000000 or (v and 0xFFFFFF))
}

val School.color get() = hexColor(colorHex)

@Composable
fun HomestandTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = HS.gold,
            onPrimary = Color.Black,
            secondary = HS.sky,
            background = HS.background,
            onBackground = Color.White,
            surface = HS.background,
            onSurface = Color.White,
            surfaceVariant = Color(0xFF1A2232),
            onSurfaceVariant = HS.textSecondary,
            surfaceContainer = Color(0xFF111A2B),
            error = HS.live,
        ),
    ) {
        // Text and icons default to white everywhere, not only inside a
        // Material Surface (the conference wheel has none, so its titles
        // came out black).
        CompositionLocalProvider(LocalContentColor provides Color.White, content = content)
    }
}

/** School monogram badge (stand-in for licensed logos, as on Apple). */
@Composable
fun SchoolBadge(school: School, size: Dp = 72.dp) {
    val c = school.color
    Box(
        modifier = Modifier
            .size(size)
            .clip(CircleShape)
            .background(Brush.linearGradient(listOf(c, c.copy(alpha = 0.65f))))
            .border(maxOf(1.dp, size / 36), Color.White.copy(alpha = 0.25f), CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = school.abbreviation.take(4),
            color = Color.White,
            fontWeight = FontWeight.Black,
            fontSize = (size.value * 0.25f).sp,
            maxLines = 1,
            textAlign = TextAlign.Center,
            modifier = Modifier.padding(horizontal = size * 0.08f),
        )
    }
}

@Composable
fun LiveTag() {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(4.dp),
        modifier = Modifier
            .clip(RoundedCornerShape(5.dp))
            .background(HS.live)
            .padding(horizontal = 7.dp, vertical = 3.dp),
    ) {
        Box(Modifier.size(6.dp).clip(CircleShape).background(Color.White))
        Text("LIVE", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Black, letterSpacing = 1.sp)
    }
}

/** The gold home-plate mark (tools/make-brand-art.ps1, same as the icon). */
@Composable
fun BrandMark(size: Dp = 64.dp) {
    Image(
        painter = painterResource(R.drawable.brand_mark),
        contentDescription = Brand.NAME,
        modifier = Modifier.size(size),
    )
}

/** Mark + "HomestandLIVE" wordmark: white Homestand, stamp-red LIVE. */
@Composable
fun BrandLockup(height: Dp = 60.dp, modifier: Modifier = Modifier) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = modifier.semantics(mergeDescendants = true) { contentDescription = Brand.NAME },
    ) {
        BrandMark(height * 1.1f)
        Spacer(Modifier.width(height * 0.22f))
        Text(
            buildAnnotatedString {
                withStyle(SpanStyle(color = Color.White)) { append(Brand.WORDMARK_LEAD) }
                withStyle(SpanStyle(color = HS.stamp)) { append(Brand.WORDMARK_ACCENT) }
            },
            fontSize = (height.value * 0.5f).sp,
            fontWeight = FontWeight.Black,
            maxLines = 1,
        )
    }
}

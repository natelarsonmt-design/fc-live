package com.homestandlive.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.BeachAccess
import androidx.compose.material.icons.filled.DirectionsRun
import androidx.compose.material.icons.filled.EmojiEvents
import androidx.compose.material.icons.filled.SportsMma
import androidx.compose.material.icons.filled.SportsBaseball
import androidx.compose.material.icons.filled.SportsBasketball
import androidx.compose.material.icons.filled.SportsFootball
import androidx.compose.material.icons.filled.SportsGolf
import androidx.compose.material.icons.filled.SportsSoccer
import androidx.compose.material.icons.filled.SportsVolleyball
import androidx.compose.material.icons.filled.Tv
import androidx.compose.material.icons.filled.WifiOff
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.data.AppState
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.Sport
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

// Small pieces shared by the phone screens (port of iOS/Views/Components.swift).

/** Stands in for a screen's content until there is some: "Loading…" before the
 *  first load finishes (or while retrying), "Couldn't reach …" with Try again
 *  when it failed, otherwise a plain note. Same card as iOS LoadStatus. */
@Composable
fun LoadStatus(state: AppState, empty: String, onRetry: () -> Unit, modifier: Modifier = Modifier) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(10.dp),
        modifier = modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(HS.surface)
            .padding(horizontal = 16.dp, vertical = 28.dp),
    ) {
        when {
            state.lastRefreshed == null || (state.refreshing && !state.usingLiveData) -> {
                CircularProgressIndicator(color = HS.gold, strokeWidth = 3.dp, modifier = Modifier.size(28.dp))
                Text("Loading the ${state.conference.name}…", color = HS.textSecondary, fontSize = 14.sp, textAlign = TextAlign.Center)
            }
            !state.usingLiveData -> {
                Icon(Icons.Filled.WifiOff, null, tint = HS.gold, modifier = Modifier.size(30.dp))
                Text("Couldn't reach the ${state.conference.name}", fontWeight = FontWeight.Bold, fontSize = 17.sp, textAlign = TextAlign.Center)
                Text("Check your connection, then try again.", color = HS.textSecondary, fontSize = 13.sp, textAlign = TextAlign.Center)
                Button(onClick = onRetry, colors = ButtonDefaults.buttonColors(containerColor = HS.gold, contentColor = Color.Black)) {
                    Text("Try again", fontWeight = FontWeight.Bold)
                }
            }
            else -> Text(empty, color = HS.textSecondary, fontSize = 14.sp, textAlign = TextAlign.Center)
        }
    }
}

private fun fmt(pattern: String) = DateTimeFormatter.ofPattern(pattern, Locale.getDefault()).withZone(ZoneId.systemDefault())
private val dayTime = fmt("EEE h:mm a")
private val timeOnly = fmt("h:mm a")
private val longDay = fmt("EEEE, MMM d")
private val fullDate = fmt("EEEE, MMMM d, yyyy 'at' h:mm a")
private val shortDate = fmt("MMM d, yyyy")
private val dayOnly = fmt("EEE, MMM d")

fun Instant.dayTimeText(): String = dayTime.format(this)
fun Instant.timeText(): String = timeOnly.format(this)
fun Instant.longDayText(): String = longDay.format(this)
fun Instant.fullText(): String = fullDate.format(this)
fun Instant.shortDateText(): String = shortDate.format(this)
fun Instant.dayText(): String = dayOnly.format(this)

/** "2nd Half · 8:42", "Final", "Sat 7:00 PM". */
val Game.statusLine: String
    get() = when (status) {
        GameStatus.LIVE -> period ?: "Live"
        GameStatus.FINISHED -> period?.takeIf { it.lowercase().startsWith("final") } ?: "Final"
        GameStatus.UPCOMING -> if (allDay) date.dayText() else date.dayTimeText()
    }

/** Doubleheader picker label: "Women's · Final", "Men's · 2nd Half". */
val Game.doubleheaderLabel: String
    get() {
        val who = if (sport == Sport.WOMENS_BASKETBALL) "Women's" else "Men's"
        return when (status) {
            GameStatus.LIVE -> "$who · ${period ?: "Live"}"
            GameStatus.FINISHED -> "$who · Final"
            GameStatus.UPCOMING -> "$who · ${date.timeText()}"
        }
    }

val Sport.icon: ImageVector
    get() = when (this) {
        Sport.FOOTBALL -> Icons.Filled.SportsFootball
        Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL -> Icons.Filled.SportsBasketball
        Sport.VOLLEYBALL -> Icons.Filled.SportsVolleyball
        Sport.BEACH_VOLLEYBALL -> Icons.Filled.BeachAccess
        Sport.MENS_SOCCER, Sport.WOMENS_SOCCER -> Icons.Filled.SportsSoccer
        Sport.BASEBALL, Sport.SOFTBALL -> Icons.Filled.SportsBaseball
        Sport.WRESTLING, Sport.WOMENS_WRESTLING -> Icons.Filled.SportsMma
        Sport.MENS_GOLF, Sport.WOMENS_GOLF -> Icons.Filled.SportsGolf
        Sport.MENS_CROSS_COUNTRY, Sport.WOMENS_CROSS_COUNTRY, Sport.CROSS_COUNTRY,
        Sport.MENS_INDOOR_TRACK, Sport.WOMENS_INDOOR_TRACK, Sport.MENS_OUTDOOR_TRACK, Sport.WOMENS_OUTDOOR_TRACK,
        Sport.TRACK_AND_FIELD -> Icons.Filled.DirectionsRun
        else -> Icons.Filled.EmojiEvents
    }

/** A meet on a card or row: its name, then each conference team's finish
 *  ("3rd of 11 Teams"), best first. */
@Composable
fun MeetLines(game: Game, max: Int, badge: Dp = 26.dp) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(game.meet.orEmpty(), fontSize = 15.sp, fontWeight = FontWeight.Bold, maxLines = 2, overflow = TextOverflow.Ellipsis)
        for (e in game.entries.take(max)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                SchoolBadge(e.school, badge)
                Text(e.school.name, fontSize = 14.sp, fontWeight = FontWeight.SemiBold, maxLines = 1,
                    overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
                e.result?.let { Text(it.trim(), fontSize = 12.sp, color = HS.textSecondary, maxLines = 1) }
            }
        }
        val more = game.entries.size - max
        if (more > 0) Text("+$more more", fontSize = 12.sp, color = HS.textSecondary)
    }
}

@Composable
fun SectionTitle(text: String, modifier: Modifier = Modifier) {
    Text(text, fontSize = 20.sp, fontWeight = FontWeight.Bold, modifier = modifier)
}

/** A titled panel on the game page ("SCORE BY PERIOD", "TEAM STATS", ...). */
@Composable
fun Panel(title: String, content: @Composable ColumnScope.() -> Unit) {
    Column(
        verticalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(HS.surface)
            .padding(16.dp),
    ) {
        Text(title.uppercase(), color = HS.gold, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.2.sp)
        content()
    }
}

/** One team on a card or row: badge, rank, name, score. */
@Composable
fun TeamLine(side: GameTeamSide, game: Game, badge: Dp = 28.dp) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        SchoolBadge(side.school, badge)
        side.rank?.let { Text("#$it", color = HS.gold, fontSize = 11.sp, fontWeight = FontWeight.Bold) }
        Text(
            side.school.name,
            fontSize = 15.sp,
            fontWeight = FontWeight.SemiBold,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f),
        )
        val score = side.score
        if (game.showsScores && score != null) {
            Text(
                "$score",
                fontSize = 17.sp,
                fontWeight = FontWeight.Bold,
                color = if (game.status == GameStatus.FINISHED && !game.isWinner(side)) HS.textSecondary else Color.White,
            )
        }
    }
}

/** Poster card for the horizontal rows on Home. */
@Composable
fun GameCard(game: Game, onClick: () -> Unit) {
    val shape = RoundedCornerShape(16.dp)
    Column(
        verticalArrangement = Arrangement.spacedBy(10.dp),
        modifier = Modifier
            .width(270.dp)
            .clip(shape)
            .background(Brush.linearGradient(listOf(game.home.school.color.copy(alpha = 0.55f), HS.surface)))
            .border(1.dp, Color.White.copy(alpha = 0.08f), shape)
            .clickable(onClick = onClick)
            .padding(14.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(game.sport.icon, null, tint = HS.textSecondary, modifier = Modifier.size(14.dp))
            Spacer(Modifier.width(6.dp))
            Text(game.sport.title, color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.SemiBold,
                maxLines = 1, modifier = Modifier.weight(1f))
            if (game.status == GameStatus.LIVE) LiveTag()
        }
        if (game.isMeet) {
            MeetLines(game, max = 2)
        } else {
            TeamLine(game.away, game)
            TeamLine(game.home, game)
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                game.statusLine,
                color = if (game.status == GameStatus.LIVE) HS.gold else HS.textSecondary,
                fontSize = 12.sp,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f),
            )
            if (game.isWatchable) Icon(Icons.Filled.Tv, "Watchable", tint = HS.textSecondary, modifier = Modifier.size(14.dp))
        }
    }
}

/** Full-width row for Scores and team schedules. */
@Composable
fun GameRow(game: Game, onClick: () -> Unit) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(14.dp),
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(HS.surface)
            .clickable(onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 12.dp),
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.weight(1f)) {
            if (game.isMeet) {
                MeetLines(game, max = 4)
            } else {
                TeamLine(game.away, game, 26.dp)
                TeamLine(game.home, game, 26.dp)
            }
        }
        Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(4.dp), modifier = Modifier.width(92.dp)) {
            if (game.status == GameStatus.LIVE) LiveTag()
            Text(
                when {
                    game.status != GameStatus.UPCOMING -> game.statusLine
                    game.allDay -> "All day"
                    else -> game.date.timeText()
                },
                color = if (game.status == GameStatus.LIVE) HS.gold else HS.textSecondary,
                fontSize = 12.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 2,
            )
            Text(game.sport.title, color = HS.textSecondary, fontSize = 11.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
    }
}

@file:OptIn(ExperimentalMaterial3Api::class)

package com.homestandlive.app.ui

import android.content.res.Configuration
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.BarChart
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.cast.CastButton
import com.homestandlive.app.cast.CastHint
import com.homestandlive.app.data.AppState
import com.homestandlive.app.data.BoxScore
import com.homestandlive.app.data.FCSportsAPI
import com.homestandlive.app.data.LiveGameStats
import com.homestandlive.app.data.SampleData
import com.homestandlive.app.data.SidearmLiveStats
import com.homestandlive.app.model.Edition
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.School
import com.homestandlive.app.model.StatLine
import kotlinx.coroutines.delay

@Composable
fun BackBar(title: String, onBack: () -> Unit, castButton: Boolean = false) {
    TopAppBar(
        title = { Text(title, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis) },
        navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") } },
        actions = { if (castButton) CastButton() },
        colors = TopAppBarDefaults.topAppBarColors(containerColor = HS.background),
    )
}

/** A game page. Doubleheader nights (women's and men's basketball, same gym,
 *  back to back) get a switch at the top that swaps the page to the other game. */
@Composable
fun GameScreen(state: AppState, gameId: String, autoPlay: Boolean = false, onBack: () -> Unit) {
    var pickedId by rememberSaveable(gameId) { mutableStateOf(gameId) }
    val game = state.game(pickedId) ?: state.game(gameId)
    if (game == null) {
        Column(Modifier.fillMaxSize()) {
            BackBar("Game", onBack)
            Text("This game is no longer on the schedule.", Modifier.padding(16.dp), color = HS.textSecondary)
        }
        return
    }
    GamePage(state, game, state.doubleheader(game), autoPlay && game.id == gameId, onPick = { pickedId = it.id }, onBack = onBack)
}

@Composable
private fun GamePage(
    state: AppState,
    game: Game,
    doubleheader: List<Game>?,
    autoPlay: Boolean,
    onPick: (Game) -> Unit,
    onBack: () -> Unit,
) {
    val ctx = LocalContext.current
    var box by remember(game.id) { mutableStateOf<BoxScore?>(null) }
    var live by remember(game.id) { mutableStateOf<LiveGameStats?>(null) }

    // The game's box score page (SIDEARM or PrestoSports): once when final,
    // every minute while the game is on.
    LaunchedEffect(game.id) {
        val url = FCSportsAPI.resolveBoxScoreURL(game) ?: return@LaunchedEffect
        while (true) {
            val status = state.current(game).status
            if (status == GameStatus.UPCOMING) break
            FCSportsAPI.fetchBoxScore(url)?.let { box = it }
            if (status != GameStatus.LIVE) break
            delay(60_000)
        }
    }
    // SIDEARM live stats now, then every 20 s while the game is on.
    LaunchedEffect(game.id) {
        if (!game.hasLiveStats || state.current(game).status == GameStatus.UPCOMING) return@LaunchedEffect
        while (true) {
            SidearmLiveStats.fetch(game)?.let { live = it }
            val keepPolling = live?.isLive ?: (state.current(game).status == GameStatus.LIVE)
            if (!keepPolling) break
            delay(20_000)
        }
    }

    val started = live?.takeIf { it.hasStarted }
    // Sideways with a video showing: the video fills the screen. The layout
    // keeps the player in the same place in the tree, so it plays on.
    var videoShowing by remember(game.id) { mutableStateOf(false) }
    val sideways = LocalConfiguration.current.orientation == Configuration.ORIENTATION_LANDSCAPE
    val full = sideways && videoShowing
    FullScreenVideo(full)
    val scroll = rememberScrollState()
    Column(Modifier.fillMaxSize()) {
        if (!full) BackBar(game.title, onBack, castButton = true)
        Column(
            verticalArrangement = Arrangement.spacedBy(16.dp),
            modifier = if (full) Modifier.fillMaxSize() else Modifier.fillMaxSize().verticalScroll(scroll).padding(16.dp),
        ) {
            if (game.isWatchable) VideoArea(game, autoPlay, fullScreen = full) { videoShowing = it }
            if (!full) {
                doubleheader?.let { DoubleheaderPicker(state, game, it, onPick) }
                if (game.isMeet) {
                    MeetHeader(game)
                } else {
                    ScoreHeader(game, started)
                    if (game.isWatchable) CastHint("Cast this game to your TV and follow the stats here.")

                    when {
                        started != null -> LineScore(started.boxScore(game.away.school.name, game.home.school.name))
                        box?.lineRows?.isNotEmpty() == true -> LineScore(box!!)
                    }
                    val lines = statLines(game, started, box, state.usingLiveData)
                    // Player lines for both teams: live stats, else the box score page.
                    val playerTeams = (started?.boxScore(game.away.school.name, game.home.school.name)
                        ?.teams?.takeIf { it.size == 2 }
                        ?: box?.pair(game.away.school.name, game.home.school.name)?.toList())
                        ?.takeIf { it.any { t -> t.playerGroups.isNotEmpty() } }
                    if (lines.isNotEmpty() || playerTeams != null) StatsPanel(game, lines, playerTeams)
                    if (started != null) {
                        Leaders(game, started)
                        if (started.recentPlays.isNotEmpty()) RecentPlays(started)
                    }
                }
                GameInfo(game) { openExternal(ctx, it) }
            }
        }
    }
}

/** Live SIDEARM totals first, then the conference site box score, then sample
 *  numbers in demo mode (same order as the Apple apps). */
private fun statLines(game: Game, live: LiveGameStats?, box: BoxScore?, usingLiveData: Boolean): List<StatLine> {
    live?.statLines?.takeIf { it.isNotEmpty() }?.let { return it }
    box?.statLines(game.away.school.name, game.home.school.name)?.takeIf { it.isNotEmpty() }?.let { return it }
    return if (!Edition.SAMPLE_GAMES || usingLiveData || game.status == GameStatus.UPCOMING) emptyList() else SampleData.liveStats
}

@Composable
private fun DoubleheaderPicker(state: AppState, game: Game, games: List<Game>, onPick: (Game) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text("DOUBLEHEADER", color = HS.gold, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.2.sp)
        SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
            games.forEachIndexed { i, g ->
                SegmentedButton(
                    selected = g.id == game.id,
                    onClick = { if (g.id != game.id) onPick(g) },
                    shape = SegmentedButtonDefaults.itemShape(i, games.size),
                ) { Text(state.current(g).doubleheaderLabel, fontSize = 12.sp, maxLines = 1) }
            }
        }
    }
}

/** A meet page: the event, then each conference team's finish. Full
 *  individual results live on the timing company's page (Game Info). */
@Composable
private fun MeetHeader(game: Game) {
    Column(
        verticalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(HS.surface).padding(16.dp),
    ) {
        Text(game.postseason ?: game.sport.title, color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        Text(game.meet.orEmpty(), fontSize = 22.sp, fontWeight = FontWeight.Black)
        Text(
            if (game.status == GameStatus.FINISHED) "Final · ${game.date.longDayText()}"
            else if (game.allDay) game.date.longDayText() else game.date.fullText(),
            color = HS.textSecondary, fontSize = 13.sp, fontWeight = FontWeight.SemiBold,
        )
    }
    Panel(if (game.status == GameStatus.FINISHED) "Team Finishes" else "Conference Teams Entered") {
        for (e in game.entries) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                SchoolBadge(e.school, 30.dp)
                Text(e.school.name, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                Text(e.result?.trim() ?: "—", fontSize = 14.sp, fontWeight = FontWeight.Bold,
                    color = if (e.result != null) androidx.compose.ui.graphics.Color.White else HS.textSecondary)
            }
        }
    }
}

@Composable
private fun ScoreHeader(game: Game, live: LiveGameStats?) {
    val isLive = live?.isLive ?: (game.status == GameStatus.LIVE)
    val status = when {
        live != null -> live.statusText
        game.status == GameStatus.UPCOMING -> game.date.longDayText()
        else -> game.statusLine
    }
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(HS.surface).padding(16.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (isLive) { LiveTag(); Spacer(Modifier.width(6.dp)) }
            Text(game.postseason ?: game.sport.title, color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            TeamColumn(game.away)
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.weight(1f)) {
                if (game.showsScores) {
                    val a = live?.away?.score ?: game.away.score ?: 0
                    val h = live?.home?.score ?: game.home.score ?: 0
                    Text("$a – $h", fontSize = 38.sp, fontWeight = FontWeight.Black)
                } else {
                    Text(game.date.timeText(), fontSize = 22.sp, fontWeight = FontWeight.Bold)
                }
                Text(status, color = if (isLive) HS.gold else HS.textSecondary, fontSize = 13.sp,
                    fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
            }
            TeamColumn(game.home)
        }
    }
}

@Composable
private fun TeamColumn(side: GameTeamSide) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.width(96.dp)) {
        SchoolBadge(side.school, 54.dp)
        Text(side.school.name, fontSize = 12.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center, maxLines = 2)
        side.record?.let { Text(it, fontSize = 11.sp, color = HS.textSecondary) }
    }
}

@Composable
private fun LineScore(b: BoxScore) {
    Panel("Score by Period") {
        Row(Modifier.horizontalScroll(rememberScrollState())) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(" ", fontSize = 12.sp)
                b.lineRows.forEach { Text(it.name, fontSize = 14.sp, maxLines = 1, modifier = Modifier.width(130.dp), overflow = TextOverflow.Ellipsis) }
            }
            b.periodHeaders.forEachIndexed { i, h ->
                Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.width(34.dp)) {
                    Text(h, color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                    b.lineRows.forEach { Text(it.periods.getOrElse(i) { "" }, fontSize = 14.sp) }
                }
            }
            Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.width(40.dp)) {
                Text("T", color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                b.lineRows.forEach { Text(it.total, fontSize = 14.sp, fontWeight = FontWeight.Bold) }
            }
        }
    }
}

/** Team totals side by side, and (when the box score has them) each
 *  player's line, one team at a time. */
@Composable
private fun StatsPanel(game: Game, lines: List<StatLine>, playerTeams: List<BoxScore.TeamTotals>?) {
    if (playerTeams == null) return TeamStats(game, lines)
    var showPlayers by rememberSaveable(game.id) { mutableStateOf(lines.isEmpty()) }
    var side by rememberSaveable(game.id) { mutableStateOf(0) }
    var groupTitle by rememberSaveable(game.id) { mutableStateOf<String?>(null) }
    Panel(if (showPlayers) "Player Stats" else "Team Stats") {
        if (lines.isNotEmpty()) {
            SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
                listOf("Team", "Players").forEachIndexed { i, label ->
                    SegmentedButton(
                        selected = showPlayers == (i == 1),
                        onClick = { showPlayers = i == 1 },
                        shape = SegmentedButtonDefaults.itemShape(i, 2),
                    ) { Text(label, fontSize = 13.sp) }
                }
            }
        }
        if (!showPlayers) {
            TeamStatRows(game, lines)
        } else {
            val sides = listOf(game.away.school, game.home.school)
            SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
                sides.forEachIndexed { i, school ->
                    SegmentedButton(
                        selected = side == i,
                        onClick = { side = i },
                        shape = SegmentedButtonDefaults.itemShape(i, 2),
                    ) { Text(school.name, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis) }
                }
            }
            // Sports with several player tables (football, baseball, soccer):
            // pick one; both teams share the choice.
            val titles = playerTeams.flatMap { t -> t.playerGroups.map { it.title } }.distinct()
            val title = groupTitle?.takeIf { it in titles } ?: titles.firstOrNull()
            if (titles.size > 1) GroupChips(titles, title) { groupTitle = it }
            val group = playerTeams[side].playerGroups.firstOrNull { it.title == title }
            if (group == null) {
                Text("No ${title?.lowercase() ?: "player"} stats for ${sides[side].name}.", color = HS.textSecondary, fontSize = 13.sp)
            } else {
                PlayerTable(group)
            }
        }
    }
}

private val PLAYER_ROW = 34.dp

@Composable
private fun GroupChips(titles: List<String>, selected: String?, onPick: (String) -> Unit) {
    Row(
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
    ) {
        titles.forEach { t ->
            val on = t == selected
            Text(
                t,
                color = if (on) Color.Black else Color.White,
                fontSize = 13.sp,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier
                    .clip(RoundedCornerShape(50))
                    .background(if (on) HS.gold else Color.White.copy(alpha = 0.08f))
                    .clickable { onPick(t) }
                    .padding(horizontal = 14.dp, vertical = 7.dp),
            )
        }
    }
}

/** The number each sport's table is read by, in bold. */
private val KEY_COLUMNS = listOf("PTS", "YDS", "Yds", "G", "K")

/** Names pinned on the left, the stat columns scroll sideways. Starters
 *  in bold, totals last. */
@Composable
private fun PlayerTable(group: BoxScore.PlayerGroup) {
    val columns = group.columns
    val players = group.players
    val key = KEY_COLUMNS.firstOrNull { it in columns }
    Row {
        Column(Modifier.width(150.dp)) {
            Cell("Player", header = true, alignEnd = false)
            players.forEach { p ->
                Cell(
                    listOf(p.number, p.name).filter { it.isNotBlank() }.joinToString("  "),
                    bold = p.starter, alignEnd = false,
                )
            }
            if (group.totals.isNotEmpty()) Cell("Totals", bold = true, alignEnd = false)
        }
        val scroll = rememberScrollState()
        Row(
            Modifier
                // Fade the right edge while more columns are off screen.
                .graphicsLayer(compositingStrategy = CompositingStrategy.Offscreen)
                .drawWithContent {
                    drawContent()
                    if (scroll.value < scroll.maxValue) {
                        val fade = 28.dp.toPx()
                        drawRect(
                            Brush.horizontalGradient(listOf(Color.Black, Color.Transparent), startX = size.width - fade, endX = size.width),
                            topLeft = androidx.compose.ui.geometry.Offset(size.width - fade, 0f),
                            size = androidx.compose.ui.geometry.Size(fade, size.height),
                            blendMode = BlendMode.DstIn,
                        )
                    }
                }
                .horizontalScroll(scroll)
        ) {
            columns.forEach { label ->
                val longest = (players.map { it.values[label].orEmpty() } + group.totals[label].orEmpty() + BoxScore.shortLabel(label))
                    .maxOf { it.length }
                Column(Modifier.width(if (longest > 5) 70.dp else if (longest > 3) 58.dp else 40.dp)) {
                    Cell(BoxScore.shortLabel(label), header = true)
                    players.forEach { p -> Cell(p.values[label].orEmpty(), bold = label == key) }
                    if (group.totals.isNotEmpty()) Cell(group.totals[label].orEmpty(), bold = true)
                }
            }
        }
    }
    val hint = listOfNotNull(
        "Starters in bold.".takeIf { players.any { it.starter } },
        "Slide the numbers sideways for more.".takeIf { columns.size > 4 },
    ).joinToString(" ")
    if (hint.isNotEmpty()) Text(hint, color = HS.textSecondary, fontSize = 11.sp)
}

@Composable
private fun Cell(text: String, header: Boolean = false, bold: Boolean = false, alignEnd: Boolean = true) {
    Box(
        contentAlignment = if (alignEnd) Alignment.CenterEnd else Alignment.CenterStart,
        modifier = Modifier.fillMaxWidth().height(PLAYER_ROW),
    ) {
        Text(
            text,
            color = if (header) HS.textSecondary else Color.White,
            fontSize = if (header) 12.sp else 14.sp,
            fontWeight = if (header || bold) FontWeight.Bold else FontWeight.Normal,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@Composable
private fun TeamStats(game: Game, lines: List<StatLine>) {
    Panel("Team Stats") { TeamStatRows(game, lines) }
}

@Composable
private fun TeamStatRows(game: Game, lines: List<StatLine>) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row {
            Text(game.away.school.abbreviation, color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.weight(1f))
            Text(game.home.school.abbreviation, color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.Bold)
        }
        lines.forEach { line ->
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(line.away, Modifier.width(80.dp), fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                Text(line.label, Modifier.weight(1f), color = HS.textSecondary, fontSize = 13.sp, textAlign = TextAlign.Center)
                Text(line.home, Modifier.width(80.dp), fontSize = 14.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.End)
            }
        }
    }
}

@Composable
private fun Leaders(game: Game, s: LiveGameStats) {
    Panel("Leaders") {
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            LeaderColumn(game.away.school, s.away.leaders, Modifier.weight(1f))
            LeaderColumn(game.home.school, s.home.leaders, Modifier.weight(1f))
        }
    }
}

@Composable
private fun LeaderColumn(school: School, leaders: List<LiveGameStats.Leader>, modifier: Modifier) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = modifier) {
        Text(school.abbreviation, color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.Bold)
        leaders.take(3).forEach { l ->
            Column {
                Text("${l.value} ${l.category.lowercase()}", fontSize = 14.sp, fontWeight = FontWeight.Bold)
                Text(l.player, color = HS.textSecondary, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
        }
    }
}

@Composable
private fun RecentPlays(s: LiveGameStats) {
    Panel("Recent Plays") {
        s.recentPlays.take(6).forEach { play ->
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(play.time, Modifier.width(74.dp), color = HS.textSecondary, fontSize = 12.sp)
                Text(play.narrative, Modifier.weight(1f), fontSize = 13.sp)
                play.score?.let { Text(it, fontSize = 12.sp, fontWeight = FontWeight.Bold) }
            }
        }
    }
}

@Composable
private fun GameInfo(game: Game, open: (String) -> Unit) {
    Panel("Game Info") {
        InfoRow("Date", if (game.allDay) game.date.longDayText() else game.date.fullText())
        game.venue?.let { InfoRow("Venue", it) }
        InfoRow("Sport", game.sport.title)
        game.postseason?.let { InfoRow("Event", it) }
        if (!game.isMeet) InfoRow("Type", if (game.isExhibition) "Exhibition" else if (game.isConference) "Conference" else "Non-conference")
        (game.liveStatsURL ?: game.statsURL)?.let { url ->
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.clickable { open(url) }) {
                Icon(Icons.Filled.BarChart, null, tint = HS.gold)
                Spacer(Modifier.width(8.dp))
                Text(if (game.isMeet) "Full results" else "Full stats", color = HS.gold, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

@Composable
private fun InfoRow(label: String, value: String) {
    Row {
        Text(label, Modifier.width(70.dp), color = HS.textSecondary, fontSize = 14.sp)
        Text(value, fontSize = 14.sp)
    }
}

@file:OptIn(ExperimentalMaterial3Api::class)

package com.homestandlive.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.StarBorder
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.cast.CastButton
import com.homestandlive.app.data.AppState
import com.homestandlive.app.data.FavoritesStore
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.NewsItem
import com.homestandlive.app.model.Edition
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import com.homestandlive.app.model.Spotlight
import com.homestandlive.app.model.StandingsTable
import java.time.LocalDate
import java.time.ZoneId

@Composable
fun ScreenBar(title: String, castButton: Boolean = true) {
    TopAppBar(
        title = { Text(title, fontWeight = FontWeight.Bold) },
        actions = { if (castButton) CastButton() },
        colors = TopAppBarDefaults.topAppBarColors(containerColor = HS.background),
    )
}

@Composable
private fun Chip(label: String, selected: Boolean, onClick: () -> Unit) {
    FilterChip(
        selected = selected,
        onClick = onClick,
        label = { Text(label, fontWeight = FontWeight.SemiBold) },
        colors = FilterChipDefaults.filterChipColors(
            containerColor = HS.surface,
            labelColor = Color.White,
            selectedContainerColor = HS.gold,
            selectedLabelColor = Color.Black,
        ),
        border = null,
    )
}

// MARK: - Scores

/** Every game by day, today first in view; filter by sport. */
@Composable
fun ScoresScreen(state: AppState, favorites: Set<String>, onRefresh: () -> Unit, openGame: (Game) -> Unit) {
    var sportName by rememberSaveable { mutableStateOf<String?>(null) }
    val sport = sportName?.let { Sport.valueOf(it) }
    val zone = ZoneId.systemDefault()
    val days = state.games.filter { sport == null || it.sport == sport }
        .groupBy { it.date.atZone(zone).toLocalDate() }
        .toSortedMap()
        .map { (day, games) -> day to FavoritesStore.prioritized(games, favorites) }

    // Row index of each day header (header + its games), to land on today.
    val today = LocalDate.now(zone)
    var index = 0
    var target = 0
    var found = false
    for ((day, games) in days) {
        if (!found && !day.isBefore(today)) { target = index; found = true }
        index += 1 + games.size
    }
    if (!found && days.isNotEmpty()) target = index - 1 - days.last().second.size
    val listState = rememberLazyListState()
    LaunchedEffect(sportName) { if (days.isNotEmpty()) listState.scrollToItem(target) }

    Column(Modifier.fillMaxSize()) {
        ScreenBar("Scores")
        LazyRow(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            contentPadding = PaddingValues(horizontal = 16.dp),
        ) {
            item { Chip("All sports", sport == null) { sportName = null } }
            items(Spotlight.sportOrder(state.games)) { s -> Chip(s.title, sport == s) { sportName = s.name } }
        }
        PullToRefreshBox(isRefreshing = state.refreshing, onRefresh = onRefresh, modifier = Modifier.fillMaxSize()) {
            LazyColumn(
                state = listState,
                verticalArrangement = Arrangement.spacedBy(8.dp),
                contentPadding = PaddingValues(16.dp),
                modifier = Modifier.fillMaxSize(),
            ) {
                if (days.isEmpty()) {
                    item(key = "status") { LoadStatus(state, "No games scheduled right now.", onRefresh) }
                }
                for ((day, games) in days) {
                    item(key = "day-$day") {
                        Text(
                            dayTitle(day, today),
                            color = HS.textSecondary,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier.padding(top = 10.dp, bottom = 2.dp),
                        )
                    }
                    items(games, key = { it.id }) { g -> GameRow(state.current(g)) { openGame(g) } }
                }
            }
        }
    }
}

private fun dayTitle(day: LocalDate, today: LocalDate): String = when (day) {
    today -> "Today"
    today.minusDays(1) -> "Yesterday"
    today.plusDays(1) -> "Tomorrow"
    else -> day.atStartOfDay(ZoneId.systemDefault()).toInstant().longDayText()
}

// MARK: - Standings

@Composable
fun StandingsScreen(state: AppState, favorites: Set<String>, onRefresh: () -> Unit) {
    var selection by rememberSaveable { mutableIntStateOf(0) }
    Column(Modifier.fillMaxSize()) {
        ScreenBar("Standings")
        if (state.standings.isEmpty()) {
            LoadStatus(state, "Standings aren't posted yet.", onRefresh, Modifier.padding(16.dp))
        }
        LazyRow(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            contentPadding = PaddingValues(horizontal = 16.dp),
        ) {
            items(state.standings.size) { i ->
                Chip(state.standings[i].sport.title, selection == i) { selection = i }
            }
        }
        state.standings.getOrNull(selection)?.let { table ->
            Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp)) {
                StandingsTableView(table, favorites)
            }
        }
    }
}

@Composable
private fun StandingsTableView(table: StandingsTable, favorites: Set<String>) {
    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Text("${table.season} ${table.sport.title}", color = HS.textSecondary, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
        for (division in table.divisions) {
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                if (division.isNotEmpty()) {
                    Text("$division Division", color = HS.gold, fontSize = 17.sp, fontWeight = FontWeight.Bold)
                }
                Row(Modifier.padding(horizontal = 12.dp)) {
                    Spacer(Modifier.weight(1f))
                    Text("CONF", Modifier.width(52.dp), color = HS.textSecondary, fontSize = 11.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.End)
                    Text("OVERALL", Modifier.width(66.dp), color = HS.textSecondary, fontSize = 11.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.End)
                }
                for (row in table.rows.filter { it.division == division }) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(10.dp))
                            .background(HS.surface)
                            .padding(horizontal = 12.dp, vertical = 9.dp),
                    ) {
                        SchoolBadge(row.school, 30.dp)
                        row.rank?.let { Text("#$it", color = HS.gold, fontSize = 11.sp, fontWeight = FontWeight.Bold) }
                        // Name (and star) take all the room left before the
                        // record columns; they used to split it with a spacer
                        // and got cut off at half width.
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                            modifier = Modifier.weight(1f),
                        ) {
                            Text(
                                row.school.name + if (row.clinched) " ✻" else "",
                                fontSize = 15.sp,
                                fontWeight = FontWeight.SemiBold,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                                modifier = Modifier.weight(1f, fill = false),
                            )
                            if (row.school.id in favorites) Icon(Icons.Filled.Star, "Favorite", tint = HS.gold, modifier = Modifier.size(12.dp))
                        }
                        Text(row.conferenceRecord, Modifier.width(52.dp), fontSize = 15.sp, textAlign = TextAlign.End)
                        Text(row.overallRecord, Modifier.width(66.dp), fontSize = 15.sp, textAlign = TextAlign.End)
                    }
                }
            }
        }
        val note = buildString {
            if (table.rows.any { it.clinched }) {
                append(if (table.divisions.size > 1) "✻ clinched division · " else "✻ regular-season champion · ")
            }
            append("rankings are NAIA national polls")
        }
        Text(note, color = HS.textSecondary, fontSize = 12.sp)
    }
}

// MARK: - News

@Composable
fun NewsScreen(state: AppState, onRefresh: () -> Unit, openStory: (NewsItem) -> Unit) {
    Column(Modifier.fillMaxSize()) {
        ScreenBar("News")
        PullToRefreshBox(isRefreshing = state.refreshing, onRefresh = onRefresh, modifier = Modifier.fillMaxSize()) {
            LazyColumn(contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp), modifier = Modifier.fillMaxSize()) {
                if (state.news.isEmpty()) {
                    item(key = "status") { LoadStatus(state, "No stories right now.", onRefresh) }
                }
                items(state.news) { item ->
                    StoryRow(item, Modifier.clickable { openStory(item) }.padding(vertical = 4.dp))
                }
            }
        }
    }
}

@Composable
fun StoryScreen(item: NewsItem, onBack: () -> Unit) {
    val ctx = LocalContext.current
    Column(Modifier.fillMaxSize()) {
        BackBar("News", onBack)
        Column(
            verticalArrangement = Arrangement.spacedBy(14.dp),
            modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp),
        ) {
            StoryRow(item)
            Text(item.summary, color = Color.White.copy(alpha = 0.85f), fontSize = 16.sp)
            item.link?.let { link ->
                TextButton(onClick = { openExternal(ctx, link) }) {
                    Icon(Icons.AutoMirrored.Filled.OpenInNew, null)
                    Spacer(Modifier.width(8.dp))
                    Text("Read the full story", fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}

// MARK: - My Teams

@Composable
fun TeamsScreen(state: AppState, favorites: Set<String>, toggle: (School) -> Unit, openGame: (Game) -> Unit) {
    val ctx = LocalContext.current
    val myGames = state.games.filter { FavoritesStore.involves(it, favorites) && it.status != GameStatus.FINISHED }
        .sortedBy { it.date }
    val conference = state.conference
    val full = state.schools.filter { it.id in conference.fullMembers }
    val affiliates = state.schools.filter { it.id in conference.affiliates }

    Column(Modifier.fillMaxSize()) {
        ScreenBar("My Teams")
        LazyColumn(
            verticalArrangement = Arrangement.spacedBy(8.dp),
            contentPadding = PaddingValues(16.dp),
            modifier = Modifier.fillMaxSize(),
        ) {
            if (myGames.isNotEmpty()) {
                item { GroupHeader("Coming up") }
                items(myGames.take(8), key = { "mine-" + it.id }) { g -> GameRow(state.current(g)) { openGame(g) } }
            }
            item { GroupHeader("Pick your teams · ${conference.shortName}") }
            items(full, key = { it.id }) { s -> SchoolRow(s, s.id in favorites) { toggle(s) } }
            if (affiliates.isNotEmpty()) {
                item { GroupHeader(conference.affiliateLabel) }
                items(affiliates, key = { it.id }) { s -> SchoolRow(s, s.id in favorites) { toggle(s) } }
                item {
                    Text(
                        "Your teams come first on Home and Scores. They're saved on this device only.",
                        color = HS.textSecondary,
                        fontSize = 12.sp,
                    )
                }
            }
            item { GroupHeader("About") }
            item {
                Column(
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                    modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(HS.surface).padding(14.dp),
                ) {
                    InfoLine(
                        "Data",
                        when {
                            state.usingLiveData -> "Live from ${conference.host}"
                            Edition.SAMPLE_GAMES -> "Sample games"
                            else -> "Not loaded yet"
                        },
                    )
                    state.lastRefreshed?.let { InfoLine("Updated", it.timeText()) }
                    Text("Support", color = HS.gold, fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.clickable { openExternal(ctx, "https://homestandlive.com/support.html") })
                    Text("Privacy Policy", color = HS.gold, fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.clickable { openExternal(ctx, "https://homestandlive.com/privacy.html") })
                    Text(Brand.DISCLAIMER, color = HS.textSecondary, fontSize = 12.sp)
                }
            }
        }
    }
}

@Composable
private fun GroupHeader(text: String) {
    Text(
        text.uppercase(),
        color = HS.textSecondary,
        fontSize = 12.sp,
        fontWeight = FontWeight.Bold,
        letterSpacing = 0.8.sp,
        modifier = Modifier.padding(top = 12.dp, bottom = 2.dp),
    )
}

@Composable
private fun InfoLine(label: String, value: String) {
    Row {
        Text(label, color = HS.textSecondary, modifier = Modifier.width(90.dp))
        Text(value)
    }
}

@Composable
private fun SchoolRow(school: School, favorite: Boolean, onToggle: () -> Unit) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(HS.surface)
            .clickable(onClick = onToggle)
            .padding(horizontal = 12.dp, vertical = 10.dp),
    ) {
        SchoolBadge(school, 34.dp)
        Column(Modifier.weight(1f)) {
            Text(school.name, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            if (school.nickname.isNotEmpty()) Text(school.nickname, fontSize = 12.sp, color = HS.textSecondary)
        }
        Icon(
            if (favorite) Icons.Filled.Star else Icons.Filled.StarBorder,
            if (favorite) "Remove ${school.name} from My Teams" else "Add ${school.name} to My Teams",
            tint = HS.gold,
        )
    }
}

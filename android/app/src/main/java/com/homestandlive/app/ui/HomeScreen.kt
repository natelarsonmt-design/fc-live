@file:OptIn(ExperimentalMaterial3Api::class)

package com.homestandlive.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowDropDown
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.cast.CastButton
import com.homestandlive.app.cast.CastHint
import com.homestandlive.app.data.AppState
import com.homestandlive.app.data.FavoritesStore
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.NewsItem
import com.homestandlive.app.model.Spotlight

/** Home: the spotlight game, then rows (Live Now, playoffs, Upcoming,
 *  Replays) and top stories, like the iPhone app. */
@Composable
fun HomeScreen(
    state: AppState,
    favorites: Set<String>,
    onRefresh: () -> Unit,
    openGame: (Game) -> Unit,
    openStory: (NewsItem) -> Unit,
    /** Null when this build offers only one conference. */
    switchConference: (() -> Unit)?,
    /** Opens a game and starts its video (the hero's Watch button). */
    watchGame: (Game) -> Unit = openGame,
) {
    Column(Modifier.fillMaxSize()) {
        CenterAlignedTopAppBar(
            title = { BrandLockup(height = 26.dp) },
            navigationIcon = {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier.padding(start = 8.dp).clip(CircleShape)
                        .then(if (switchConference != null) Modifier.clickable(onClick = switchConference) else Modifier)
                        .padding(4.dp),
                ) {
                    ConferenceBadge(state.conference, 30.dp)
                    if (switchConference != null) Icon(Icons.Filled.ArrowDropDown, "Switch conference", tint = HS.textSecondary)
                }
            },
            actions = { CastButton() },
            colors = TopAppBarDefaults.centerAlignedTopAppBarColors(containerColor = HS.background),
        )
        PullToRefreshBox(isRefreshing = state.refreshing, onRefresh = onRefresh, modifier = Modifier.fillMaxSize()) {
            // When the first games replace the "Loading…" card, start at the
            // top (the list would otherwise keep its old position mid-page).
            val listState = rememberLazyListState()
            val hasGames = state.games.isNotEmpty()
            var hadGames by rememberSaveable { mutableStateOf(hasGames) }
            LaunchedEffect(hasGames) {
                if (hasGames && !hadGames) listState.scrollToItem(0)
                hadGames = hasGames
            }
            LazyColumn(
                state = listState,
                verticalArrangement = Arrangement.spacedBy(26.dp),
                contentPadding = PaddingValues(vertical = 12.dp),
                modifier = Modifier.fillMaxSize(),
            ) {
                if (state.games.isEmpty()) {
                    item(key = "status") {
                        LoadStatus(state, "No games scheduled right now.", onRefresh, Modifier.padding(horizontal = 16.dp))
                    }
                }
                state.featured(favorites)?.let { hero ->
                    item(key = "hero") {
                        HeroCard(state.current(hero), Modifier.padding(horizontal = 16.dp), onWatch = { watchGame(hero) }) { openGame(hero) }
                    }
                }
                item(key = "conference") {
                    Text(
                        state.conference.name.uppercase(),
                        color = HS.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.2.sp,
                        modifier = Modifier.padding(horizontal = 16.dp)
                            .then(if (switchConference != null) Modifier.clickable(onClick = switchConference) else Modifier),
                    )
                }
                item(key = "cast") { CastHint(modifier = Modifier.padding(horizontal = 16.dp)) }

                gameRow("Live Now", Spotlight.ranked(state.liveGames, favorites = favorites), state, openGame)
                for (event in state.postseasonEvents) gameRow(event.name, event.games, state, openGame)
                gameRow("Upcoming", FavoritesStore.prioritized(state.upcoming, favorites).take(12), state, openGame)
                gameRow("Replays", state.replays.take(12), state, openGame)

                if (state.news.isNotEmpty()) {
                    item(key = "stories-title") { SectionTitle("Top Stories", Modifier.padding(horizontal = 16.dp)) }
                    items(state.news.take(5)) { story ->
                        StoryRow(story, Modifier.padding(horizontal = 16.dp).clickable { openStory(story) })
                    }
                }
            }
        }
    }
}

private fun androidx.compose.foundation.lazy.LazyListScope.gameRow(
    title: String,
    games: List<Game>,
    state: AppState,
    openGame: (Game) -> Unit,
) {
    if (games.isEmpty()) return
    item(key = "row-$title") {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            SectionTitle(title, Modifier.padding(horizontal = 16.dp))
            LazyRow(
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                contentPadding = PaddingValues(horizontal = 16.dp),
            ) {
                items(games, key = { it.id }) { g -> GameCard(state.current(g)) { openGame(g) } }
            }
        }
    }
}

/** The big card at the top of Home. */
@Composable
fun HeroCard(game: Game, modifier: Modifier = Modifier, onWatch: (() -> Unit)? = null, onClick: () -> Unit) {
    val shape = RoundedCornerShape(22.dp)
    Column(
        verticalArrangement = Arrangement.spacedBy(16.dp),
        modifier = modifier
            .fillMaxWidth()
            .clip(shape)
            .background(HS.heroWash(game.home.school.color))
            .border(1.dp, Color.White.copy(alpha = 0.1f), shape)
            .clickable(onClick = onClick)
            .padding(18.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (game.status == GameStatus.LIVE) {
                LiveTag()
                Spacer(Modifier.width(8.dp))
            }
            Text(
                (game.postseason ?: game.sport.title).uppercase(),
                color = Color.White.copy(alpha = 0.8f),
                fontSize = 12.sp,
                fontWeight = FontWeight.Black,
                letterSpacing = 1.sp,
                maxLines = 1,
            )
        }
        if (game.isMeet) {
            MeetLines(game, max = 3, badge = 32.dp)
            Text(
                game.statusLine,
                fontSize = 12.sp,
                fontWeight = FontWeight.SemiBold,
                color = if (game.status == GameStatus.LIVE) HS.gold else Color.White.copy(alpha = 0.75f),
            )
        } else Row(verticalAlignment = Alignment.CenterVertically) {
            HeroSide(game.away)
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.weight(1f)) {
                if (game.showsScores) {
                    Text("${game.away.score ?: 0} – ${game.home.score ?: 0}", fontSize = 34.sp, fontWeight = FontWeight.Black)
                } else {
                    Text("at", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = Color.White.copy(alpha = 0.6f))
                }
                Text(
                    game.statusLine,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.SemiBold,
                    textAlign = TextAlign.Center,
                    color = if (game.status == GameStatus.LIVE) HS.gold else Color.White.copy(alpha = 0.75f),
                )
            }
            HeroSide(game.home)
        }
        if (game.isWatchable) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier.clip(CircleShape).background(HS.gold)
                    .clickable { (onWatch ?: onClick)() }
                    .padding(horizontal = 16.dp, vertical = 9.dp),
            ) {
                Icon(Icons.Filled.PlayArrow, null, tint = Color.Black)
                Text(if (game.status == GameStatus.LIVE) "Watch Live" else "Watch", color = Color.Black, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
private fun HeroSide(side: GameTeamSide) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(6.dp),
        modifier = Modifier.width(80.dp),
    ) {
        SchoolBadge(side.school, 58.dp)
        Text(side.school.abbreviation, fontSize = 12.sp, fontWeight = FontWeight.Bold)
        side.record?.let { Text(it, fontSize = 11.sp, color = Color.White.copy(alpha = 0.7f)) }
    }
}

@Composable
fun StoryRow(item: NewsItem, modifier: Modifier = Modifier) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp), modifier = modifier.fillMaxWidth().padding(vertical = 6.dp)) {
        item.sport?.let {
            Text(it.title.uppercase(), color = HS.gold, fontSize = 11.sp, fontWeight = FontWeight.Black, letterSpacing = 1.sp)
        }
        Text(item.headline, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, maxLines = 3)
        Text(item.date.shortDateText(), fontSize = 12.sp, color = HS.textSecondary)
    }
}

package com.homestandlive.app.ui

import android.net.Uri
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Leaderboard
import androidx.compose.material.icons.filled.Newspaper
import androidx.compose.material.icons.filled.Scoreboard
import androidx.compose.material.icons.filled.Star
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.navArgument
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.homestandlive.app.data.AppModel
import com.homestandlive.app.model.Edition
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.NewsItem

private enum class Tab(val route: String, val label: String, val icon: ImageVector) {
    HOME("home", "Home", Icons.Filled.Home),
    SCORES("scores", "Scores", Icons.Filled.Scoreboard),
    STANDINGS("standings", "Standings", Icons.Filled.Leaderboard),
    NEWS("news", "News", Icons.Filled.Newspaper),
    TEAMS("teams", "My Teams", Icons.Filled.Star),
}

/** The whole app: launch animation into the conference selector, then five tabs (Home, Scores, Standings,
 *  News, My Teams) like the iPhone app, with game and story pages on top. */
@Composable
fun HomestandApp(model: AppModel) {
    var showSplash by rememberSaveable { mutableStateOf(true) }
    // The conference wheel shows at launch only when there is a choice.
    var picking by rememberSaveable { mutableStateOf(Edition.picksConference) }
    var picked by rememberSaveable { mutableStateOf(false) }
    val state by model.state.collectAsStateWithLifecycle()
    val conferenceFavorites by model.conferenceFavorites.ids.collectAsStateWithLifecycle()
    val teamFavorites by model.favorites.ids.collectAsStateWithLifecycle()
    Box(Modifier.fillMaxSize().background(HS.background)) {
        if (picking) {
            BackHandler(enabled = picked) { picking = false }
            ConferencePicker(
                current = state.conference,
                favorites = conferenceFavorites,
                onToggleFavorite = { model.conferenceFavorites.toggle(it.id) },
                teamFavorites = teamFavorites,
                onToggleTeam = { model.favorites.toggle(it) },
                onPick = { model.select(it); picking = false; picked = true },
            )
        } else {
            MainTabs(model) { picking = true }
        }
        if (showSplash) LaunchSplash { showSplash = false }
    }
}

@Composable
private fun MainTabs(model: AppModel, switchConference: () -> Unit) {
    val state by model.state.collectAsStateWithLifecycle()
    val favorites by model.favorites.ids.collectAsStateWithLifecycle()
    val nav = rememberNavController()
    val backStack by nav.currentBackStackEntryAsState()
    val route = backStack?.destination?.route

    val openGame: (Game) -> Unit = { nav.navigate("game/${Uri.encode(it.id)}") }
    val watchGame: (Game) -> Unit = { nav.navigate("game/${Uri.encode(it.id)}?play=true") }
    val openStory: (NewsItem) -> Unit = { nav.navigate("story/${Uri.encode(it.id)}") }

    Scaffold(
        containerColor = HS.background,
        // Each screen's top bar already makes room for the status bar.
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        bottomBar = {
            // A sideways video fills the screen: no tabs under it.
            if (!VideoFullScreen.on) NavigationBar(containerColor = Color(0xFF0E1728)) {
                for (tab in Tab.entries) {
                    NavigationBarItem(
                        selected = route == tab.route,
                        onClick = { nav.switchTab(tab.route) },
                        icon = { Icon(tab.icon, null) },
                        label = { Text(tab.label) },
                        colors = NavigationBarItemDefaults.colors(
                            selectedIconColor = Color.Black,
                            indicatorColor = HS.gold,
                            selectedTextColor = HS.gold,
                            unselectedIconColor = HS.textSecondary,
                            unselectedTextColor = HS.textSecondary,
                        ),
                    )
                }
            }
        },
    ) { padding ->
        NavHost(nav, startDestination = Tab.HOME.route, modifier = Modifier.padding(padding)) {
            composable(Tab.HOME.route) {
                HomeScreen(state, favorites, model::refreshNow, openGame, openStory, switchConference.takeIf { Edition.picksConference }, watchGame)
            }
            composable(Tab.SCORES.route) { ScoresScreen(state, favorites, model::refreshNow, openGame) }
            composable(Tab.STANDINGS.route) { StandingsScreen(state, favorites, model::refreshNow) }
            composable(Tab.NEWS.route) { NewsScreen(state, model::refreshNow, openStory) }
            composable(Tab.TEAMS.route) { TeamsScreen(state, favorites, model.favorites::toggle, openGame) }
            composable(
                "game/{id}?play={play}",
                arguments = listOf(navArgument("play") { type = NavType.StringType; nullable = true; defaultValue = null }),
            ) { entry ->
                val play = entry.arguments?.getString("play") == "true"
                GameScreen(state, Uri.decode(entry.arguments?.getString("id").orEmpty()), play) { nav.popBackStack() }
            }
            composable("story/{id}") { entry ->
                val id = Uri.decode(entry.arguments?.getString("id").orEmpty())
                val item = state.news.firstOrNull { it.id == id }
                if (item != null) StoryScreen(item) { nav.popBackStack() }
                else LaunchedEffect(id) { nav.popBackStack() }
            }
        }
    }
}

private fun NavHostController.switchTab(route: String) {
    navigate(route) {
        popUpTo(graph.findStartDestination().id) { saveState = true }
        launchSingleTop = true
        restoreState = true
    }
}

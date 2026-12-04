package com.homestandlive.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.snapping.SnapPosition
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Clear
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.StarBorder
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.data.SchoolDirectory
import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.Edition
import com.homestandlive.app.model.School
import kotlinx.coroutines.launch
import kotlin.math.abs

private val ROW = 72.dp
private const val MAX_VISIBLE_ROWS = 5

/**
 * The selector the launch animation zooms into, with two wheels: every
 * conference, or every school (opening a school opens its conference).
 * Favorites sit on top of each for one tap; the school stars are the same
 * favorites as My Teams. Tap a row to bring it to the middle, tap the middle
 * row (or Go) to open it. Same layout as the iPhone app (ConferencePicker.swift).
 */
@Composable
fun ConferencePicker(
    current: Conference,
    favorites: Set<String>,
    onToggleFavorite: (Conference) -> Unit,
    teamFavorites: Set<String>,
    onToggleTeam: (School) -> Unit,
    onPick: (Conference) -> Unit,
) {
    var bySchool by rememberSaveable { mutableStateOf(false) }

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier.fillMaxSize().background(HS.background).statusBarsPadding().navigationBarsPadding().imePadding(),
    ) {
        Spacer(Modifier.height(16.dp))
        BrandMark(44.dp)
        Spacer(Modifier.height(8.dp))
        Text(if (bySchool) "Find your team" else "Choose your conference", fontSize = 24.sp, fontWeight = FontWeight.Black)
        Text("Spin the wheel or tap a favorite", color = HS.textSecondary, fontSize = 14.sp)
        Spacer(Modifier.height(14.dp))
        ModeSwitch(bySchool) { bySchool = it }

        if (bySchool) SchoolSide(current, teamFavorites, onToggleTeam, onPick)
        else ConferenceSide(current, favorites, onToggleFavorite, onPick)
    }
}

/** Conferences | Schools. */
@Composable
private fun ModeSwitch(bySchool: Boolean, onChange: (Boolean) -> Unit) {
    Row(
        modifier = Modifier.padding(horizontal = 20.dp).fillMaxWidth().clip(CircleShape).background(HS.surface).padding(4.dp),
    ) {
        for ((label, value) in listOf("Conferences" to false, "Schools" to true)) {
            val on = value == bySchool
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier.weight(1f).height(38.dp).clip(CircleShape)
                    .background(if (on) HS.gold else Color.Transparent)
                    .clickable { onChange(value) },
            ) {
                Text(label, color = if (on) Color.Black else HS.textSecondary, fontWeight = FontWeight.Bold, fontSize = 15.sp)
            }
        }
    }
}

@Composable
private fun ColumnScope.ConferenceSide(
    current: Conference,
    favorites: Set<String>,
    onToggleFavorite: (Conference) -> Unit,
    onPick: (Conference) -> Unit,
) {
    val conferences = Edition.conferences
    FavoritesRow(
        title = "YOUR CONFERENCES",
        hint = "Tap ☆ on a conference to keep it here.",
        list = conferences.filter { it.id in favorites },
        key = { it.id },
        name = { it.shortName },
        onTap = onPick,
        onRemove = onToggleFavorite,
    ) { c ->
        ConferenceBadge(c, 30.dp)
        Text(c.shortName, fontWeight = FontWeight.Bold)
    }
    Spacer(Modifier.height(12.dp))
    PickerWheel(
        rows = conferences,
        key = { it.id },
        start = conferences.indexOfFirst { it.id == current.id },
        goLabel = { "Go to ${it.shortName}" },
        onPick = onPick,
    ) { c ->
        ConferenceBadge(c, 40.dp)
        Column(Modifier.weight(1f)) {
            Text(c.name, fontSize = 17.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(c.region, color = HS.textSecondary, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        Star(c.id in favorites, c.shortName) { onToggleFavorite(c) }
    }
}

@Composable
private fun ColumnScope.SchoolSide(
    current: Conference,
    favorites: Set<String>,
    onToggleTeam: (School) -> Unit,
    onPick: (Conference) -> Unit,
) {
    var query by rememberSaveable { mutableStateOf("") }
    val all = SchoolDirectory.all
    val shown = remember(query) { SchoolDirectory.search(query, all) }
    val wheelState = rememberLazyListState()
    val scope = rememberCoroutineScope()
    val haptics = LocalHapticFeedback.current

    FavoritesRow(
        title = "YOUR TEAMS",
        hint = "Tap ☆ on a school to keep it here. Your teams come first on Home and Scores.",
        list = all.filter { it.school.id in favorites },
        key = { it.school.id },
        name = { it.school.name },
        onTap = { onPick(it.conference) },
        onRemove = { onToggleTeam(it.school) },
    ) { e ->
        SchoolBadge(e.school, 30.dp)
        Text(e.school.name, fontWeight = FontWeight.Bold, maxLines = 1)
    }
    Spacer(Modifier.height(12.dp))
    SearchField(query, "Search ${all.size} schools") { query = it }
    Spacer(Modifier.height(8.dp))
    LetterBar(available = remember(shown) { shown.map { it.initial }.toSet() }) { letter ->
        val index = shown.indexOfFirst { it.initial == letter }
        if (index >= 0) {
            haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            scope.launch { wheelState.scrollToItem(index) }
        }
    }
    Spacer(Modifier.height(4.dp))
    if (shown.isEmpty()) {
        Text(
            "No school matches “${query.trim()}”.",
            color = HS.textSecondary, fontSize = 14.sp,
            modifier = Modifier.weight(1f).padding(top = 40.dp),
        )
        return
    }
    PickerWheel(
        rows = shown,
        listState = wheelState,
        key = { it.school.id },
        // Start on the first school of the conference that's open now.
        start = if (query.isBlank()) shown.indexOfFirst { it.conference.id == current.id } else 0,
        goLabel = { "Go to ${it.school.name}" },
        onPick = { onPick(it.conference) },
    ) { e ->
        SchoolBadge(e.school, 40.dp)
        Column(Modifier.weight(1f)) {
            Text(e.school.name, fontSize = 17.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(
                listOf(e.school.nickname, e.conference.shortName).filter { it.isNotBlank() }.joinToString(" · "),
                color = HS.textSecondary, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis,
            )
        }
        Star(e.school.id in favorites, e.school.name) { onToggleTeam(e.school) }
    }
}

/** Favorites as one-tap chips, each with an × to remove it, or a hint when
 *  there are none. */
@Composable
private fun <T> FavoritesRow(
    title: String,
    hint: String,
    list: List<T>,
    key: (T) -> String,
    name: (T) -> String,
    onTap: (T) -> Unit,
    onRemove: (T) -> Unit,
    chip: @Composable RowScope.(T) -> Unit,
) {
    Spacer(Modifier.height(18.dp))
    Text(
        title,
        color = HS.gold, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.2.sp,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp),
    )
    Spacer(Modifier.height(8.dp))
    if (list.isEmpty()) {
        Text(
            hint,
            color = HS.textSecondary, fontSize = 13.sp,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp),
        )
    } else {
        LazyRow(
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            contentPadding = PaddingValues(horizontal = 20.dp),
            modifier = Modifier.fillMaxWidth(),
        ) {
            items(list, key = key) { item ->
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(HS.surface)
                        .clickable { onTap(item) }
                        .padding(start = 6.dp, end = 6.dp, top = 6.dp, bottom = 6.dp),
                ) {
                    chip(item)
                    Box(
                        contentAlignment = Alignment.Center,
                        modifier = Modifier.size(30.dp).clip(CircleShape).clickable { onRemove(item) },
                    ) {
                        Icon(Icons.Filled.Close, "Remove ${name(item)} from favorites", tint = HS.textSecondary, modifier = Modifier.size(18.dp))
                    }
                }
            }
        }
    }
}

@Composable
private fun SearchField(text: String, placeholder: String, onChange: (String) -> Unit) {
    val focus = LocalFocusManager.current
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier.padding(horizontal = 20.dp).fillMaxWidth().height(44.dp)
            .clip(RoundedCornerShape(12.dp)).background(HS.surface).padding(horizontal = 12.dp),
    ) {
        Icon(Icons.Filled.Search, null, tint = HS.textSecondary, modifier = Modifier.size(20.dp))
        Box(Modifier.weight(1f)) {
            if (text.isEmpty()) Text(placeholder, color = HS.textSecondary, fontSize = 16.sp)
            BasicTextField(
                value = text,
                onValueChange = onChange,
                singleLine = true,
                textStyle = TextStyle(color = Color.White, fontSize = 16.sp),
                cursorBrush = SolidColor(HS.gold),
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                keyboardActions = androidx.compose.foundation.text.KeyboardActions(onSearch = { focus.clearFocus() }),
                modifier = Modifier.fillMaxWidth(),
            )
        }
        if (text.isNotEmpty()) {
            Icon(
                Icons.Filled.Clear, "Clear search", tint = HS.textSecondary,
                modifier = Modifier.size(20.dp).clickable { onChange(""); focus.clearFocus() },
            )
        }
    }
}

/**
 * A–Z under the search box: tap a letter, or slide along the bar, to spin the
 * wheel to the first school with that letter. Letters with no school are
 * dimmed and jump to the next letter that has one.
 */
@Composable
private fun LetterBar(available: Set<Char>, onLetter: (Char) -> Unit) {
    val letters = remember { ('A'..'Z').toList() }
    val pick by rememberUpdatedState(onLetter)
    val has by rememberUpdatedState(available)
    var width by remember { mutableIntStateOf(1) }
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .padding(horizontal = 20.dp)
            .fillMaxWidth()
            .height(30.dp)
            .onSizeChanged { width = it.width.coerceAtLeast(1) }
            .pointerInput(Unit) {
                awaitEachGesture {
                    var last: Char? = null
                    fun hit(x: Float) {
                        val touched = letters[(x / width * letters.size).toInt().coerceIn(0, letters.lastIndex)]
                        val target = letters.drop(letters.indexOf(touched)).firstOrNull { it in has }
                            ?: letters.lastOrNull { it in has }
                        if (target != null && target != last) {
                            last = target
                            pick(target)
                        }
                    }
                    val down = awaitFirstDown()
                    down.consume()
                    hit(down.position.x)
                    while (true) {
                        val event = awaitPointerEvent()
                        val change = event.changes.firstOrNull() ?: break
                        if (!change.pressed) break
                        change.consume()
                        hit(change.position.x)
                    }
                }
            }
            .semantics { contentDescription = "Jump to a letter" },
    ) {
        for (c in letters) {
            Text(
                c.toString(),
                textAlign = TextAlign.Center,
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                color = if (c in available) HS.gold else HS.textSecondary.copy(alpha = 0.35f),
                modifier = Modifier.weight(1f),
            )
        }
    }
}

@Composable
private fun Star(on: Boolean, name: String, onToggle: () -> Unit) {
    IconButton(onClick = onToggle) {
        Icon(
            if (on) Icons.Filled.Star else Icons.Filled.StarBorder,
            if (on) "Remove $name from favorites" else "Add $name to favorites",
            tint = HS.gold,
        )
    }
}

/**
 * A spinning wheel of rows with the middle one highlighted, filling the
 * height left (up to five rows), and a Go button for the middle row.
 */
@Composable
private fun <T> ColumnScope.PickerWheel(
    rows: List<T>,
    listState: LazyListState = rememberLazyListState(),
    key: (T) -> String,
    start: Int,
    goLabel: (T) -> String,
    onPick: (T) -> Unit,
    row: @Composable RowScope.(T) -> Unit,
) {
    val scope = rememberCoroutineScope()
    val fling = rememberSnapFlingBehavior(listState, SnapPosition.Center)
    LaunchedEffect(rows) { listState.scrollToItem(start.coerceIn(0, (rows.size - 1).coerceAtLeast(0))) }
    val centered by remember(rows) {
        derivedStateOf {
            val info = listState.layoutInfo
            val mid = (info.viewportStartOffset + info.viewportEndOffset) / 2
            info.visibleItemsInfo.minByOrNull { abs(it.offset + it.size / 2 - mid) }?.index ?: 0
        }
    }
    val chosen = rows.getOrNull(centered)

    BoxWithConstraints(Modifier.weight(1f).fillMaxWidth().padding(horizontal = 16.dp), contentAlignment = Alignment.Center) {
        val height = minOf(maxHeight, ROW * MAX_VISIBLE_ROWS)
        Box(Modifier.fillMaxWidth().height(height), contentAlignment = Alignment.Center) {
            Box(
                Modifier.fillMaxWidth().height(ROW)
                    .clip(RoundedCornerShape(18.dp))
                    .background(HS.surface)
                    .border(1.5.dp, HS.gold, RoundedCornerShape(18.dp))
            )
            LazyColumn(
                state = listState,
                flingBehavior = fling,
                contentPadding = PaddingValues(vertical = ((height - ROW) / 2).coerceAtLeast(0.dp)),
                modifier = Modifier.fillMaxSize(),
            ) {
                items(rows.size, key = { key(rows[it]) }) { index ->
                    val item = rows[index]
                    WheelRow(
                        index = index,
                        listState = listState,
                        onTap = {
                            if (index == centered) onPick(item)
                            else scope.launch { listState.animateScrollToItem(index) }
                        },
                    ) { row(item) }
                }
            }
        }
    }

    Button(
        onClick = { chosen?.let(onPick) },
        enabled = chosen != null,
        colors = ButtonDefaults.buttonColors(containerColor = HS.gold, contentColor = Color.Black),
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 12.dp).height(52.dp),
    ) {
        Text(chosen?.let(goLabel) ?: "", fontSize = 17.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/** One wheel row; tilts and fades with its distance from the middle. */
@Composable
private fun WheelRow(
    index: Int,
    listState: LazyListState,
    onTap: () -> Unit,
    content: @Composable RowScope.() -> Unit,
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier
            .fillMaxWidth()
            .height(ROW)
            .graphicsLayer {
                val info = listState.layoutInfo
                val item = info.visibleItemsInfo.firstOrNull { it.index == index }
                if (item != null) {
                    val mid = (info.viewportStartOffset + info.viewportEndOffset) / 2f
                    val d = ((item.offset + item.size / 2f) - mid) / item.size  // rows from center
                    rotationX = (-d * 22f).coerceIn(-70f, 70f)
                    val k = 1f - (abs(d) * 0.12f).coerceAtMost(0.35f)
                    scaleX = k
                    scaleY = k
                    alpha = 1f - (abs(d) * 0.3f).coerceAtMost(0.75f)
                    cameraDistance = 12f * density
                }
            }
            .clip(RoundedCornerShape(18.dp))
            .clickable(onClick = onTap)
            .padding(horizontal = 14.dp),
        content = content,
    )
}

/** A conference's monogram in its color (no conference logos, like schools). */
@Composable
fun ConferenceBadge(conference: Conference, size: Dp) {
    Box(
        contentAlignment = Alignment.Center,
        modifier = Modifier
            .size(size)
            .clip(CircleShape)
            .background(hexColor(conference.colorHex))
            .border(1.dp, Color.White.copy(alpha = 0.3f), CircleShape),
    ) {
        Text(conference.abbreviation, color = Color.White, fontWeight = FontWeight.Black, fontSize = (size.value * 0.3f).sp, maxLines = 1)
    }
}

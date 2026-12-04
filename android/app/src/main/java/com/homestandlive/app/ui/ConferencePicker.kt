package com.homestandlive.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.snapping.SnapPosition
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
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
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.Conferences
import com.homestandlive.app.model.Edition
import kotlinx.coroutines.launch
import kotlin.math.abs

private val ROW = 72.dp
private const val VISIBLE_ROWS = 5

/**
 * The conference selector the launch animation zooms into: favorites on top
 * for one tap, and a wheel of every conference to spin through. Tap a row to
 * bring it to the middle, tap the middle row (or Go) to open it.
 */
@Composable
fun ConferencePicker(
    current: Conference,
    favorites: Set<String>,
    onToggleFavorite: (Conference) -> Unit,
    onPick: (Conference) -> Unit,
) {
    val conferences = Edition.conferences
    val count = conferences.size + 1          // + "more coming" row
    val listState = rememberLazyListState()
    val scope = rememberCoroutineScope()
    val fling = rememberSnapFlingBehavior(listState, SnapPosition.Center)

    LaunchedEffect(Unit) {
        listState.scrollToItem(conferences.indexOfFirst { it.id == current.id }.coerceAtLeast(0))
    }
    val centered by remember {
        derivedStateOf {
            val info = listState.layoutInfo
            val mid = (info.viewportStartOffset + info.viewportEndOffset) / 2
            info.visibleItemsInfo.minByOrNull { abs(it.offset + it.size / 2 - mid) }?.index ?: 0
        }
    }
    val chosen = conferences.getOrNull(centered)

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier.fillMaxSize().background(HS.background).statusBarsPadding().navigationBarsPadding(),
    ) {
        Spacer(Modifier.height(20.dp))
        BrandMark(52.dp)
        Spacer(Modifier.height(10.dp))
        Text("Choose your conference", fontSize = 24.sp, fontWeight = FontWeight.Black)
        Text("Spin the wheel or tap a favorite", color = HS.textSecondary, fontSize = 14.sp)

        // Favorites
        Spacer(Modifier.height(22.dp))
        Text(
            "YOUR CONFERENCES",
            color = HS.gold, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.2.sp,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp),
        )
        Spacer(Modifier.height(8.dp))
        val favs = conferences.filter { it.id in favorites }
        if (favs.isEmpty()) {
            Text(
                "Tap ☆ on a conference to keep it here.",
                color = HS.textSecondary, fontSize = 13.sp,
                modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp),
            )
        } else {
            LazyRow(
                horizontalArrangement = Arrangement.spacedBy(10.dp),
                contentPadding = PaddingValues(horizontal = 20.dp),
                modifier = Modifier.fillMaxWidth(),
            ) {
                items(favs, key = { it.id }) { c ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(HS.surface)
                            .clickable { onPick(c) }
                            .padding(start = 6.dp, end = 14.dp, top = 6.dp, bottom = 6.dp),
                    ) {
                        ConferenceBadge(c, 30.dp)
                        Text(c.shortName, fontWeight = FontWeight.Bold)
                    }
                }
            }
        }

        // The wheel
        Spacer(Modifier.height(18.dp))
        Box(Modifier.fillMaxWidth().height(ROW * VISIBLE_ROWS).padding(horizontal = 16.dp), contentAlignment = Alignment.Center) {
            Box(
                Modifier.fillMaxWidth().height(ROW)
                    .clip(RoundedCornerShape(18.dp))
                    .background(HS.surface)
                    .border(1.5.dp, HS.gold, RoundedCornerShape(18.dp))
            )
            LazyColumn(
                state = listState,
                flingBehavior = fling,
                contentPadding = PaddingValues(vertical = ROW * (VISIBLE_ROWS / 2)),
                modifier = Modifier.fillMaxSize(),
            ) {
                items(count) { index ->
                    val c = conferences.getOrNull(index)
                    WheelRow(
                        index = index,
                        listState = listState,
                        onTap = {
                            if (index == centered && c != null) onPick(c)
                            else scope.launch { listState.animateScrollToItem(index) }
                        },
                    ) {
                        if (c != null) {
                            ConferenceBadge(c, 40.dp)
                            Column(Modifier.weight(1f)) {
                                Text(c.name, fontSize = 17.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                                Text(c.region, color = HS.textSecondary, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                            }
                            IconButton(onClick = { onToggleFavorite(c) }) {
                                val fav = c.id in favorites
                                Icon(
                                    if (fav) Icons.Filled.Star else Icons.Filled.StarBorder,
                                    if (fav) "Remove ${c.shortName} from favorites" else "Add ${c.shortName} to favorites",
                                    tint = HS.gold,
                                )
                            }
                        } else {
                            Text(
                                "More NAIA conferences coming soon",
                                color = HS.textSecondary, fontSize = 15.sp, textAlign = TextAlign.Center,
                                modifier = Modifier.weight(1f),
                            )
                        }
                    }
                }
            }
        }

        Spacer(Modifier.weight(1f))
        Button(
            onClick = { chosen?.let(onPick) },
            enabled = chosen != null,
            colors = ButtonDefaults.buttonColors(containerColor = HS.gold, contentColor = Color.Black),
            modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 16.dp).height(52.dp),
        ) {
            Text(chosen?.let { "Go to ${it.shortName}" } ?: "More coming soon", fontSize = 17.sp, fontWeight = FontWeight.Bold)
        }
    }
}

/** One wheel row; tilts and fades with its distance from the middle. */
@Composable
private fun WheelRow(
    index: Int,
    listState: androidx.compose.foundation.lazy.LazyListState,
    onTap: () -> Unit,
    content: @Composable androidx.compose.foundation.layout.RowScope.() -> Unit,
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

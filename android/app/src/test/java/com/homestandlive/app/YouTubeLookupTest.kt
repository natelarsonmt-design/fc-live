package com.homestandlive.app

import com.homestandlive.app.data.SampleData
import com.homestandlive.app.data.YouTubeLookup
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant
import java.time.ZoneId

class YouTubeLookupTest {
    private fun fixture(name: String): String =
        requireNotNull(javaClass.classLoader?.getResource(name)) { "missing fixture $name" }.readText()

    private val now = Instant.parse("2026-12-04T17:33:00Z")
    private val zone = ZoneId.of("America/Denver")
    private val desktop by lazy { YouTubeLookup.broadcasts(fixture("youtube-streams-desktop.html")) }

    private fun game(sport: Sport, away: School, date: String, status: GameStatus = GameStatus.FINISHED, home: School = SampleData.carroll) =
        Game("g", sport, GameTeamSide(home), GameTeamSide(away), Instant.parse(date), status,
            videoURL = "https://www.youtube.com/@carrollathletics")

    private fun pick(g: Game) = YouTubeLookup.pick(g, desktop, now, zone)?.id

    @Test fun readsChannelLinks() {
        assertEquals("https://www.youtube.com/@MontanaTechAthletics",
            YouTubeLookup.channelURL("https://www.youtube.com/@MontanaTechAthletics/streams"))
        assertEquals("https://www.youtube.com/channel/UC1MDZ7BltjEDkko7JuSl1bA",
            YouTubeLookup.channelURL("https://www.youtube.com/channel/UC1MDZ7BltjEDkko7JuSl1bA"))
        assertEquals("https://www.youtube.com/user/montanatechathletics",
            YouTubeLookup.channelURL("http://youtube.com/user/montanatechathletics"))
        assertNull(YouTubeLookup.channelURL("https://www.youtube.com/watch?v=ws776fOZc00"))
        assertNull(YouTubeLookup.channelURL("https://www.youtube.com/live/WWQHAbCIIy8"))
        assertNull(YouTubeLookup.channelURL("https://midcosportsplus.com/"))
    }

    @Test fun readsDesktopChannelPage() {
        assertEquals(8, desktop.size)
        assertTrue(desktop[0].live)
        assertEquals(java.time.LocalDate.of(2026, 12, 5), desktop[1].scheduledDay)
        assertEquals("ws776fOZc00", desktop[2].id)
        assertEquals("Carroll Men's Basketball vs MSU-Northern", desktop[2].title)
        assertEquals("Streamed 13h ago", desktop[2].age)
    }

    @Test fun readsMobileChannelPage() {
        val list = YouTubeLookup.broadcasts(fixture("youtube-streams-mobile.html"))
        assertEquals(listOf("up0Carr0001", "ws776fOZc00"), list.map { it.id })
        assertEquals("Carroll Men's Basketball vs Montana Western & Senior Night", list[0].title)
        assertEquals(Instant.parse("2026-12-07T00:00:00Z"), list[0].startTime)
        assertEquals("Streamed 13 hours ago", list[1].age)
    }

    @Test fun picksTheGamesBroadcast() {
        // MSUN at Carroll, Dec 3: one stream carried the doubleheader.
        assertEquals("ws776fOZc00", pick(game(Sport.MENS_BASKETBALL, SampleData.msuNorthern, "2026-12-04T02:30:00Z")))
        assertEquals("ws776fOZc00", pick(game(Sport.WOMENS_BASKETBALL, SampleData.msuNorthern, "2026-12-04T00:30:00Z")))
        // Rocky at Carroll, Nov 21: separate men's and women's streams.
        assertEquals("Hk0GsZXuQUc", pick(game(Sport.MENS_BASKETBALL, SampleData.rockyMountain, "2026-11-22T02:00:00Z")))
        assertEquals("lx8t4_hqy3w", pick(game(Sport.WOMENS_BASKETBALL, SampleData.rockyMountain, "2026-11-22T00:00:00Z")))
        // Tournament game on a neutral floor, named by school only.
        assertEquals("Cd9sCvin-LE", pick(game(Sport.MENS_BASKETBALL, SampleData.collegeOfIdaho, "2026-11-30T20:00:00Z")))
        // Scheduled for tomorrow.
        assertEquals("sch0Carr001", pick(game(Sport.WOMENS_BASKETBALL, SampleData.montanaTech, "2026-12-06T00:30:00Z", GameStatus.UPCOMING)))
        assertEquals("yl8W8I3H0sQ", pick(game(Sport.VOLLEYBALL, SampleData.bismarckState, "2026-11-05T01:00:00Z")))
    }

    @Test fun skipsBroadcastsOfOtherGames() {
        // Same matchup a year earlier.
        assertNull(pick(game(Sport.MENS_BASKETBALL, SampleData.msuNorthern, "2025-12-04T02:30:00Z")))
        // Right day, other opponent; right teams, other sport.
        assertNull(pick(game(Sport.MENS_BASKETBALL, SampleData.montanaWestern, "2026-12-04T02:30:00Z")))
        assertNull(pick(game(Sport.FOOTBALL, SampleData.rockyMountain, "2026-11-22T02:00:00Z")))
    }

    @Test fun doubleheaderStartsAtTheSecondGame() {
        // Carroll's 12/3 stream: women at 5 p.m. MT, then men at 7.
        val page = """"liveBroadcastDetails":{"isLiveNow":false,"startTimestamp":"2026-12-03T23:40:50+00:00","endTimestamp":"2026-12-04T04:07:57+00:00"}"""
        val start = requireNotNull(YouTubeLookup.streamStart(page))
        assertEquals(Instant.parse("2026-12-03T23:40:50Z"), start)
        // Men's tip is 2:19:10 in; start a minute before.
        assertEquals(8290, YouTubeLookup.offset(start, Instant.parse("2026-12-04T02:00:00Z")))
        // The women's game opened the stream: play from the top.
        assertNull(YouTubeLookup.offset(start, Instant.parse("2026-12-04T00:00:00Z")))
        // Still on the air: no start time to jump from.
        assertNull(YouTubeLookup.streamStart(""""liveBroadcastDetails":{"isLiveNow":true,"startTimestamp":"2026-12-03T23:40:50+00:00"}"""))
    }

    @Test fun liveGameTakesTheChannelsLiveStream() {
        val live = game(Sport.VOLLEYBALL, SampleData.providence, "2026-12-04T17:00:00Z", GameStatus.LIVE)
        assertEquals("lv0Saints01", pick(live))
        // A stream live now is not last night's game.
        assertNull(YouTubeLookup.pick(game(Sport.VOLLEYBALL, SampleData.providence, "2026-11-20T17:00:00Z"),
            desktop.take(1), now, zone))
    }
}

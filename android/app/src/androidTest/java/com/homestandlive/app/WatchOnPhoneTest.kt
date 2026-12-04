package com.homestandlive.app

import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Rect
import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.uiautomator.By
import androidx.test.uiautomator.UiDevice
import androidx.test.uiautomator.StaleObjectException
import androidx.test.uiautomator.Until
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File

/**
 * Taps Watch the way a fan would and checks the video's picture shows on a
 * real phone (the emulator's VP9 decoder stalls WebView video, so this runs
 * in Firebase Test Lab, which also records the run as a video).
 *
 * The game: MSU-Northern at Carroll men's basketball, Dec 3 2026, the second
 * game of a doubleheader stream, so it also shows the jump to the men's tip.
 */
@RunWith(AndroidJUnit4::class)
class WatchOnPhoneTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val device = UiDevice.getInstance(instrumentation)
    private val pkg = "com.homestandlive.app"
    private val shots by lazy {
        File(instrumentation.targetContext.getExternalFilesDir(null), "watch-test").apply { mkdirs() }
    }

    @Test fun watchShowsThePicture() {
        // A sleeping screen shows nothing to find or photograph.
        device.wakeUp()
        device.executeShellCommand("wm dismiss-keyguard")
        val ctx = instrumentation.targetContext
        val launch = requireNotNull(ctx.packageManager.getLaunchIntentForPackage(pkg))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
        ctx.startActivity(launch)
        device.wait(Until.hasObject(By.pkg(pkg).depth(0)), 15_000)

        pickFrontier()
        tap("Scores")
        tap("Men's Basketball")
        shot("1-scores")

        val game = findGame(away = "MSU-Northern", home = "Carroll")
        assertNotNull("MSU-Northern at Carroll not found on Scores", game)
        device.click(game!!.centerX(), game.centerY())
        device.wait(Until.hasObject(By.text("MSUN at CARR")), 15_000)
        shot("2-game")

        tap("Watch")
        // Give the stream lookup, the embed and the first frames time to land,
        // then look three times, ten seconds apart (a dark moment or a
        // buffering spinner shouldn't fail it).
        Thread.sleep(40_000)
        var best = 0f
        for (i in 1..3) {
            val file = shot("3-watching-$i")
            val box = device.findObject(By.clazz("android.webkit.WebView"))?.visibleBounds ?: videoArea()
            val lit = box?.let { litShare(file, it) } ?: 0f
            Log.i(TAG, "look $i: video box $box, ${(lit * 100).toInt()}% of it lit")
            best = maxOf(best, lit)
            if (i < 3) Thread.sleep(10_000)
        }
        assertTrue("Video box stayed dark (best ${(best * 100).toInt()}% lit)", best > 0.15f)
    }

    /** The launch picker (after the splash) can rest on any conference:
     *  tap Frontier (a favorite chip, or turn the wheel to it), then go. */
    private fun pickFrontier() {
        assertNotNull("Conference picker never showed",
            device.wait(Until.findObject(By.textStartsWith("Go to ")), 30_000))
        val w = device.displayWidth
        val h = device.displayHeight
        repeat(25) {
            boundsOf("Go to Frontier").firstOrNull()?.let {
                device.click(it.centerX(), it.centerY()); device.waitForIdle(3_000); return
            }
            if (device.hasObject(By.text("Scores"))) return
            val frontier = boundsOf("Frontier Conference").firstOrNull() ?: boundsOf("Frontier").firstOrNull()
            if (frontier != null) device.click(frontier.centerX(), frontier.centerY())
            else device.swipe(w / 2, (h * 0.75).toInt(), w / 2, (h * 0.6).toInt(), 30)
            Thread.sleep(1_200)
        }
        throw AssertionError("Couldn't pick the Frontier")
    }

    /** Where each match for [text] is right now. The scores refresh while
     *  the test reads them, which turns found objects stale; read the
     *  positions in one go and try again if that happens. */
    private fun boundsOf(text: String): List<Rect> {
        repeat(5) {
            try {
                return device.findObjects(By.text(text)).map { it.visibleBounds }
            } catch (_: StaleObjectException) {
                Thread.sleep(300)
            }
        }
        return emptyList()
    }

    private fun tap(text: String) {
        device.wait(Until.hasObject(By.text(text)), 15_000)
        // The topmost match: filter pills and buttons sit above list rows.
        val at = boundsOf(text).minByOrNull { it.top }
        assertNotNull("\"$text\" not on screen", at)
        device.click(at!!.centerX(), at.centerY())
        device.waitForIdle(3_000)
        Thread.sleep(1_500)
    }

    /** Scrolls Scores back in time to the game row (away name with the home
     *  name just under it) and returns where it is. */
    private fun findGame(away: String, home: String): Rect? {
        val w = device.displayWidth
        val h = device.displayHeight
        repeat(30) {
            val homes = boundsOf(home)
            boundsOf(away).firstOrNull { a ->
                homes.any { it.top - a.top in 1..(a.height() * 3) }
            }?.let { return it }
            device.swipe(w / 2, (h * 0.38).toInt(), w / 2, (h * 0.62).toInt(), 25)
            Thread.sleep(800)
        }
        return null
    }

    /** Where the player sits when the WebView isn't in the accessibility
     *  tree: the 16:9 box under the page title (16dp side margins). */
    private fun videoArea(): Rect? {
        val title = device.findObject(By.text("MSUN at CARR"))?.visibleBounds ?: return null
        val margin = (16 * instrumentation.targetContext.resources.displayMetrics.density).toInt()
        val w = device.displayWidth - 2 * margin
        val top = title.bottom + margin * 2
        return Rect(margin, top, margin + w, top + w * 9 / 16)
    }

    private fun shot(name: String): File {
        val file = File(shots, "$name.png")
        device.takeScreenshot(file)
        return file
    }

    /** The share of the box that isn't near-black, on a 40x24 grid. */
    private fun litShare(file: File, box: Rect): Float {
        val bmp = BitmapFactory.decodeFile(file.path) ?: return 0f
        var lit = 0
        var all = 0
        for (gx in 0 until 40) for (gy in 0 until 24) {
            val x = box.left + (box.width() * (gx + 0.5f) / 40).toInt()
            val y = box.top + (box.height() * (gy + 0.5f) / 24).toInt()
            if (x !in 0 until bmp.width || y !in 0 until bmp.height) continue
            val c = bmp.getPixel(x, y)
            all++
            if (Color.red(c) + Color.green(c) + Color.blue(c) > 90) lit++
        }
        return if (all == 0) 0f else lit.toFloat() / all
    }

    private companion object {
        const val TAG = "WatchOnPhoneTest"
    }
}

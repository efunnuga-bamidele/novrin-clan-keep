package org.novrin.clankeep

import android.Manifest
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.util.Log
import androidx.lifecycle.Lifecycle
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.json.JSONObject
import org.json.JSONTokener
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

@RunWith(AndroidJUnit4::class)
class ShellTest {
    /** The value of a line of JavaScript, as JSON. */
    private fun ActivityScenario<MainActivity>.js(code: String): String {
        val done = CountDownLatch(1)
        var value = "no answer"
        onActivity { it.page.evaluateJavascript(code) { v -> value = v; done.countDown() } }
        done.await(20, TimeUnit.SECONDS)
        return value
    }

    private fun waitFor(what: String, seconds: Int = 60, condition: () -> Boolean) {
        val end = System.currentTimeMillis() + seconds * 1000L
        while (!condition()) { check(System.currentTimeMillis() < end) { "Waited $seconds s for: $what" }; Thread.sleep(200) }
    }

    private fun opened(test: (ActivityScenario<MainActivity>) -> Unit) = ActivityScenario.launch(MainActivity::class.java).use {
        waitFor("the page") { it.js("typeof window.selfTest") == "\"function\"" }
        test(it)
    }

    @Test fun thePagePassesItsOwnTest() = opened { app ->
        app.js("window.selfTest().then(r => { window.tested = JSON.stringify(r) }, e => { window.tested = JSON.stringify({ ok: false, lines: [String(e)] }) }); 0")
        waitFor("the self-test", 240) { app.js("typeof window.tested") == "\"string\"" }
        val result = JSONObject(JSONTokener(app.js("window.tested")).nextValue() as String)
        val lines = result.getJSONArray("lines").let { all -> List(all.length()) { all.getString(it) } }
        lines.forEach { Log.i("SelfTest", it) }
        assertTrue(lines.joinToString("\n"), result.getBoolean("ok"))
    }

    @Test fun theAppMayNotUseTheInternet() = opened { app ->
        app.onActivity { assertEquals(PackageManager.PERMISSION_DENIED, it.checkSelfPermission(Manifest.permission.INTERNET)) }
    }

    @Test fun turningKeepsThePage() = opened { app ->
        var before: MainActivity? = null
        app.js("window.stays = 7")
        app.onActivity { before = it; it.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE }
        waitFor("the screen to turn", 20) { var turned = false; app.onActivity { turned = it.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE }; turned }
        app.onActivity { assertSame(before, it) }
        assertEquals("7", app.js("window.stays"))
        waitFor("the field to fill the screen", 20) { app.js("window.misfit()") == "\"\"" }
    }

    @Test fun thePageIsAskedBeforeGoingBack() = opened { app ->
        app.js("window.asked = 0; window.theirs = window.novrinEvent; window.novrinEvent = (e, v) => e === 'back' ? ++window.asked < 2 : window.theirs(e, v); 0")
        app.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        waitFor("the first question", 10) { app.js("window.asked") == "1" }
        Thread.sleep(1500)
        assertEquals(Lifecycle.State.RESUMED, app.state)
        app.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        waitFor("the app to go to the background", 10) { app.state == Lifecycle.State.CREATED }
    }
}

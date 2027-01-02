package org.novrin.clankeep

import android.annotation.SuppressLint
import android.app.AlertDialog
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.os.Bundle
import android.os.SystemClock
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.util.Log
import android.view.ViewGroup
import android.view.ViewGroup.MarginLayoutParams
import android.webkit.JavascriptInterface
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.addCallback
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts.CreateDocument
import androidx.activity.result.contract.ActivityResultContracts.OpenDocument
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.abs
import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

/** Clan Keep for Android: one WebView around the page in `play/src`. What the two say to each other is in `play/src/shell.ts`. */
class MainActivity : ComponentActivity() {
    internal lateinit var page: WebView
    private lateinit var files: KeepFiles

    /** One after the other, in the order the page asked. */
    private val work = Executors.newSingleThreadExecutor()
    private var insets = JSONObject(mapOf("top" to 0, "right" to 0, "bottom" to 0, "left" to 0))
    private var inFront = false
    private val isTest get() = applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0

    // The dialogs of the system: who waits for the answer, and what is to be written
    private var exporting: Pair<Int, String>? = null
    private var importing: Int? = null
    private val exportDialog = registerForActivityResult(CreateDocument("application/json")) { to ->
        val (id, text) = exporting ?: return@registerForActivityResult lost(to)
        exporting = null
        if (to == null) answer(id, true, false) else answering(id) { save(to, text); true }
    }
    private val importDialog = registerForActivityResult(OpenDocument()) { from ->
        val id = importing ?: return@registerForActivityResult
        importing = null
        if (from == null) answer(id, true, null) else answering(id) { load(from) }
    }

    @SuppressLint("SetJavaScriptEnabled") // the app's own page, which can load nothing else
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(SystemBarStyle.dark(Color.TRANSPARENT), SystemBarStyle.dark(Color.TRANSPARENT))
        super.onCreate(savedInstanceState)
        files = KeepFiles(File(filesDir, "keep"))
        page = WebView(this)
        page.setBackgroundColor(getColor(R.color.teal))
        page.overScrollMode = WebView.OVER_SCROLL_NEVER
        page.settings.apply {
            javaScriptEnabled = true
            allowFileAccess = false
            allowContentAccess = false
            blockNetworkLoads = true
            setGeolocationEnabled(false)
            setSupportZoom(false)
            // The page enlarges its letters by itself, as far as there is room
            textZoom = 100
            mediaPlaybackRequiresUserGesture = false
        }
        page.webViewClient = Client()
        page.addJavascriptInterface(Bridge(), "novrinShell")
        ViewCompat.setOnApplyWindowInsetsListener(page) { _, all ->
            val i = all.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            val scale = resources.displayMetrics.density.toDouble()
            insets = JSONObject(mapOf("top" to i.top / scale, "right" to i.right / scale, "bottom" to i.bottom / scale, "left" to i.left / scale))
            tell("insets", insets)
            WindowInsetsCompat.CONSUMED
        }
        setContentView(page)
        onBackPressedDispatcher.addCallback(this) { back() }
        page.loadUrl("$ORIGIN/index.html")
        demo(intent)
    }

    override fun onNewIntent(intent: Intent) { super.onNewIntent(intent); demo(intent) }

    /** For pictures, in debug builds only: `adb shell am start … --es demo city`. The log says when it can be seen. */
    private fun demo(intent: Intent) {
        val name = intent.getStringExtra("demo")?.takeIf { isTest && Regex("[a-z]+").matches(it) } ?: return
        // Again until the page is there, and then until it has drawn everything
        fun ask(code: String, then: (String) -> Unit) {
            if (!isDestroyed) page.evaluateJavascript(code) { said -> if (said == "null" || said == "false") page.postDelayed({ ask(code, then) }, 200) else then(said) }
        }
        ask("window.demo ? (window.demo('$name'), true) : false") { ask("window.demoSaid ?? null") { Log.i("Demo", it.trim('"')) } }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        tell("letters", newConfig.fontScale)
        page.postDelayed({ fit(5) }, 100)
    }

    /**
     * A WebView reckons its size in points only when its size in pixels changes. When the density comes after the size, as on a folding phone,
     * the page keeps the points of the old density and no longer fills the view. One pixel less, and back again, makes it reckon anew.
     */
    private fun fit(tries: Int) {
        if (isDestroyed) return
        page.evaluateJavascript("[innerWidth * devicePixelRatio, innerHeight * devicePixelRatio]") { said ->
            val (w, h) = try { JSONArray(said).let { it.getDouble(0) to it.getDouble(1) } } catch (_: Exception) { return@evaluateJavascript }
            val fits = abs(w - page.width) <= 4 && abs(h - page.height) <= 4
            Log.i("Fit", "view ${page.width}x${page.height}, page ${w.toInt()}x${h.toInt()}, density ${resources.displayMetrics.density}${if (fits) "" else ", mended"}")
            if (fits || tries == 0) return@evaluateJavascript
            margin(1)
            page.postDelayed({ margin(0); page.postDelayed({ fit(tries - 1) }, 300) }, 100)
        }
    }

    private fun margin(pixels: Int) { page.layoutParams = (page.layoutParams as MarginLayoutParams).apply { bottomMargin = pixels } }

    override fun onStart() { super.onStart(); tell("resumed") }
    // The WebView is not halted here: what the page saves now must still get through.
    override fun onStop() { tell("paused"); super.onStop() }
    override fun onWindowFocusChanged(hasFocus: Boolean) { super.onWindowFocusChanged(hasFocus); inFront = hasFocus; tell("front", hasFocus) }
    override fun onDestroy() { work.shutdown(); page.destroy(); super.onDestroy() }

    /** The page is asked first. When it has no use for it, or does not answer, the app goes to the background and keeps its village. */
    private fun back() {
        var open = true
        val leave = Runnable { if (open) { open = false; moveTaskToBack(true) } }
        page.postDelayed(leave, 1000)
        page.evaluateJavascript("window.novrinEvent?.('back') === true") { used ->
            if (used == "true") open = false
            page.removeCallbacks(leave)
            leave.run()
        }
    }

    private fun tell(event: String, value: Any? = null) = page.evaluateJavascript("window.novrinEvent?.('$event', ${value ?: "null"})", null)

    // MARK: What the page may ask

    private inner class Bridge {
        /** Called on a thread of the WebView. */
        @JavascriptInterface
        fun call(id: Int, method: String, name: String, text: String) = runOnUiThread {
            when (method) {
                "info" -> answer(id, true, JSONObject(mapOf("kind" to "android", "version" to packageManager.getPackageInfo(packageName, 0).versionName, "insets" to insets, "inFront" to inFront, "isTest" to isTest, "letters" to resources.configuration.fontScale.toDouble())))
                "read" -> answering(id) { files.read(name) }
                "write" -> answering(id) { files.write(name, text) }
                "list" -> answering(id) { JSONArray(files.list()) }
                "setAside" -> answering(id) { files.setAside(name) }
                "remove" -> answering(id) { files.remove(name) }
                "export" -> dialog(id) { KeepFiles.plain(name); exporting = id to text; exportDialog.launch(name) }
                "import" -> dialog(id) { importing = id; importDialog.launch(arrayOf("application/json", "text/plain", "application/octet-stream")) }
                "leaveFullScreen" -> answer(id, true, false)
                "closed" -> answer(id, true, true)
                else -> answer(id, false, "No such call")
            }
        }
    }

    private fun dialog(id: Int, open: () -> Unit) {
        if (exporting != null || importing != null) return answer(id, false, "A dialog is open already")
        // Without an app for files the system throws.
        try { open() } catch (e: RuntimeException) { exporting = null; importing = null; answer(id, false, e.message) }
    }

    private fun answering(id: Int, what: () -> Any?) {
        if (work.isShutdown) return
        work.execute {
            val (ok, value) = Mishaps.attempt(what)
            runOnUiThread { answer(id, ok, value) }
        }
    }

    private fun answer(id: Int, ok: Boolean, value: Any?) {
        if (isDestroyed) return
        Mishaps.withMemory({ send(id, ok, value) }) { send(id, false, it) }
    }

    private fun send(id: Int, ok: Boolean, value: Any?) {
        page.evaluateJavascript("window.novrinAnswer?.($id, $ok, ${if (value is String) JSONObject.quote(value) else value ?: "null"})", null)
    }

    private fun save(to: Uri, text: String) {
        val bytes = KeepFiles.bytes(text)
        (contentResolver.openOutputStream(to, "wt") ?: throw IOException("The file cannot be written")).use { it.write(bytes) }
    }

    /** The system ended the app while the dialog was open, and the text went with it. The page has started anew and waits for no answer. */
    private fun lost(to: Uri?) {
        if (to == null) return
        work.execute {
            try {
                val size = contentResolver.query(to, arrayOf(OpenableColumns.SIZE), null, null, null)?.use { if (it.moveToFirst() && !it.isNull(0)) it.getLong(0) else null }
                if (contentResolver.openInputStream(to).use { Mishaps.isEmpty(size, it) }) DocumentsContract.deleteDocument(contentResolver, to)
            } catch (e: Exception) { Log.w("Export", "The empty file stays", e) }
        }
        Toast.makeText(this, "The export failed. Please export your village again.", Toast.LENGTH_LONG).show()
    }

    private fun load(from: Uri): JSONObject {
        val text = (contentResolver.openInputStream(from) ?: throw IOException("The file cannot be read")).use { KeepFiles.text(it, KeepFiles.IMPORT_LIMIT) }
        val name = contentResolver.query(from, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null }
        return JSONObject(mapOf("name" to (name ?: "village.json"), "text" to text))
    }

    private fun brokeAgain() {
        // A WebView without its process must not be used any more
        (page.parent as? ViewGroup)?.removeView(page)
        page.destroy()
        if (isFinishing || isDestroyed) return
        AlertDialog.Builder(this)
            .setTitle("Clan Keep stopped twice in a short time")
            .setMessage("Your village is as it was saved last.")
            .setPositiveButton("Start again") { _, _ -> recreate() }
            .setNegativeButton("Close") { _, _ -> finish() }
            .setCancelable(false)
            .show()
    }

    // MARK: The page's own files, and nothing else

    private inner class Client : WebViewClient() {
        private val policy = assets.open("policy.txt").use { it.readBytes().decodeToString() }

        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest) = true

        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse {
            val path = request.url.path.orEmpty().trimStart('/')
            val type = TYPES[path.substringAfterLast('.').lowercase()]
            if ("${request.url.scheme}://${request.url.authority}" != ORIGIN || type == null || ".." in path) return nothing(403, "Forbidden")
            val file = try { assets.open(path) } catch (_: IOException) { return nothing(404, "Not Found") }
            val headers = mapOf("Content-Security-Policy" to policy, "X-Content-Type-Options" to "nosniff", "Cache-Control" to "no-store")
            return WebResourceResponse(type, if (type.startsWith("text/")) "utf-8" else null, 200, "OK", headers, file)
        }

        private fun nothing(code: Int, why: String) = WebResourceResponse("text/plain", "utf-8", code, why, emptyMap(), ByteArrayInputStream(ByteArray(0)))

        /** The page broke off or the system took its memory: it starts again with what it saved last. The second time in a row the player decides. */
        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
            if (breaks.mayRestart(SystemClock.elapsedRealtime())) recreate() else brokeAgain()
            return true
        }
    }

    internal companion object {
        /** Here, because every new start of the page is a new activity. */
        private val breaks = Mishaps.Breaks()
        /** `.invalid` belongs to nobody, ever. */
        const val ORIGIN = "https://clankeep.invalid"
        val TYPES = mapOf(
            "html" to "text/html", "js" to "text/javascript", "css" to "text/css", "json" to "application/json", "txt" to "text/plain",
            "webp" to "image/webp", "png" to "image/png", "jpg" to "image/jpeg", "svg" to "image/svg+xml", "woff2" to "font/woff2", "wasm" to "application/wasm",
            "m4a" to "audio/mp4", "mp3" to "audio/mpeg", "ogg" to "audio/ogg", "wav" to "audio/wav",
        )
    }
}

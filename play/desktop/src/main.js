// Clan Keep for Windows: one window around the page in play/src. No internet, no permissions, no other pages.
"use strict";
const { app, BrowserWindow, Menu, dialog, ipcMain, protocol, screen, session } = require("electron");
const fs = require("node:fs");
const path = require("node:path");
const { openFolder, plain, readWhole, writeWhole } = require("./files");

const ORIGIN = "app://clankeep";
const WEB = app.isPackaged ? path.join(app.getAppPath(), "web") : path.join(__dirname, "../../dist/web");
// The self-test is for builds made for it (`npm run dist:test`) and for the source folder, never for the published app.
const testFolder = (!app.isPackaged || require("../package.json").novrinSelfTest === true) && process.env.NOVRIN_SELFTEST ? path.resolve(process.env.NOVRIN_SELFTEST) : null;

if (testFolder) {
  fs.mkdirSync(testFolder, { recursive: true });
  app.setPath("userData", path.join(testFolder, "data"));
  app.setActivationPolicy?.("accessory");
  // Computers without a graphics card, as at GitHub
  app.commandLine.appendSwitch("enable-unsafe-swiftshader");
} else app.setPath("userData", path.join(app.getPath("appData"), "Novrin Clan Keep"));

// The village for the pictures. The published app does not contain it.
const DEMO = app.isPackaged ? path.join(process.resourcesPath, "demo") : path.join(__dirname, "../../test/demo/demo");

protocol.registerSchemesAsPrivileged([{ scheme: "app", privileges: { standard: true, secure: true, supportFetchAPI: true } }]);

// Anything else in the page's folder would be a mistake of the bundler, and is not handed out.
const TYPES = {
  ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8", ".json": "application/json", ".txt": "text/plain; charset=utf-8",
  ".webp": "image/webp", ".png": "image/png", ".jpg": "image/jpeg", ".svg": "image/svg+xml", ".woff2": "font/woff2", ".wasm": "application/wasm",
  ".m4a": "audio/mp4", ".mp3": "audio/mpeg", ".ogg": "audio/ogg", ".wav": "audio/wav",
};

let window = null, closing = null, hasSaved = false;
const own = url => url === ORIGIN || url.startsWith(`${ORIGIN}/`);

function lockDown(s) {
  const policy = fs.readFileSync(path.join(WEB, "policy.txt"), "utf8");
  s.protocol.handle("app", async request => {
    const url = new URL(request.url);
    if (testFolder && url.host === "clankeep" && url.pathname === "/demo/village.json") return new Response(await fs.promises.readFile(path.join(DEMO, "village.json")), { headers: { "Content-Type": "application/json" } });
    const file = path.join(WEB, path.normalize(decodeURIComponent(url.pathname === "/" ? "/index.html" : url.pathname)));
    if (url.host !== "clankeep" || !file.startsWith(WEB + path.sep)) return new Response(null, { status: 403 });
    const type = TYPES[path.extname(file).toLowerCase()], found = type && await fs.promises.readFile(file).catch(() => null);
    if (!found) return new Response(null, { status: 404 });
    return new Response(found, { headers: { "Content-Type": type, "Content-Security-Policy": policy, "X-Content-Type-Options": "nosniff", "Cache-Control": "no-store" } });
  });
  s.webRequest.onBeforeRequest((request, answer) => answer({ cancel: !(own(request.url) || /^(data|blob|devtools):/.test(request.url)) }));
  s.setPermissionRequestHandler((_contents, _permission, answer) => answer(false));
  s.setPermissionCheckHandler(() => false);
  s.setDevicePermissionHandler(() => false);
  s.on("will-download", e => e.preventDefault());
}

app.on("web-contents-created", (_e, contents) => {
  contents.on("will-navigate", e => e.preventDefault());
  contents.on("will-redirect", e => e.preventDefault());
  contents.on("will-attach-webview", e => e.preventDefault());
  contents.setWindowOpenHandler(() => ({ action: "deny" }));
});

const say = (what, ...values) => window?.webContents.mainFrame.executeJavaScript(`window.${what}?.(${values.map(v => JSON.stringify(v ?? null)).join(",")})`).catch(() => {});

// MARK: What the page may ask

const files = () => openFolder(path.join(app.getPath("userData"), "keep"));
const KINDS = [{ name: "Novrin Clan Keep", extensions: ["json"] }];
function calls(folder) {
  return {
    info: () => ({ kind: "desktop", version: app.getVersion(), insets: { top: 0, right: 0, bottom: 0, left: 0 }, inFront: window.isFocused(), isTest: testFolder !== null }),
    read: folder.read, write: folder.write, list: folder.list, setAside: folder.setAside, remove: folder.remove,
    export: async (name, text) => {
      const { canceled, filePath } = await dialog.showSaveDialog(window, { defaultPath: path.join(app.getPath("documents"), plain(name)), filters: KINDS });
      if (canceled || !filePath) return false;
      await writeWhole(filePath, text);
      return true;
    },
    import: async () => {
      const { canceled, filePaths } = await dialog.showOpenDialog(window, { properties: ["openFile"], filters: KINDS });
      const text = canceled || !filePaths[0] ? null : await readWhole(filePaths[0]);
      return text === null ? null : { name: path.basename(filePaths[0]), text };
    },
    leaveFullScreen: () => { const was = window.isFullScreen(); if (was) window.setFullScreen(false); return was; },
    closed: () => { closing?.(); return true; },
  };
}
function answerCalls(folder) {
  const can = calls(folder);
  ipcMain.on("call", async (e, id, method, name, text) => {
    if (e.sender !== window?.webContents || !e.senderFrame || e.senderFrame.parent || !own(e.senderFrame.url)) return;
    try {
      if (!Object.hasOwn(can, method)) throw new Error("No such call");
      say("novrinAnswer", id, true, await can[method](name, text));
    } catch (error) { say("novrinAnswer", id, false, error.message); }
  });
}

// MARK: The window

const sizeFile = () => path.join(app.getPath("userData"), "window.json");
function lastSize() {
  try {
    const { x, y, width, height, maximized, fullScreen } = JSON.parse(fs.readFileSync(sizeFile(), "utf8"));
    const a = screen.getDisplayMatching({ x, y, width, height }).workArea;
    // A screen may be gone since: the window comes only where at least a part of its title can be taken hold of.
    const seen = x < a.x + a.width - 100 && x + width > a.x + 100 && y >= a.y && y < a.y + a.height - 50;
    return { width, height, ...(seen ? { x, y } : {}), maximized: maximized === true, fullScreen: fullScreen === true };
  } catch { return { width: 1280, height: 800, maximized: false, fullScreen: false }; }
}
function rememberSize() {
  try { fs.writeFileSync(sizeFile(), JSON.stringify({ ...window.getNormalBounds(), maximized: window.isMaximized(), fullScreen: window.isFullScreen() })); } catch { /* only the size is lost */ }
}

/** `NOVRIN_SELFTEST_SIZE=412x915` tries the layout of a phone. */
function testSize() { const [width, height] = (process.env.NOVRIN_SELFTEST_SIZE ?? "1280x800").split("x").map(Number); return { width, height, useContentSize: true }; }

function openWindow(folder) {
  const { maximized, fullScreen, ...bounds } = testFolder ? testSize() : lastSize();
  window = new BrowserWindow({
    ...bounds, ...(testFolder ? {} : { minWidth: 480, minHeight: 400 }), show: false, backgroundColor: "#14707a", title: "Novrin Clan Keep", autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, "preload.js"), contextIsolation: true, sandbox: true, nodeIntegration: false, webviewTag: false, spellcheck: false,
      devTools: !app.isPackaged, backgroundThrottling: !testFolder,
    },
  });
  const w = window;
  if (!testFolder) w.once("ready-to-show", () => { if (maximized) w.maximize(); if (fullScreen) w.setFullScreen(true); w.show(); });
  w.on("focus", () => say("novrinEvent", "front", true));
  w.on("blur", () => say("novrinEvent", "front", false));
  for (const gone of ["minimize", "hide"]) w.on(gone, () => say("novrinEvent", "paused"));
  for (const back of ["restore", "show"]) w.on(back, () => say("novrinEvent", "resumed"));
  w.webContents.on("before-input-event", (e, key) => {
    if (key.type === "keyDown" && key.key === "F11" && !key.isAutoRepeat) { e.preventDefault(); w.setFullScreen(!w.isFullScreen()); }
  });
  // A page that broke off comes back with what it saved last, but not again and again.
  let broke = 0;
  w.webContents.on("render-process-gone", () => { if (!testFolder && Date.now() - broke > 30_000) { broke = Date.now(); w.reload(); } });
  // The page may save first, for at most 2 seconds.
  w.on("close", e => {
    e.preventDefault();
    if (closing) return;
    if (!testFolder) rememberSize();
    // A slow computer needs seconds to save. Only a page that hangs is not waited for
    const wait = new Promise(done => { closing = () => { hasSaved = true; done(); }; setTimeout(done, 8000); });
    say("novrinEvent", "closing");
    void wait.then(() => folder.settled()).then(() => w.destroy());
  });
  w.on("closed", () => { window = null; });
  return w.loadURL(`${ORIGIN}/index.html`);
}

// MARK: Self-test

/** Folding, unfolding, turning, half a screen, another density: the field fills the page, sharp, with the same place in the middle. */
async function folds(contents, page, note) {
  const sizes = [[360, 780, 3], [842, 934, 2.3375], [750, 832, 2.625], [842, 934, 2.3375], [842, 934, 1.5], [934, 842, 2.3375], [421, 934, 2.3375], [780, 360, 3], [1280, 800, 1]], js = code => page.executeJavaScript(code);
  contents.debugger.attach("1.3");
  try {
    // The player's own place: a view that nobody moved shows the whole field instead
    await js(`{ const c = document.querySelector(".field canvas"); c.dispatchEvent(new WheelEvent("wheel", { deltaY: -240, ctrlKey: true, clientX: 500, clientY: 300, cancelable: true })); 0 }`);
    const [x, y] = await js("window.middle()");
    for (const [width, height, deviceScaleFactor] of sizes) {
      await contents.debugger.sendCommand("Emulation.setDeviceMetricsOverride", { width, height, deviceScaleFactor, mobile: false });
      const until = Date.now() + 10_000, is = `innerWidth === ${width} && Math.abs(devicePixelRatio - ${deviceScaleFactor}) < 0.01 ? window.misfit() : "the page has not changed"`;
      let wrong;
      while ((wrong = await js(is)) && Date.now() < until) await new Promise(r => setTimeout(r, 50));
      const [a, b] = await js("window.middle()");
      if (!wrong && Math.hypot(a - x, b - y) > 0.01) wrong = `the middle went from ${x}, ${y} to ${a}, ${b}`;
      if (wrong) return note(false, `folds to ${width}x${height} at ${deviceScaleFactor}: ${wrong}`);
    }
    return note(true, `folds and turns through ${sizes.length} sizes and densities`);
  } finally { contents.debugger.detach(); }
}

async function selfTest(loaded) {
  const lines = [], note = (ok, text) => { lines.push(`${ok ? "ok   " : "FAIL "} ${text}`); return ok; };
  let ok = false;
  const end = () => {
    fs.writeFileSync(path.join(testFolder, "selftest.txt"), `${lines.join("\n")}\n${ok ? "PASSED" : "FAILED"}\n`);
    console.log(`${lines.join("\n")}\n${ok ? "PASSED" : "FAILED"}`);
    app.exit(ok ? 0 : 1);
  };
  setTimeout(() => { ok = false; note(false, "no end after 180 seconds"); end(); }, 180_000);
  window.webContents.on("console-message", e => { if (e.level === "error") lines.push(`      page: ${e.message}`); });
  try {
    await loaded;
    const page = window.webContents.mainFrame, until = Date.now() + 30_000;
    while (!await page.executeJavaScript("typeof window.selfTest === 'function'")) {
      if (Date.now() > until) throw new Error("The page offers no selfTest");
      await new Promise(r => setTimeout(r, 100));
    }
    const start = Date.now(), result = await page.executeJavaScript("window.selfTest()"), seconds = Math.round((Date.now() - start) / 1000);
    lines.push(...result.lines);
    ok = result.ok === true;
    ok = note(seconds < 90, `the page's own test takes less than 90 s: ${seconds} s`) && ok;
    const left = fs.readdirSync(path.join(app.getPath("userData"), "keep")).filter(n => n.includes("test-"));
    ok = note(left.length === 0, `no file of a test is left${left.length ? `: ${left}` : ""}`) && ok;
    ok = await folds(window.webContents, page, note) && ok;
    // The page's own policy stops it before the app has to, so the app's lock is tried from here.
    const outside = await session.defaultSession.fetch("https://example.com/").then(() => "reached", e => e.message);
    ok = note(outside.includes("ERR_BLOCKED_BY_CLIENT"), `the app blocks the internet by itself (${outside})`) && ok;
    await page.executeJavaScript("window.open('https://example.com/'); location.href = 'https://example.com/'; 0");
    await new Promise(r => setTimeout(r, 300));
    ok = note(BrowserWindow.getAllWindows().length === 1 && own(window.webContents.getURL()), "no new window, no other page") && ok;
    const picture = async name => fs.writeFileSync(path.join(testFolder, name), (await window.webContents.capturePage(undefined, { stayHidden: true })).toPNG());
    await picture("selftest.png");
    for (const name of ["city", "clash", "build", "raids"]) {
      const said = await page.executeJavaScript(`window.demo("${name}")`);
      ok = note(said === `${name} is shown`, `picture: ${said}`) && ok;
      await picture(`selftest.${name}.png`);
    }
    await page.executeJavaScript('window.demo("own")');
    // The page itself answers that it has saved; the window does not just close because time is up.
    const began = Date.now(), closed = new Promise(done => window.once("closed", done));
    window.close();
    await closed;
    ok = note(hasSaved, `closes when the page has saved (${Date.now() - began} ms)`) && ok;
  } catch (e) { ok = note(false, String(e)); }
  end();
}

if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on("second-instance", () => { if (!window || testFolder) return; if (window.isMinimized()) window.restore(); window.show(); window.focus(); });
  app.on("window-all-closed", () => { if (!testFolder) app.quit(); });
  void app.whenReady().then(() => {
    Menu.setApplicationMenu(null);
    lockDown(session.defaultSession);
    const folder = files();
    answerCalls(folder);
    const loaded = openWindow(folder);
    if (testFolder) return selfTest(loaded);
    return loaded.catch(() => {});
  });
}

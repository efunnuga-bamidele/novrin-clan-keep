// Photographs raids and battles at each size and tries them with real clicks, in windows that are never shown: `node tools/raids.ts <folder> <picture of a field> [shots|hands]`. See `shell.ts`.
import { execFileSync } from 'node:child_process'
import { cpSync, mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join, resolve } from 'node:path'
import { build } from 'esbuild'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/raids'), [, , folder, picture, only = ''] = process.argv
if (!folder || !picture) throw new Error('node tools/raids.ts <folder> <picture of a field> [shots|hands]')
mkdirSync(out, { recursive: true }); mkdirSync(folder, { recursive: true }); cpSync(picture, join(out, 'field.png'))
await build({ entryPoints: [join(root, 'tools/raids.page.tsx'), join(root, 'src/ui/thumbs.worker.ts')], entryNames: '[name]', outdir: out, bundle: true, format: 'esm', target: 'chrome111', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error' })
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const root = ${JSON.stringify(root)}, only = ${JSON.stringify(only)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png' }
app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide(); app.on('window-all-closed', () => {}); setTimeout(() => { console.log('FAULT too slow'); app.exit(2) }, 100000)
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => fs.readFile(path.join(root, path.normalize(q.url)), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(q.url)] ?? 'text/plain' }); r.end(d) }))
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    let faults = 0
    const fault = t => { faults++; console.log('FAULT ' + t) }, wait = ms => new Promise(go => setTimeout(go, ms))
    const open = async (w, h) => {
        const win = new BrowserWindow({ show: false, width: w, height: h, useContentSize: true, webPreferences: { backgroundThrottling: false, offscreen: true } }), c = win.webContents, js = t => c.executeJavaScript(t)
        c.setAudioMuted(true); c.on('console-message', e => { if (e.level === 'error') fault(e.message) }); c.debugger.attach('1.3')
        await c.loadURL('http://127.0.0.1:' + s.address().port + '/tools/raids.html')
        await c.debugger.sendCommand('Emulation.setFocusEmulationEnabled', { enabled: true })
        for (let n = 0; n < 100 && !await js('window.isReady === true'); n++) await wait(50)
        const click = async (x, y) => { for (const type of ['mouseMove', 'mouseDown', 'mouseUp']) c.sendInputEvent({ type, x: Math.round(x), y: Math.round(y), button: 'left', clickCount: 1 }); await wait(150) }
        const on = async q => { const r = await js('(() => { const e = ' + (q.startsWith('(') ? q : 'document.querySelector(' + JSON.stringify(q) + ')') + '; e.scrollIntoView({ block: "nearest" }); const r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2, r.width, r.left] })()'); return r }
        const key = async k => { c.sendInputEvent({ type: 'keyDown', keyCode: k }); c.sendInputEvent({ type: 'keyUp', keyCode: k }); await wait(150) }
        return { win, js, click, press: async q => click(...(await on(q)).slice(0, 2)), on, key, send: (m, p) => c.debugger.sendCommand(m, p) }
    }
    if (only !== 'hands') for (const [w, h] of [[360, 780], [780, 360], [840, 932], [900, 700], [1280, 800]]) {
        const { win, js } = await open(w, h)
        for (const letters of [1, 1.3]) for (const name of ['raids', 'endless', 'scout', 'clash', 'paused', 'ask', 'won', 'lost', 'replay', 'lesson']) {
            await js('m.isTouch = ' + (w < 900) + '; document.documentElement.style.setProperty("--letters", ' + letters + '); scene("' + name + '")'); await wait(380); for (const f of await js('pictures()')) fault(w + 'x' + h + ' ' + name + ' ' + letters + ': ' + f)
            for (const f of await js('faults()')) fault(w + 'x' + h + ' ' + name + ' ' + letters + ': ' + f)
            fs.writeFileSync(path.join(${JSON.stringify(resolve(folder))}, w + 'x' + h + '-' + name + (letters > 1 ? '-large' : '') + '.png'), (await win.webContents.capturePage()).toPNG())
        }
        win.destroy()
    }
    const check = (name, ok, more = '') => { if (ok) console.log('ok ' + name); else fault(name + ' ' + more) }, button = t => '([...document.querySelectorAll("button")].find(b => b.getBoundingClientRect().width > 0 && (b.ariaLabel || b.textContent) === ' + JSON.stringify(t) + '))'
    if (only !== 'shots') for (const [w, h] of [[1280, 800], [360, 780]]) {
        const { win, js, click, press, on, key, send } = await open(w, h), at = w + ': '
        await js('scene("raids"); window.runs = true'); await wait(500)
        await press('.medal[aria-label^="3,"]'); check(at + 'a target is chosen', await js('m.target.n') === 3)
        await press(button('Go there')); check(at + 'its raid begins with a look', await js('m.shownBattle?.kind.is === "raid" && !m.shownBattle.isBegun'))
        await press('.slot:nth-of-type(2)'); const name = await js('document.querySelector(".slot[aria-pressed=true]")?.ariaLabel'); check(at + 'a troop is chosen', await js('document.querySelectorAll(".slot")[1].ariaPressed') === 'true', name)
        const f = await on('.shell-field'); await click(w - 40, f[1] + (h > 700 && w < 400 ? 180 : 250)); check(at + 'a click lands one', await js('m.shownBattle.isBegun && m.shownBattle.battle.orders.length') === 1)
        if (w > 900) { await key('3'); check(at + 'key 3', await js('document.querySelectorAll(".slot")[2].ariaPressed') === 'true'); await key('D'); check(at + 'key D', await js('m.shownBattle.choice.help') === 'balm'); await js('document.activeElement.blur()'); await key('Space'); check(at + 'Space pauses', await js('m.shownBattle.isPaused')); await key('Space'); check(at + 'Space goes on', !await js('m.shownBattle.isPaused')) }
        await press(button('Pause')); check(at + 'paused', await js('m.shownBattle.isPaused && !!document.querySelector(".paused")'))
        await press('.paused .game-button'); check(at + 'goes on', !await js('m.shownBattle.isPaused'))
        await press(button('Call home')); check(at + 'the question', await js('m.question?.is === "callHome" && !!document.querySelector("dialog[open]")'))
        await press(button('End the raid')); check(at + 'the result', await js('m.shownBattle.isDone && !!document.querySelector(".end")')); await wait(350)
        await press(button('Other raids')); check(at + 'the result is closed', await js('!m.shownBattle && !!document.querySelector(".raids")'))
        await js('scene("won"); m.watchAgain(); m.pause()'); await wait(400)
        const r = await on('.timeline input'), x = p => r[3] + 13 + (r[2] - 26) * p, step = 'm.shownBattle.status.step', long = await js('m.shownBattle.length')
        if (w > 900) { for (const [type, p] of [['mousePressed', .05], ['mouseMoved', .3], ['mouseMoved', .6], ['mouseReleased', .6]]) { await send('Input.dispatchMouseEvent', { type, x: x(p), y: r[1], button: 'left', buttons: 1, clickCount: 1 }); await wait(60) } }
        else { for (const [type, p] of [['touchStart', .05], ['touchMove', .3], ['touchMove', .6], ['touchEnd', 0]]) { await send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: x(p), y: r[1] }] }); await wait(60) } }
        await wait(200); const to = await js(step); check(at + 'the slider moves the replay', Math.abs(to / long - .6) < .06, to + ' of ' + long)
        await js('document.querySelector(".timeline input").focus()'); await key('Left'); check(at + 'arrow keys move it a second', Math.abs(to - await js(step) - 20) <= 10, to + ' ' + await js(step))
        win.destroy()
    }
    console.log(faults + ' faults'); app.exit(0)
}).catch(e => { console.log(e); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
try { console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 110_000, stdio: ['ignore', 'pipe', 'ignore'] }).trim()) } catch (e) { console.log((e as { stdout: string }).stdout); process.exitCode = 1 }

// Plays the whole game (`dist/web`, after `node tools/build.ts`) with real fingers, mouse and keys, in windows that are never shown: `node tools/play.ts <folder> [shots [names]|hands]`.
// It looks only at the page and at the files that the page wrote, never into the model. Pictures of every `window.demo` go to the folder.
import { execFileSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join, resolve } from 'node:path'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/play'), [, , folder, only = '', names = ''] = process.argv
if (!folder) throw new Error('node tools/play.ts <folder> [shots [names]|hands]')
mkdirSync(out, { recursive: true }); mkdirSync(folder, { recursive: true })
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const web = ${JSON.stringify(join(root, 'dist/web'))}, demo = ${JSON.stringify(join(root, 'test/demo'))}, folder = ${JSON.stringify(resolve(folder))}, only = ${JSON.stringify(only)}, names = ${JSON.stringify(names)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png' }
console.log = t => fs.writeSync(1, t + "\\n"); app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide(); app.on('window-all-closed', () => {}); setTimeout(() => { console.log('FAULT too slow'); app.exit(2) }, 100000)
// The shell, in the memory of the page
const shell = 'window.files = new Map(); window.novrinShell = { call(id, method, name, text) { const info = { kind: innerWidth < 900 ? "android" : "desktop", version: "test", insets: { top: 0, right: 0, bottom: 0, left: 0 }, inFront: true, isTest: true }; const a = { info: () => info, read: () => files.get(name) ?? null, write: () => { files.set(name, text); return null }, list: () => [...files.keys()], setAside: () => null }[method]; setTimeout(() => novrinAnswer(id, true, a ? a() : null)) } }'
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => { const u = path.normalize(q.url === '/' ? '/index.html' : q.url); fs.readFile(path.join(u.startsWith('/demo/') ? demo : web, u), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(u)] ?? 'text/plain' }); r.end(d) }) })
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    let faults = 0
    const wait = ms => new Promise(go => setTimeout(go, ms)), check = (name, ok, more = '') => { if (!ok) faults++; console.log((ok ? 'ok ' : 'FAULT ') + name + (ok ? '' : ': ' + more)) }
    const open = async (w, h, letters = 1) => {
        const win = new BrowserWindow({ show: false, width: w, height: h, useContentSize: true, webPreferences: { backgroundThrottling: false, offscreen: true } }), c = win.webContents, js = t => c.executeJavaScript(t), send = (m, p) => c.debugger.sendCommand(m, p), isTouch = w < 900
        c.setAudioMuted(true); c.on('console-message', e => { if (e.level === 'error') check('no error', false, e.message) }); c.debugger.attach('1.3')
        await c.loadURL('about:blank'); await send('Page.enable'); await send('Page.addScriptToEvaluateOnNewDocument', { source: shell }); await send('Emulation.setFocusEmulationEnabled', { enabled: true })
        
        if (isTouch) await send('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 })
        await c.loadURL('http://127.0.0.1:' + s.address().port + '/')
        const until = async (q, ms = 4000) => { for (const end = Date.now() + ms; ;) { const v = await js(q); if (v || Date.now() > end) return v; await wait(40) } }
        if (letters !== 1) await js('document.documentElement.style.fontSize = "' + letters * 100 + '%"'); const said = () => js('document.body.innerText.slice(0, 200)'); if (!await until('!!window.demo && !!document.querySelector(".shell")', 12000)) check('the game starts', false, await said())
        const mouse = (type, x, y, buttons = 0) => send('Input.dispatchMouseEvent', { type, x, y, button: type === 'mouseMoved' && !buttons ? 'none' : 'left', buttons, clickCount: type === 'mouseMoved' ? 0 : 1 })
        const fingers = (type, ...p) => send('Input.dispatchTouchEvent', { type, touchPoints: p.map(([x, y], id) => ({ x, y, id })) })
        const down = (x, y) => isTouch ? fingers('touchStart', [x, y]) : mouse('mouseMoved', x, y).then(() => mouse('mousePressed', x, y, 1)), move = (x, y) => isTouch ? fingers('touchMove', [x, y]) : mouse('mouseMoved', x, y, 1), up = (x, y) => isTouch ? fingers('touchEnd') : mouse('mouseReleased', x, y)
        const tap = async p => { if (!p) { check('a place to tap', false, 'there is none'); return } const [x, y] = p; await down(x, y); await up(x, y); await wait(180) }
        const drag = async ([x, y], [a, b], n = 10) => { await down(x, y); for (let i = 1; i <= n; i++) { await move(x + (a - x) * i / n, y + (b - y) * i / n); await wait(16) } await up(a, b); await wait(180) }
        const key = async k => { const code = { Escape: 27, ' ': 32 }[k] ?? k.toUpperCase().charCodeAt(0); for (const type of ['rawKeyDown', 'keyUp']) await send('Input.dispatchKeyEvent', { type, key: k, windowsVirtualKeyCode: code }); await wait(180) }
        /** The middle of a button that is seen and has nothing over it. */
        const spot = (name, within = '.shell') => until('(() => { const e = [...document.querySelectorAll(' + JSON.stringify(':is(' + within + ') button, :is(' + within + ') label') + ')].find(b => !b.disabled && !b.closest(".field") && b.checkVisibility({ visibilityProperty: true }) && (b.ariaLabel ?? b.textContent ?? "").trim().startsWith(' + JSON.stringify(name) + ')); if (!e) return; e.scrollIntoView({ block: "nearest", inline: "nearest" }); const r = e.getBoundingClientRect(), x = r.x + r.width / 2, y = r.y + r.height / 2, t = document.elementFromPoint(x, y); return t && e.contains(t) && [x, y] })()', 3000)
        const press = async (name, within) => { const p = await spot(name, within); if (!p) { check('press ' + name, false, 'it is not there, or something lies over it'); return } await tap(p) }
        /** Places of the field by their words, where the field itself gets the press. */
        const places = (words, free = true) => js('[...document.querySelectorAll(".field button")].filter(b => b.ariaLabel.startsWith(' + JSON.stringify(words) + ')).map(b => { const r = b.getBoundingClientRect(); return [r.x + r.width / 2, r.bottom - r.width / 4] }).filter(([x, y]) => ' + !free + ' || document.elementFromPoint(x, y)?.matches(".field canvas"))')
        const show = async name => { const said = await js('demo(' + JSON.stringify(name) + ')'); if (!said.endsWith('is shown')) check('demo ' + name, false, said); await wait(350) }
        return { win, js, until, tap, drag, key, press, places, show, down, move, up, fingers, mouse, send, isTouch, spot, text: q => js('document.querySelector(' + JSON.stringify(q) + ')?.textContent ?? ""'), is: q => js('!!document.querySelector(' + JSON.stringify(q) + ')'), back: () => js('novrinEvent("back")').then(async v => { await wait(150); return v }) }
    }
    if (only !== 'hands') {
        const all = names ? names.split(',') : ['city', 'evening', 'clash', 'build', 'army', 'smithy', 'card', 'hand', 'raids', 'trade', 'country', 'battles', 'learn', 'festivals', 'settings', 'won'], few = all.filter(n => ['city', 'clash', 'won'].includes(n))
        const sizes = [[1280, 800, all], [360, 780, all], [780, 360, all], [840, 932, all], [900, 700, few], [360, 780, few, 1.3], [780, 360, few, 1.3], [840, 932, few, 1.3], [900, 700, few, 1.3], [1280, 800, few, 1.3]]
        for (let i = 0; i < sizes.length; i += 5) await Promise.all(sizes.slice(i, i + 5).map(async ([w, h, names, letters]) => { const g = await open(w, h, letters); for (const n of names) { await g.show(n); fs.writeFileSync(path.join(folder, w + 'x' + h + (letters ? '-large' : '') + '-' + n + '.png'), (await g.win.webContents.capturePage()).toPNG()) } check(w + 'x' + h + (letters ? ' with large letters' : '') + ' pictures', true); g.win.destroy() }))
    }
    if (only !== 'shots') await Promise.all([[360, 780], [1280, 800]].map(async ([w, h]) => {
        const at = w + ': ', outer = check
        {
        const check = (name, ...more) => outer(at + name, ...more)
        const g = await open(w, h), { js, is, tap, drag, key, press, places, show, until, text, back, isTouch } = g, mid = async () => (await js('middle()')).map(v => Math.round(v * 10) / 10), far = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1])
        // A first start
        check('welcome', await until('!!document.querySelector("dialog[open]") && /Welcome/.test(document.querySelector("dialog").textContent)'))
        const first = await js('[...document.querySelectorAll("dialog button")].map(b => b.textContent).join()'); check('lessons are offered', /lesson|show|learn/i.test(first), first)
        const before = await mid(); await drag([w / 2, 100], [w / 2 + 60, 160]); check('nothing behind the dialog gets the press', far(before, await mid()) < .1)
        await back(); check('back closes the welcome', !await is('dialog[open]')); check('the first hint is there', await is('.elder'))
        await press('Defence', '.shell-actions'); await press('Call raiders', '.shell-actions'); check('raiders who were called come', await until('!document.querySelector(".shell-actions .defence")'))
        // The view
        await show('city')
        const all = '[...document.querySelectorAll(".field button")]', count = words => js(all + '.filter(b => b.ariaLabel.startsWith(' + JSON.stringify(words) + ')).length'), size = () => js(all + '[0].getBoundingClientRect().width'), c = [w / 2, h / 2]
        let was = await mid(); await drag(c, [c[0] - 70, c[1] - 50]); check('the view moves', far(was, await mid()) > .5); check('a drag picks nothing', !await is('.picked'))
        let z = await size()
        if (isTouch) { await g.fingers('touchStart', [150, 400]); await g.fingers('touchStart', [150, 400], [210, 400]); for (let i = 1; i <= 8; i++) await g.fingers('touchMove', [150 - 6 * i, 400], [210 + 6 * i, 400]); await g.fingers('touchEnd') } else await g.send('Input.dispatchMouseEvent', { type: 'mouseWheel', x: c[0], y: c[1], deltaX: 0, deltaY: -240 })
        await wait(400); check('it zooms', await size() > z * 1.1, z + ' ' + await size())
        const order = () => js(all + '.slice(0, 2).map(b => b.getBoundingClientRect().x).reduce((a, b) => a - b)'), o = await order()
        if (isTouch) { await g.fingers('touchStart', [100, 400]); await g.fingers('touchStart', [100, 400], [260, 400]); for (let i = 1; i <= 10; i++) { const a = i * .08; await g.fingers('touchMove', [180 - 80 * Math.cos(a), 400 - 80 * Math.sin(a)], [180 + 80 * Math.cos(a), 400 + 80 * Math.sin(a)]) } await g.fingers('touchEnd') } else await press('Turn right', '.zoom')
        await wait(900); check('it turns', Math.abs(o - await order()) > 3, o + ' ' + await order())
        await press('Turn left', '.zoom'); await press('Show everything', '.zoom'); await wait(700)
        // Cards
        const keep = (await places('Keep'))[0]; await tap(keep ?? c); check('a tap opens the card', /Keep/.test(await text('.picked h2')), await text('.picked h2'))
        for (const words of ['Keep', 'Quarry', 'Hive', 'House']) { await back(); const p = (await places(words)).at(-1); if (!p) continue; await tap(p); await wait(250); const seen = await places(words); check('the ' + words + ' is not behind its own card', seen.length > 0 && seen.some(q => far(p, q) < 400), JSON.stringify([p, seen.length])) }
        check('back closes the card', await back() && !await is('.picked'))
        await tap((await places('Keep'))[0]); const grass = await js('(() => { const all = [...document.querySelectorAll(".field button")].map(b => b.getBoundingClientRect()); for (let y = 110; y < innerHeight - 100; y += 12) for (let x = 20; x < innerWidth - 20; x += 12) if (document.elementFromPoint(x, y)?.matches(".field canvas") && all.every(r => x < r.left - 8 || x > r.right + 8 || y < r.top - 8 || y > r.bottom + 8)) return [x, y] })()')
        await tap(grass); check('free grass closes it', !await is('.picked'), JSON.stringify(grass))
        // Building
        const pick = async (tab, name) => { await press('Build', '.shell-actions'); await press(tab, '.tabs'); await press(name, '.shell-panel'); await wait(250) }
        console.log('note ' + at + 'tabs ' + await (async () => { await press('Build', '.shell-actions'); const t = await js('[...document.querySelectorAll(".tabs button, .tabs label")].map(b => b.textContent).join()'), n = await js('[...document.querySelectorAll(".shell-panel .card, .shell-panel [data-card]")].map(b => (b.ariaLabel ?? b.textContent) + (b.disabled ? "-" : "")).join().slice(0, 300)'); await key('Escape'); return t + ' | ' + n })())
        check('Esc closes the panel', !await is('.shell-panel'))
        const nests = () => count('Arrow Nest'), put = () => places('Put the')
        let n = await nests(); await pick('Defences', 'Arrow Nest'); let free = await put(); check('a building is in the hand', await is('.hand-bar') && free.length > 1, String(free.length))
        if (isTouch) { await g.fingers('touchStart', free[0]); await g.fingers('touchStart', free[0], [free[0][0] + 50, free[0][1]]); await g.fingers('touchMove', free[0], [free[0][0] + 60, free[0][1]]); await g.fingers('touchEnd'); await wait(250); check('a second finger never builds', await is('.hand-bar')); await press('Show everything', '.zoom'); free = await put() }
        was = await mid()
        if (isTouch) await drag(free[1], free[0], 14); else { await g.mouse('mouseMoved', ...free[1]); await g.mouse('mouseMoved', ...free[0]); await tap(free[0]) }
        await until(all + '.filter(b => b.ariaLabel.startsWith("Arrow Nest")).length > ' + n, 1500)
        check('it follows and stands where it was let go', await nests() === n + 1 && !await is('.hand-bar') && (await places('Arrow Nest', false)).some(p => far(p, free[0]) < 25) && far(was, await mid()) < .1, n + ' ' + await nests() + ' ' + await text('.notice') + ' ' + far(was, await mid())); await back()
        if (await is('.hand-bar')) await key('Escape')
        await pick('Defences', 'Wall'); const walls = async () => Number(/Walls: (\\d+)/.exec(await text('.hand-bar'))?.[1] ?? -1), w0 = await walls(), row = (await put())[0] ?? grass
        await drag(row, [row[0] + (row[0] > w / 2 ? -40 : 40), row[1] + 20], 20); check('a row of walls', await walls() >= w0 + 2, w0 + ' ' + await walls() + ' ' + await text('.notice'))
        await press('Done', '.hand-bar'); check('the walls are put away', !await is('.hand-bar')); await wait(400)
        const from = (await places('Arrow Nest')).sort((a, b) => far(a, free[0]) - far(b, free[0]))[0]; await tap(from); await wait(250); check('the new one is picked', /Arrow Nest/.test(await text('.picked h2')), await text('.picked h2'))
        await press('Move', '.picked'); await wait(300); const to = (await put()).sort((a, b) => far(b, from) - far(a, from))[0]; if (to) { await tap(to); await wait(300) } check('a building moves', to && (await places('Arrow Nest', false)).some(p => far(p, to) < 25), JSON.stringify([from, to]))
        while (await back());
        // Every page and back
        for (const name of ['Trade', 'Country', 'Raids', 'Battles', 'How to Play', 'Festival', 'Settings']) { if (!await js('[...document.querySelectorAll(".shell-places button")].some(b => (b.ariaLabel ?? b.textContent).trim().startsWith(' + JSON.stringify(name) + '))')) await press('More', '.shell-places'); await press(name, '.shell-places, .shell-more'); const on = await js('document.querySelector(".shell").dataset.page + !!document.querySelector(".shell-page h2")'); check(name + ' opens and back closes it', on !== 'villagetrue' && on.endsWith('true') && !await is('.shell-more') && await back() && !await is('.shell-page'), on) }
        if (isTouch) { await press('More', '.shell-places'); check('back closes More', await back() && !await is('.shell-more')) }
        check('back leaves the village to the system', !await back())
        // A raid
        await press('Raids', '.shell-places'); await press('2,', '.shell-page'); await press('Go there', '.shell-page'); await wait(700)
        const left = () => js('[...document.querySelectorAll(".slot")].reduce((n, b) => n + Number(/, (\\\\d+) left/.exec(b.ariaLabel)?.[1] ?? 0), 0)'), clock = async () => Number(/\\d+(?= seconds left)/.exec(await js('document.querySelector(".shell-top [aria-label$=\\'seconds left\\']")?.ariaLabel ?? ""'))?.[0] ?? -1)
        await tap(await js('(() => { const r = document.querySelector(".slot").getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2] })()')); const lands = await until(all + '.some(b => b.ariaLabel.startsWith("Land"))') && await places('Land').then(all => { const m = [0, 1].map(i => all.reduce((n, p) => n + p[i], 0) / all.length); return all.map(p => [m[0] + (p[0] - m[0]) * 1.3, m[1] + (p[1] - m[1]) * 1.3]) }), l0 = await left()
        if (isTouch) { await g.fingers('touchStart', lands[0]); await g.fingers('touchStart', lands[0], [lands[0][0] + 50, lands[0][1]]); await g.fingers('touchEnd'); await wait(200); check('two fingers land nobody', await left() === l0) }
        await tap(lands[0]); check('a tap lands one', await left() === l0 - 1, l0 + ' ' + await left())
        await g.down(...lands[0]); await wait(900); await g.up(...lands[0]); await wait(150); check('holding lands more', await left() <= l0 - 3, l0 + ' ' + await left())
        await js('novrinEvent("front", false)'); await wait(250); const t0 = await clock(); await wait(1300); check('out of focus the battle waits', t0 > 0 && await clock() === t0, t0 + ' ' + await clock()); await js('novrinEvent("front", true)'); await wait(200); check('back in front it is paused, as on the Mac', await is('.paused') && await clock() === t0); await press('Go on', '.paused'); check('and goes on', await wait(1500).then(clock) < t0)
        await press('Pause'); check('it pauses', await is('.paused')); await press('Go on', '.paused'); check('it goes on', !await is('.paused')); if (!isTouch) { await key(' '); check('Space pauses', await is('.paused')); await key(' ') }
        await press('Call home'); await press('End the raid', 'dialog'); check('the result', await until('!!document.querySelector(".end")')); await wait(350); await press('Other raids', '.end'); check('the result is closed', await until('!document.querySelector(".end") && !!document.querySelector(".raids")')); await back()
        // The player's own village stands still while the app is not in front
        await show('own').catch(() => {}); await js('novrinEvent("front", false)'); await wait(300); const kept = () => js('JSON.stringify([...files])'), k0 = await kept(); await wait(1500); check('out of focus the clock stands, and the village is saved', k0.length > 100 && k0 === await kept(), k0.length)
        g.win.destroy()
        }
    }))
    console.log(faults + ' faults'); app.exit(faults ? 1 : 0)
}).catch(e => { console.log('FAULT ' + e.stack); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
try { console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 110_000, stdio: ['ignore', 'pipe', 'ignore'] }).trim()) } catch (e) { console.log((e as { stdout: string }).stdout); process.exitCode = 1 }

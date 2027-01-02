// Photographs the village page at each size and tries it with real clicks and fingers, in windows that are never shown: `node tools/village.ts <folder> <picture of a field> [<size>,…]`. See `thumbs.ts`.
import { execFileSync } from 'node:child_process'
import { copyFileSync, existsSync, mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { basename, join, resolve } from 'node:path'
import { build } from 'esbuild'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/village'), [, , folder, picture, only] = process.argv
if (!folder || !picture) throw new Error('node tools/village.ts <folder> <picture of a field> [<size>,…]')
mkdirSync(out, { recursive: true }); mkdirSync(folder, { recursive: true }); copyFileSync(picture, join(out, 'field.png'))
const ui = join(root, 'src/ui'), frame = existsSync(join(ui, 'Shell.tsx')) ? ui : out
if (frame === out) for (const f of ['Shell.tsx', 'Layout.ts', 'shell.css']) writeFileSync(join(out, f), execFileSync('git', ['show', `play-ui:play/src/ui/${f}`], { cwd: root }))
await build({ entryPoints: [join(root, 'tools/village.page.tsx'), join(root, 'src/ui/thumbs.worker.ts')], entryNames: '[name]', outdir: out, bundle: true, format: 'esm', target: 'es2022', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error', plugins: [{ name: 'frame', setup(b) {
    b.onResolve({ filter: /^novrin-frame$/ }, () => ({ path: join(frame, 'Shell.tsx') }))
    b.onResolve({ filter: /^\.\.?\// }, a => a.resolveDir !== out ? undefined : a.path.startsWith('../') ? { path: join(ui, a.path) } : { path: existsSync(join(ui, basename(a.path))) ? join(ui, basename(a.path)) : join(out, basename(a.path)) })
} }] })
const sizes = [[1280, 800], [900, 700], [840, 932], [780, 360], [360, 780]].filter(s => !only || only.split(',').includes(s.join('x')))
const scenes = { home: '', build: 'model.panel = "build"', detail: 'model.pointAt(1, "build")', army: 'model.panel = "army"; model.pointAt(0, "army")', smithy: 'model.panel = "smithy"; model.pointAt(0, "smithy")', hand: 'model.panel = undefined; model.choose("nest"); model.closeNotice?.()', picked: 'model.letGo(); model.picked = { is: "building", id: model.realm.base.buildings.find(b => b.kind === "green").id }', wall: 'model.picked = { is: "wall", at: wallAt() }', sell: 'model.picked = undefined; model.question = { is: "sell", id: model.realm.base.buildings.find(b => b.kind !== "keep").id }', hire: 'model.question = { is: "hire" }', plan: 'model.question = undefined; model.startPlan()' }
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const root = ${JSON.stringify(root)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png' }, scenes = ${JSON.stringify(scenes)}
app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide(); app.on('window-all-closed', () => {}); setTimeout(() => app.exit(2), 100000)
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => fs.readFile(path.join(root, path.normalize(q.url)), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(q.url)] ?? 'text/plain', 'Content-Security-Policy': "default-src 'self'; style-src 'self'; img-src 'self' data: blob:" }); r.end(d) }))
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    let count = 0
    const fault = t => { count++; console.log('FAULT ' + t) }, wait = ms => new Promise(go => setTimeout(go, ms))
    for (const [w, h] of ${JSON.stringify(sizes)}) {
        const win = new BrowserWindow({ show: false, width: w, height: h, useContentSize: true, webPreferences: { backgroundThrottling: false, offscreen: true } }), c = win.webContents, js = t => c.executeJavaScript(t)
        win.setContentSize(w, h); c.on('console-message', e => { if (e.level === 'error') fault(e.message) }); c.debugger.attach('1.3')
        await c.loadURL('http://127.0.0.1:' + s.address().port + '/tools/village.html'); await wait(900)
        await js('window.wallAt = () => findWall(); 0')
        for (const name in scenes) {
            await js(scenes[name] + ';0'); await wait(380); for (const f of await js('pictures()')) fault(w + 'x' + h + ' ' + name + ': ' + f)
            for (const letters of [1, 1.3]) {
                await js('document.documentElement.style.setProperty("--letters", ' + letters + ')'); await wait(160)
                for (const f of await js('faults()')) fault(w + 'x' + h + ' ' + name + ' ' + letters + ': ' + f)
                if (name === 'hand' || name === 'plan') { const p = await js('share()'); if (p < 1 / 3) fault(w + 'x' + h + ' ' + name + ' ' + letters + ': field only ' + p.toFixed(2)) }
                fs.writeFileSync(path.join(${JSON.stringify(resolve(folder))}, w + 'x' + h + '-' + name + (letters > 1 ? '-large' : '') + '.png'), (await c.capturePage()).toPNG())
            }
            await js('document.documentElement.style.setProperty("--letters", 1)')
        }
        // Real clicks, or real fingers on the small ones
        await js('model.endPlan(false, true); model.picked = undefined; 0'); await wait(200)
        const isHand = w < 900, check = (name, ok, more = '') => ok ? console.log('ok ' + w + 'x' + h + ' ' + name) : fault(w + 'x' + h + ' ' + name + ' ' + more)
        // The page is drawn a frame after the model changed: a button measured before that may be pressed where it no longer is
        const press = async q => {
            await js('new Promise(go => requestAnimationFrame(() => requestAnimationFrame(go)))')
            const p = await js('(() => { const e = [...document.querySelectorAll("button")].find(b => (b.ariaLabel ?? b.textContent).startsWith(' + JSON.stringify(q) + ') && b.checkVisibility({ visibilityProperty: true })); if (!e) return; e.scrollIntoView({ block: "nearest", inline: "nearest" }); const r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + Math.min(r.height / 2, 60)] })()')
            if (!p) { fault(w + 'x' + h + ' no button ' + q); return }
            const [x, y] = p.map(Math.round)
            if (isHand) { await c.debugger.sendCommand('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x, y }] }); await c.debugger.sendCommand('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }) }
            else { c.sendInputEvent({ type: 'mouseMove', x, y }); c.sendInputEvent({ type: 'mouseDown', x, y, button: 'left', clickCount: 1 }); c.sendInputEvent({ type: 'mouseUp', x, y, button: 'left', clickCount: 1 }) }
            await wait(380)
        }
        const size = 'model.realm.base.buildings.length'
        await press('Build'); await press('Defence'); await press(await js('(() => { const b = [...document.querySelectorAll(".cell .card")].find(b => b.querySelector(".gilded")); return b.ariaLabel.slice(0, 12) })()'))
        check('a building is in the hand and the list is gone', await js('model.hand?.is === "placing" && model.panel === undefined && !!document.querySelector(".hand-bar")'), await js('JSON.stringify([model.hand, model.panel, model.notice])'))
        if (isHand) { const n = await js(size); await press('Put here'); check('"Put here" builds it', await js(size) === n + 1) } else await press(await js('document.querySelector(".hand-bar .choices > .game-button:last-child").textContent'))
        await js('model.letGo(); model.picked = undefined; 0')
        const army = await js('model.realm.army.room')
        await press('Troops'); await press('Train Spear'); await js('0')
        check('a troop is trained', await js('model.realm.army.room') > army, await js('String(model.notice) + [...document.querySelectorAll(".held button")].map(b => b.ariaLabel + b.disabled).slice(0, 4)'))
        await press('Close'); await js('model.realm.stone = model.realm.stoneRoom; model.realm.honey = model.realm.honeyRoom; window.b = model.realm.base.buildings.find(b => b.kind !== "keep" && !model.realm.whyNotRaise(b.id)); model.picked = { is: "building", id: b.id }; window.was = b.level; 0'); await wait(200)
        await press('Raise to level'); check('a building is raised', await js('model.realm.job(b.id) !== undefined || model.realm.base.building(b.id).level > was'))
        await js('window.b = model.realm.base.buildings.find(b => b.kind !== "keep" && !model.realm.whyNotSell(b.id)); model.picked = { is: "building", id: b.id }; 0'); await wait(200)
        await press('Sell'); check('selling asks', await js('model.question?.is === "sell" && !!document.querySelector("dialog[open]")')); await press('Sell it'); check('it is sold', await js('!model.realm.base.building(b.id)'))
        await js('model.picked = undefined; 0'); await wait(100); await press('Plan'); await press('Take up all walls'); check('a plan is made', await js('!!model.plan && model.plan.undo.length === 1'))
        await press('Cancel'); check('dropping asks', await js('model.question?.is === "dropPlan"')); await press('Drop it'); check('it is dropped', await js('!model.plan && model.realm.base.walls.size > 0'))
        win.destroy()
    }
    console.log(count + ' faults'); app.exit(count ? 1 : 0)
}).catch(e => { console.log(e); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
try { console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 110_000 }).trim()) } catch (e) { console.log((e as { stdout?: string }).stdout); process.exitCode = 1 }

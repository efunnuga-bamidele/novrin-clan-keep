// Photographs the frame around the pages at each size, and tries it with real keys and fingers, in windows that are never shown: `node tools/shell.ts <folder> [<picture of a field>]`. See `blocks.ts`.
import { execFileSync } from 'node:child_process'
import { cpSync, mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join, resolve } from 'node:path'
import { build } from 'esbuild'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/shell'), folder = process.argv[2]
if (!folder) throw new Error('node tools/shell.ts <folder> [<picture of a field>]')
mkdirSync(out, { recursive: true }); mkdirSync(folder, { recursive: true })
if (process.argv[3]) cpSync(process.argv[3], join(out, 'field.jpg'))
await build({ entryPoints: [join(root, 'tools/shell.page.tsx')], outdir: out, bundle: true, format: 'esm', target: 'chrome111', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error' })
const sizes = [[1280, 800], [360, 780], [780, 360], [840, 932], [932, 840]]
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const root = ${JSON.stringify(root)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css' }, sizes = ${JSON.stringify(sizes)}
app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide(); app.on('window-all-closed', () => {}); setTimeout(() => app.exit(2), 80000)
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => fs.readFile(path.join(root, path.normalize(q.url)), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(q.url)] ?? 'text/plain', 'Content-Security-Policy': "default-src 'self'; style-src 'self'; img-src 'self' data: blob:" }); r.end(d) }))
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    let faults = 0
    const fault = t => { faults++; console.log('FAULT ' + t) }, wait = ms => new Promise(go => setTimeout(go, ms))
    const open = async (w, h) => {
        const win = new BrowserWindow({ show: false, width: w, height: h, useContentSize: true, webPreferences: { backgroundThrottling: false, offscreen: true } }), c = win.webContents
        c.on('console-message', e => fault(e.message)); c.debugger.attach('1.3')
        await c.loadURL('http://127.0.0.1:' + s.address().port + '/tools/shell.html')
        const send = (m, p) => c.debugger.sendCommand(m, p), js = t => c.executeJavaScript(t)
        await send('Emulation.setFocusEmulationEnabled', { enabled: true }); await wait(200)
        const key = async (k, modifiers = []) => { c.sendInputEvent({ type: 'keyDown', keyCode: k, modifiers }); if (k === 'Enter') c.sendInputEvent({ type: 'char', keyCode: k }); c.sendInputEvent({ type: 'keyUp', keyCode: k, modifiers }); await wait(120) }
        const touch = async (x, y, x2 = x, y2 = y) => { const at = (type, a, b) => send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: a, y: b }] }); await at('touchStart', x, y); for (let n = 1; n <= 8 && (x !== x2 || y !== y2); n++) { await at('touchMove', x + (x2 - x) * n / 8, y + (y2 - y) * n / 8); await wait(16) } await at('touchEnd'); await wait(200) }
        const tap = async q => { const r = await js('(() => { const r = document.querySelector(' + JSON.stringify(q) + ').getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2] })()'); await touch(...r) }
        return { win, js, send, key, touch, tap }
    }
    const scenes = { home: '', panel: 'stand.panel = "build"', hand: 'stand.hand = 1; stand.notice = "Your home is a Village now! 100 coins for everybody\\u2019s work."', page: 'stand.page = "trade"', more: 'stand.showsMore = true' }
    for (const [w, h] of sizes) for (const name in scenes) {
        const { win, js } = await open(w, h)
        if (name === 'home') console.log(w + 'x' + h + ' ' + await js('document.querySelector(".shell").dataset.layout + ", places " + document.querySelectorAll(".shell-places button").length'))
        for (const letters of [1, 1.3]) {
            await js('document.documentElement.style.setProperty("--letters", ' + letters + ');' + scenes[name]); await wait(450)
            for (const f of await js('faults()')) fault(w + 'x' + h + ' ' + name + ' ' + letters + ': ' + f)
            fs.writeFileSync(path.join(${JSON.stringify(resolve(folder))}, w + 'x' + h + '-' + name + (letters > 1 ? '-large' : '') + '.png'), (await win.webContents.capturePage()).toPNG())
        }
        win.destroy()
    }
    // Real keys and fingers
    const check = (name, ok, more = '') => { if (ok) console.log('ok ' + name); else fault(name + ' ' + more) }
    const on = 'document.activeElement.ariaLabel ?? document.activeElement.textContent'
    {
        const { win, js, send, key, touch, tap } = await open(360, 780)
        await js('document.querySelector(".shell-foot button").focus()'); await key('Enter')
        check('Enter opens the dialog', await js('!!document.querySelector("dialog[open]")'))
        const met = []
        for (let n = 0; n < 5; n++) { met.push(await js('!!document.activeElement.closest("dialog") || document.activeElement === document.body')); await key('Tab') }
        check('Tab stays in the dialog', met.every(Boolean), met.join())
        await key('Escape')
        check('Escape closes it through the model', await js('stand.question === undefined && !document.querySelector("dialog")'))
        check('the focus goes back', await js(on) === 'Show me', await js(on))
        await js('stand.question = "land"'); await wait(150)
        check('back closes it', await js('stand.shell.on.back()') && await js('stand.question === undefined')); await wait(150)
        await tap('.shell-actions button'); check('a finger opens the panel', await js('stand.panel') === 'build')
        const r = await js('(() => { const r = document.querySelector(".scroll-box").getBoundingClientRect(); return [r.left + r.width / 2, r.bottom - 40, r.top + 30] })()')
        await touch(r[0], r[1], r[0], r[2]); await wait(500); const byFinger = await js('document.querySelector(".scroll-box").scrollTop')
        check('a finger scrolls', byFinger > 50, byFinger)
        await js('document.querySelector(".scroll-box").focus()'); await key('PageDown'); await wait(500); check('keys scroll', await js('document.querySelector(".scroll-box").scrollTop') > byFinger)
        const first = 'Number([...document.querySelectorAll(".card")].find(c => c.getBoundingClientRect().bottom > document.querySelector(".scroll-box").getBoundingClientRect().top + 2).dataset.card)', was = await js(first), before = await js('window.kept = document.querySelector(".scroll-box"); kept.scrollTop')
        for (const [w, h] of [[840, 932], [932, 840], [780, 360], [1280, 800], [360, 780]]) {
            win.setContentSize(w, h); await wait(400)
            const now = await js(first), per = await js('getComputedStyle(document.querySelector(".cards")).gridTemplateColumns.split(" ").length')
            check('unfolded to ' + w + 'x' + h + ' as ' + await js('document.querySelector(".shell").dataset.layout') + ': panel, card and focus stay', await js('stand.panel === "build" && document.activeElement === kept') && Math.abs(now - was) <= per, now + ' was ' + was + ', ' + await js(on))
        }
        await key('Escape'); check('Escape closes the panel', await js('stand.panel === undefined'))
        await tap('[data-place="more"]'); check('More opens with the focus in it', await js('!!document.activeElement.closest(".shell-more")'))
        await key('Escape'); check('Escape closes More and gives the focus back', await js('!stand.showsMore') && await js(on) === 'More', await js(on))
        win.setContentSize(840, 932); await wait(300); await js('document.querySelector("[data-place=learn] button").focus()'); win.setContentSize(360, 780); await wait(300)
        check('a place that folds away leaves the focus on More', await js(on) === 'More', await js(on))
        await tap('[data-place="trade"]'); check('a finger changes the page, its title has the focus', await js('stand.page === "trade" && document.activeElement.matches(".shell-page h2")'), await js(on))
        check('back goes home', await js('stand.shell.on.back()') && await js('stand.page') === 'village' && !await js('stand.shell.on.back()'))
        await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-motion', value: 'reduce' }] }); await js('stand.panel = "build"'); await wait(60)
        check('calm: nothing moves', await js('document.getAnimations().length === 0'), await js('document.getAnimations().length'))
        await js('document.documentElement.style.setProperty("--inset-top", "40px"); document.documentElement.style.setProperty("--inset-bottom", "30px")'); await wait(200)
        check('insets are kept free', await js('document.querySelector(".shell-top").getBoundingClientRect().top >= 40 && Math.max(...[...document.querySelectorAll(".shell-places button")].map(b => b.getBoundingClientRect().bottom)) <= innerHeight - 30'))
        win.destroy()
    }
    console.log(faults + ' faults'); app.exit(0)
}).catch(e => { console.log(e); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 90_000 }).trim())

// Photographs the pages beside the village in a window that is never shown: `node tools/pages.ts <folder> [trade,country]`. At each size once as it is and once with letters 30 % larger; says what is cut off.
// `NOVRIN_ELECTRON` names the folder of an Electron, as in `look.ts`. The pages get the same Content-Security-Policy for styles as in the app.
import { execFileSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join, resolve } from 'node:path'
import { build } from 'esbuild'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/pages'), folder = process.argv[2], only = process.argv[3]?.split(',')
if (!folder) throw new Error('node tools/pages.ts <folder>')
mkdirSync(out, { recursive: true }); mkdirSync(folder, { recursive: true })
await build({ entryPoints: [join(root, 'tools/pages.page.tsx'), join(root, 'src/ui/thumbs.worker.ts')], entryNames: '[name]', outdir: out, bundle: true, format: 'esm', target: 'chrome111', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error' })
const sizes = [[1280, 800], [360, 780], [780, 360], [840, 932], [900, 700]]
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const root = ${JSON.stringify(root)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp' }, sizes = ${JSON.stringify(sizes)}
app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide(); app.on('window-all-closed', () => {}); setTimeout(() => app.exit(2), 105000)
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => fs.readFile(path.join(root, path.normalize(q.url)), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(q.url)] ?? 'text/plain', 'Content-Security-Policy': "default-src 'self'; style-src 'self'; img-src 'self' data: blob:" }); r.end(d) }))
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    let faults = 0
    for (const [w, h] of sizes) for (const name of ${JSON.stringify(only ?? ['festivals', 'battles', 'nothing', 'learn', 'settings', 'trade', 'life'])}) {
        const hash = '#' + name + (w < 900 ? '-touch' : '')
        const win = new BrowserWindow({ show: false, width: w, height: h, useContentSize: true, webPreferences: { backgroundThrottling: false, offscreen: true } })
        win.webContents.on('console-message', e => { faults++; console.log(e.message) })
        await win.loadURL('http://127.0.0.1:' + s.address().port + '/tools/pages.html' + hash)
        await win.webContents.executeJavaScript('(async () => { while (!window.settled) await new Promise(go => setTimeout(go, 20)); await settled() })()')
        for (const letters of [1, 1.3]) {
            const cut = await win.webContents.executeJavaScript('document.documentElement.style.setProperty("--letters", ' + letters + '); document.documentElement.style.setProperty("--hand", "' + (w < 900 ? 44 : 0) + 'px"); new Promise(go => setTimeout(() => go(cut()), 250))')
            for (const c of cut) { faults++; console.log(w + 'x' + h + hash + ' ' + letters + ': ' + c) }
            fs.writeFileSync(path.join(${JSON.stringify(resolve(folder))}, w + 'x' + h + '-' + name + (letters > 1 ? '-large' : '') + '.png'), (await win.webContents.capturePage()).toPNG())
        }
        win.destroy()
    }
    console.log(faults + ' faults'); app.exit(0)
}).catch(e => { console.log(e); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 110_000 }).trim())

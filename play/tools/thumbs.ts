// Photographs all small pictures in a window that is never shown, at two pixels to a point, and says how long they took: `node tools/thumbs.ts <folder>`.
// `NOVRIN_ELECTRON` names the folder of an Electron, as in `look.ts`.
import { execFileSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join, resolve } from 'node:path'
import { build } from 'esbuild'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/thumbs'), folder = process.argv[2]
if (!folder) throw new Error('node tools/thumbs.ts <folder>')
mkdirSync(out, { recursive: true }); mkdirSync(folder, { recursive: true })
await build({ entryPoints: [join(root, 'tools/thumbs.page.tsx'), join(root, 'src/ui/thumbs.worker.ts')], entryNames: '[name]', outdir: out, bundle: true, format: 'esm', target: 'chrome111', jsx: 'automatic', jsxImportSource: 'preact', logLevel: 'error' })
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const root = ${JSON.stringify(root)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp' }
app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide(); app.on('window-all-closed', () => {}); setTimeout(() => app.exit(2), 80000)
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => fs.readFile(path.join(root, path.normalize(q.url)), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(q.url)] ?? 'text/plain', 'Content-Security-Policy': "default-src 'self'; style-src 'self'; img-src 'self' data: blob:" }); r.end(d) }))
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    const win = new BrowserWindow({ show: false, width: 1200, height: 900, useContentSize: true, webPreferences: { backgroundThrottling: false, offscreen: { deviceScaleFactor: 2 } } })
    win.webContents.on('console-message', e => console.log(e.message))
    await win.loadURL('http://127.0.0.1:' + s.address().port + '/tools/thumbs.html')
    for (const part of ['build', 'build', 'highest', 'people', 'villages']) {
        console.log(await win.webContents.executeJavaScript('show("' + part + '")'))
        fs.writeFileSync(path.join(${JSON.stringify(resolve(folder))}, part + '.png'), (await win.webContents.capturePage()).toPNG())
    }
    app.exit(0)
}).catch(e => { console.log(e); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 90_000 }).trim())

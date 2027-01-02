// Draws pictures in a window that is never shown and saves them: `node tools/look.ts <file.png> <land> <day|night> <zoom> <picture> …`.
// Needs an Electron; `NOVRIN_ELECTRON` names its folder in `node_modules`.
import { execFileSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { createRequire } from 'node:module'
import { build } from 'esbuild'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/look'), [file, land, time, zoom, ...names] = process.argv.slice(2)
if (!file || names.length === 0) throw new Error('node tools/look.ts <file.png> <land> <day|night> <zoom> <picture> …')
mkdirSync(out, { recursive: true })
await build({ entryPoints: [join(root, 'tools/look.page.ts'), join(root, 'src/view/kitchen.worker.ts')], outdir: out, entryNames: '[name]', bundle: true, format: 'esm', logLevel: 'error' })
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const root = ${JSON.stringify(root)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.webp': 'image/webp' }
app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide()
setTimeout(() => app.exit(2), 60000)
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => fs.readFile(path.join(root, path.normalize(q.url)), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(q.url)] ?? 'text/plain' }); r.end(d) }))
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    const w = new BrowserWindow({ show: false, webPreferences: { backgroundThrottling: false } })
    w.webContents.on('console-message', e => console.log(e.message))
    await w.loadURL('http://127.0.0.1:' + s.address().port + '/tools/look.html')
    const a = await w.webContents.executeJavaScript('look(...' + ${JSON.stringify(JSON.stringify([names, land, time === 'night', Number(zoom)]))} + ')')
    fs.writeFileSync(${JSON.stringify(resolve(file))}, Buffer.from(a.png.split(',')[1], 'base64')); console.log(a.ms + ' ms, ' + Math.round(a.bytes / 1e6) + ' MB'); app.exit(0)
}).catch(e => { console.log(e); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 90_000 }).trim())

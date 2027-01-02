// How much graphics memory the field takes and how long the page stands still: `node tools/steady.ts <scene.json> <phone|fold|computer> <1|4, how much slower> [rounds]`.
// The scene is one of the Mac (see `field.ts`) with a battle or none. Every texture and buffer is counted where it is made, in WebGL itself. The window is never shown.
import { execFileSync } from 'node:child_process'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { createRequire } from 'node:module'
import { build } from 'esbuild'

const root = join(import.meta.dirname, '..'), out = join(root, '.build/steady'), [village, device = 'phone', slower = '1', rounds = '0', shots = ''] = process.argv.slice(2)
// Points and pixels to a point
const sizes: Record<string, [number, number, number]> = { phone: [540, 1170, 2], fold: [984, 1092, 2], computer: [1440, 900, 2] }, size = sizes[device]
if (!village || !size) throw new Error('node tools/steady.ts <scene.json> <phone|fold|computer> <1|4> [rounds] [folder for pictures]')
mkdirSync(out, { recursive: true })
await build({ entryPoints: [join(root, 'tools/steady.page.ts'), join(root, 'src/view/kitchen.worker.ts'), join(root, 'src/view/ground/ground.worker.ts')], outdir: out, entryNames: '[name]', bundle: true, format: 'esm', logLevel: 'error' })
writeFileSync(join(out, 'steady.html'), '<!doctype html><meta charset="utf-8"><style>body{margin:0;overflow:hidden}#field{width:100vw;height:100vh;position:relative}</style><div id="field"></div><script type="module" src="steady.page.js"></script>')
writeFileSync(join(out, 'main.cjs'), `
const { app, BrowserWindow, ipcMain } = require('electron'), http = require('node:http'), fs = require('node:fs'), path = require('node:path')
const root = ${JSON.stringify(root)}, kinds = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.webp': 'image/webp' }, [wide, high, sharp] = ${JSON.stringify(size)}, shots = ${JSON.stringify(shots)}
app.setPath('userData', ${JSON.stringify(join(out, 'profile'))}); app.dock?.hide()
setTimeout(() => app.exit(2), 110000)
app.whenReady().then(async () => {
    const s = http.createServer((q, r) => fs.readFile(path.join(root, path.normalize(q.url)), (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': kinds[path.extname(q.url)] ?? 'text/plain' }); r.end(d) }))
    await new Promise(go => s.listen(0, '127.0.0.1', go))
    const w = new BrowserWindow({ show: false, width: wide, height: high, useContentSize: true, webPreferences: { backgroundThrottling: false } }), d = w.webContents.debugger
    d.attach('1.3')
    const emulate = (width, height) => d.sendCommand('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: sharp, mobile: false })
    w.webContents.on('console-message', async e => {
        if (e.message.startsWith('size ')) await emulate(...e.message.split(' ').slice(1).map(Number))
        else if (e.message.startsWith('shot ')) { if (shots) fs.writeFileSync(path.join(shots, e.message.slice(5) + '.png'), (await w.webContents.capturePage()).toPNG()); void w.webContents.executeJavaScript('window.shot()') }
        else console.log(e.message)
    })
    await w.loadURL('http://127.0.0.1:' + s.address().port + '/.build/steady/steady.html')
    await emulate(wide, high); await d.sendCommand('Emulation.setCPUThrottlingRate', { rate: ${Number(slower)} })
    console.log(JSON.stringify(await w.webContents.executeJavaScript('steady(' + ${JSON.stringify(JSON.stringify(JSON.parse(readFileSync(village, 'utf8'))))} + ', ' + ${device !== 'computer'} + ', ' + ${Number(rounds)} + ')'))); app.exit(0)
}).catch(e => { console.log(e); app.exit(1) })
`)
const electron = process.env['NOVRIN_ELECTRON'] ?? join(root, '../../novrin-remote/desktop/node_modules/electron')
console.log(execFileSync(createRequire(import.meta.url)(electron) as string, [join(out, 'main.cjs')], { encoding: 'utf8', timeout: 115_000 }).trim())

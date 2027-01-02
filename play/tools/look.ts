// Draws pictures in a window that is never shown and saves them: `node tools/look.ts <file.png> <land> <day|night> <zoom> <picture> …`.
// Or the painted ground: `ground [grown] [turn]`, `paths` and `river` of the golden village, beside the Mac's picture (`NOVRIN_BESIDE=<its png>`, with the mean difference of a colour, 0 to 255).
// Or what moves, before a stand-in for the field: `battle <fight> <step> [turn] [calm]`, `battle 400`, `crowd <seconds> [turn]`.
// Needs an Electron; `NOVRIN_ELECTRON` names its folder in `node_modules`.
import { execFileSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { createRequire } from 'node:module'
import { build } from 'esbuild'

type Raw = { data: Buffer; info: { width: number; height: number } }
const root = join(import.meta.dirname, '..'), out = join(root, '.build/look'), [file, land, time, zoom, ...names] = process.argv.slice(2)
if (!file || names.length === 0) throw new Error('node tools/look.ts <file.png> <land> <day|night> <zoom> <picture> …')
mkdirSync(out, { recursive: true })
await build({ entryPoints: [join(root, 'tools/look.page.ts'), join(root, 'src/view/kitchen.worker.ts'), join(root, 'src/view/ground/ground.worker.ts')], outdir: out, entryNames: '[name]', bundle: true, format: 'esm', logLevel: 'error' })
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
const mac = process.env['NOVRIN_BESIDE']
if (mac) {
    const { default: sharp } = await import('sharp'), raw = (f: string): Promise<Raw> => sharp(f).ensureAlpha().raw().toBuffer({ resolveWithObject: true }), [a, b] = [await raw(mac), await raw(file)]
    if (a.info.width !== b.info.width || a.info.height !== b.info.height) throw new Error(`${a.info.width} x ${a.info.height} there, ${b.info.width} x ${b.info.height} here`)
    let sum = 0, most = 0, far = 0
    for (let i = 0; i < a.data.length; i++) { const d = Math.abs(a.data[i]! - b.data[i]!); sum += d; if (d > most) most = d; if (d > 24) far++ }
    console.log(`mean difference ${(sum / a.data.length).toFixed(3)}, largest ${most}, over 24: ${(far / a.data.length * 100).toFixed(3)} %`)
    // The Mac's on the left
    const w = Math.round(a.info.width / 3), one = (f: string) => sharp(f).resize(w).flatten({ background: '#a2cb69' }).toBuffer(), h = Math.round(w * a.info.height / a.info.width)
    await sharp({ create: { width: w * 2 + 8, height: h, channels: 3, background: '#fff' } }).composite([{ input: await one(mac), left: 0, top: 0 }, { input: await one(file), left: w + 8, top: 0 }]).png().toFile(file.replace(/\.png$/, '-beside.png'))
}

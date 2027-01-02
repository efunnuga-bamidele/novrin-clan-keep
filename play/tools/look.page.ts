// The page of `look.ts`: draws pictures with PixiJS as the game does.
import { Application, Sprite } from 'pixi.js'
import { Art, workerKitchen, type Box } from '../src/view/Art.ts'
import { turf } from '../src/view/Kitchen.ts'
import { look as colors } from '../src/view/ground/Look.ts'
import { Grounds, groundScale } from '../src/view/ground/Grounds.ts'
import type { Picture } from '../src/view/ground/Painter.ts'
import type { Link } from '../src/view/ground/VillagePaths.ts'
import { Waterways, type Ground } from '../src/view/ground/Waterways.ts'
import { moving } from './moving.page.ts'
import { Iso, Turn } from '../src/view/View.ts'
import type { Land } from '../src/view/types.ts'

/** The painted ground itself, pixel by pixel, without PixiJS. */
async function ground([what, grown = '0', turn = '0']: string[], land: Land, isNight: boolean, sharpness: number): Promise<{ png: string; ms: number; bytes: number }> {
    const all = new Grounds(new Worker('/.build/look/ground.worker.js', { type: 'module' }), '/assets/art/'), golden = await (await fetch('/test/golden/ground.json')).json(), t = performance.now()
    let c: OffscreenCanvas, ms = 0
    const show = (p: Picture) => { const c = new OffscreenCanvas(p.bitmap.width, p.bitmap.height); c.getContext('2d')!.drawImage(p.bitmap, 0, 0); return c }
    if (what === 'ground') {
        const ask = () => all.ground(land, Number(grown), new Turn(Number(turn)), groundScale(land, Number(grown), sharpness), isNight)
        const p = (await ask())!; ms = performance.now() - t; c = show(p)
    } else if (what === 'paths') {
        const p = (await all.paths(golden.village.links.map((l: number[]): Link => ({ from: { x: l[0]!, y: l[1]! }, control: { x: l[2]!, y: l[3]! }, to: { x: l[4]!, y: l[5]! }, length: l[6]! })), land, 0, !isNight, new Turn()))!; ms = performance.now() - t; c = show(p)
    } else {
        const k = isNight ? [0.44, 0.48, 0.66] : [1, 1, 1], order: Ground[] = ['water', 'road', 'rail', 'bridge', 'railBridge'], add = isNight ? [0.015, 0.02, 0.05] : [0, 0, 0]
        c = new OffscreenCanvas(1920, 1020)
        const g = c.getContext('2d')!
        g.fillStyle = `rgb(${colors(land).field.map((v, i) => (v * k[i]! + add[i]!) * 255).join(' ')})`; g.fillRect(0, 0, 1920, 1020); g.setTransform(3, 0, 0, 3, 960, 60)
        const made = await Promise.all(golden.river.map(async ([x, y, n, m]: number[]) => ({ at: Iso.point(x!, y!), p: (await all.water(Waterways.key(order[n!]!, { x: x!, y: y! }, m!, land, order[n!] === 'road' || order[n!] === 'bridge' ? isNight ? 2 : 1 : 0, isNight), 3))! })))
        ms = performance.now() - t
        for (const { at, p } of made) g.drawImage(p.bitmap, at.x - p.anchor.x * p.width, at.y - p.anchor.y * p.height, p.width, p.height)
    }
    const url = new FileReader(), blob = await c.convertToBlob()
    await new Promise(done => { url.onload = done; url.readAsDataURL(blob) })
    return { png: url.result as string, ms: Math.round(ms), bytes: c.width * c.height * 4 }
}

async function look(names: string[], land: Land, isNight: boolean, zoom: number): Promise<{ png: string; ms: number; bytes: number }> {
    if (names[0] === 'battle' || names[0] === 'crowd') return moving(names, land, isNight, zoom)
    if (names[0] === 'ground' || names[0] === 'paths' || names[0] === 'river') return ground(names, land, isNight, zoom)
    const art = await Art.load('/assets/art/', workerKitchen(new Worker('/.build/look/kitchen.worker.js'))), t = performance.now()
    art.hold(names, land, isNight); await art.prepare(names, land, isNight)
    const ms = Math.round(performance.now() - t), boxes = names.map(n => art.box(n)!), wide = boxes.reduce((w, b) => w + b.width + 12, 12), high = Math.max(...boxes.map(b => b.height)) + 24
    const k = isNight ? [0.44, 0.48, 0.66] : [1, 1, 1], app = new Application()
    await app.init({ width: Math.ceil(wide * zoom), height: Math.ceil(high * zoom), background: turf(land).map((c, i) => Math.round(c * k[i]! * 255)).reduce((a, c) => a * 256 + c, 0), antialias: true, preserveDrawingBuffer: true })
    let x = 12
    for (const [i, n] of names.entries()) {
        const p = (await art.picture(n, land, isNight))!, b = boxes[i]!, left = x - b.x, foot = high - 12 - b.y - b.height
        const put = (texture: typeof p.texture, box: Box, isLight: boolean) => { const s = new Sprite(texture); s.position.set((left + box.x) * zoom, (foot + box.y) * zoom); s.width = box.width * zoom; s.height = box.height * zoom; if (isLight) s.blendMode = 'add'; app.stage.addChild(s) }
        put(p.texture, p.box, false)
        if (p.glow) put(p.glow.texture, p.glow.box, true)
        x += b.width + 12
    }
    app.render()
    return { png: app.canvas.toDataURL('image/png'), ms, bytes: art.bytes }
}
Object.assign(window, { look })

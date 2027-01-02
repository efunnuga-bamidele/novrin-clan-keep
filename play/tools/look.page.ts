// The page of `look.ts`: draws pictures with PixiJS as the game does.
import { Application, Sprite } from 'pixi.js'
import { Art, workerKitchen, type Box } from '../src/view/Art.ts'
import { turf } from '../src/view/Kitchen.ts'
import type { Land } from '../src/view/types.ts'

async function look(names: string[], land: Land, isNight: boolean, zoom: number): Promise<{ png: string; ms: number; bytes: number }> {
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

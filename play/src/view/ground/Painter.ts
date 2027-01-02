// Puts the grounds together on a canvas. Runs in `ground.worker.ts`.
import { Turn, type Point } from '../View.ts'
import type { ArtIndex, Land } from '../types.ts'
import { canvas, tint, type Box } from './Noise.ts'
import { groundBox, pathBox } from './Look.ts'
import { groundTurn } from './GroundArt.ts'
import { LandGround } from './LandGround.ts'
import { ValeGround } from './ValeGround.ts'
import { VillagePaths, type Link } from './VillagePaths.ts'
import { Waterways, squareBox, type Key } from './Waterways.ts'

/** A finished drawing. `width`, `height` in points; `anchor`: the field's zero point in shares from the UPPER left, as PixiJS has it. */
export interface Picture { bitmap: ImageBitmap; width: number; height: number; anchor: Point }
/** The largest side of a texture on phones. */
export const largest = 4096

function finished(c: OffscreenCanvasRenderingContext2D, box: Box, scale: number): Picture {
    const width = c.canvas.width / scale, height = c.canvas.height / scale
    return { bitmap: c.canvas.transferToImageBitmap(), width, height, anchor: { x: -box.x / width, y: 1 + box.y / height } }
}
const pixels = (v: number) => Math.max(1, Math.ceil(v - 1e-9))

interface Stone { image: ImageBitmap; ax: number; ay: number }

export class Painter {
    readonly #folder: string
    readonly #banks = new Map<Land, Promise<Stone[]>>()
    readonly #opened = new Map<Land, Stone[]>()
    #index: Promise<ArtIndex> | undefined
    /** `folder`: the address of the sheets, ends with `/`. */
    constructor(folder: string) { this.#folder = folder }

    async ground(land: Land, grown: number, turned: number, scale: number, isNight: boolean): Promise<Picture> { return this.#ground(land, grown, turned, scale, isNight, await this.#stones(land)) }
    /** For the first moment: it waits for no sheet, and has its stones only when they are there already. */
    coarse(land: Land, grown: number, turned: number, scale: number, isNight: boolean): Picture {
        // The fine one needs them soon, and they are opened beside the painting
        this.#stones(land).catch(() => {})
        return this.#ground(land, grown, turned, scale, isNight, this.#opened.get(land) ?? null)
    }
    #ground(land: Land, grown: number, turned: number, scale: number, isNight: boolean, banks: readonly Stone[] | null): Picture {
        if (land !== 'vale') grown = 0
        const box = groundBox(grown), turn = groundTurn(land, new Turn(turned))
        scale = Math.min(scale, largest / box.width)
        const w = pixels(box.width * scale), h = pixels(box.height * scale), c = canvas(w, h)
        if (land === 'vale') ValeGround.paint(c, w, h, box, scale, isNight, grown, turn); else LandGround.paint(c, w, h, box, land, scale, isNight, turn)
        c.setTransform(scale, 0, 0, scale, -box.x * scale, h + box.y * scale); c.lineCap = 'round'; c.lineJoin = 'round'
        if (land === 'fells') {
            const k = tint(0xEAF6FC).map((v, i) => 255 * Math.min(1, isNight ? v * [0.44, 0.48, 0.66][i]! + [0.015, 0.02, 0.05][i]! : v))
            c.strokeStyle = `rgb(${k.join(' ')} / 0.75)`
            for (const [line, wide] of LandGround.cracks(turn)) { c.lineWidth = wide; c.beginPath(); for (const p of line) c.lineTo(p.x, p.y); c.stroke() }
        }
        if (!banks) return finished(c, box, scale)
        // First as sharp as the ground, in the evening darker and bluer; then each in its own size
        const ready = banks.map(({ image, ax, ay }) => {
            const k = scale / 3, g = canvas(pixels(image.width * k), pixels(image.height * k)), high = g.canvas.height
            g.imageSmoothingQuality = 'high'; g.drawImage(image, 0, high - image.height * k, image.width * k, image.height * k)
            if (isNight) { g.globalCompositeOperation = 'source-atop'; g.fillStyle = 'rgb(15.3 22.95 61.2 / 0.56)'; g.fillRect(0, 0, g.canvas.width, high) }
            return { image: g.canvas, x: ax / 3, y: ay / 3, w: g.canvas.width / scale, h: high / scale }
        })
        c.imageSmoothingQuality = 'medium'
        for (const s of land === 'vale' ? ValeGround.stones(grown, turn) : LandGround.stones(land, turn)) { const p = ready[s.kind]!; c.drawImage(p.image, s.at.x - p.x * s.size, s.at.y + (p.y - p.h) * s.size, p.w * s.size, p.h * s.size) }
        return finished(c, box, scale)
    }
    paths(links: readonly Link[], land: Land, grown: number, isLight: boolean, turned: number, most = largest): Picture | null {
        if (links.length === 0) return null
        const box = pathBox(grown), c = ValeGround.paths(VillagePaths.curves(links, new Turn(turned)), land, grown, !isLight), k = most / box.width
        if (k >= 1) return finished(c, box, 1)
        const small = canvas(most, pixels(box.height * k))
        small.imageSmoothingQuality = 'high'; small.drawImage(c.canvas, 0, small.canvas.height - box.height * k, most, box.height * k)
        return finished(small, box, k)
    }
    water(key: Key, scale: number): Picture {
        const { pixels: p, w, h } = Waterways.paint(key, scale), c = canvas(w, h), image = new ImageData(w, h), to = image.data
        // Canvas wants colours that are not multiplied yet
        for (let i = 0; i < p.length; i += 4) { const a = p[i + 3]!; if (a > 0) { to[i] = p[i]! * 255 / a; to[i + 1] = p[i + 1]! * 255 / a; to[i + 2] = p[i + 2]! * 255 / a; to[i + 3] = a } }
        c.putImageData(image, 0, 0)
        return finished(c, squareBox, w / squareBox.width)
    }
    /** The four stones of a land, cut out of its sheet. */
    #stones(land: Land): Promise<Stone[]> {
        const old = this.#banks.get(land)
        if (old) return old
        const read = async (name: string) => { const r = await fetch(this.#folder + name); if (!r.ok) throw new Error(`${name}: ${r.status}`); return r }
        const made = (async () => {
            const index = await (this.#index ??= read('lands.json').then(r => r.json() as Promise<ArtIndex>)), all = [0, 1, 2, 3].map(n => index.sprites[`${land}.bank${n}`]!), sheets = new Map<number, Promise<Blob>>()
            for (const s of all) if (!sheets.has(s.sheet)) sheets.set(s.sheet, read(index.sheets[s.sheet]!).then(r => r.blob()))
            const out: Stone[] = []
            for (const s of all) out.push({ image: await createImageBitmap(await sheets.get(s.sheet)!, s.x, s.y, s.w, s.h), ax: s.ax, ay: s.ay })
            this.#opened.set(land, out)
            return out
        })()
        this.#banks.set(land, made); made.catch(() => { this.#banks.delete(land); this.#index = undefined })
        return made
    }
}

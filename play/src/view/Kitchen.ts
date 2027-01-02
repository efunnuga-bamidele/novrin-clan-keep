// Opens the sheets and makes what is not in them: their evening, and buildings on the grass of other lands. Needs no PixiJS, so it runs in a worker.
import type { Land, Sprite } from './types.ts'

export type RGB = readonly [number, number, number]
const hex = (h: number): RGB => [(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255]
/** The two colours of each field (`LandGround.paints`); the vale needs none, its buildings are rendered on its grass. */
const fields: Record<Exclude<Land, 'vale'>, [number, number]> = { shore: [0xB2BD66, 0xCFD184], moor: [0xA0A85F, 0xC7C98C], cliffs: [0x93AE6A, 0xB6C988], fells: [0x9CC1EA, 0xBBD8F5] }
/** Grass that a building brings along, in the middle of the field's two colours. */
export function turf(l: Land): RGB {
    if (l === 'vale') return hex(0xA2CB69)
    const a = hex(fields[l][0]), b = hex(fields[l][1])
    return [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2]
}
/** The colour of shadows in the rendered pictures. */
const shadow: RGB = [0.05, 0.085, 0.16]

/**
 * The picture in another land (`Art.settled`): its grass takes the colour of the field there, and its plot ends softly, so that the land shows.
 * `c` and `m` are RGBA of `s.w` × `s.h` without premultiplied alpha, as canvas gives them; `c` is changed.
 */
export function settle(c: Uint8ClampedArray, m: Uint8ClampedArray, s: Sprite, land: Land, scale: number): void {
    const count = s.w * s.h * 4
    const light = (i: number) => (c[i]! * 0.3 + c[i + 1]! * 0.6 + c[i + 2]! * 0.1) / 255
    /** How bright a surface is in the sun: most of it is no brighter. */
    const sunny = (isIt: (i: number) => boolean) => {
        const steps = new Uint32Array(256)
        let n = 0, sum = 0
        for (let i = 0; i < count; i += 4) if (c[i + 3]! > 250 && isIt(i)) { const k = Math.min(255, Math.trunc(light(i) * 255)); steps[k] = steps[k]! + 1; n++ }
        if (n <= 200) return 0.62
        for (let k = 0; k < 256; k++) { sum += steps[k]!; if (sum * 10 >= n * 7) return k / 255 }
        return 158 / 255
    }
    const grass = sunny(i => m[i]! > 230), soil = sunny(i => m[i + 1]! > 230 && m[i]! < 25), field = turf(land), side = s.size
    for (let y = 0; y < s.h; y++) for (let x = 0; x < s.w; x++) {
        const i = (y * s.w + x) * 4, green = m[i]! / 255, plot = m[i + 1]! / 255, dark = m[i + 2]! > 5 ? m[i + 2]! / 255 : 0
        if (c[i + 3] === 0 || (green <= 0 && plot <= 0 && dark <= 0)) continue
        let a = c[i + 3]! / 255, gone = 0, shade = 0
        const shine = light(i) / (green > 0.5 ? grass : soil)
        if (plot > 0) {
            // The plot is a little higher than the field
            const u = (x + 0.5 - s.ax) / scale / 32, v = -((s.h - y - 0.5 - s.ay) / scale - 2) / 16, gx = (u + v) / 2, gy = (v - u) / 2
            const f = Math.min(1, Math.max(0, (Math.min(gx, gy, side - gx, side - gy) - 0.08) / 0.36))
            gone = (1 - f * f * (3 - 2 * f)) * plot
            // What is taken away leaves the shadow that lay on it
            shade = gone * 0.7 * Math.max(0, 1 - shine)
        }
        const before = a
        if (plot > 0) a = a * (1 - gone) + shade
        if (dark > 0) a = Math.max(0, a - dark)
        a = Math.min(1, a)
        // A little more light and shade than on the field, or the mound of a cellar could not be told from it
        const lit = green > 0 ? Math.min(1.26, 1.05 * Math.pow(shine, 1.4)) : 0
        for (let j = 0; j < 3; j++) {
            let k = c[i + j]! / 255 * before
            if (green > 0) k += (field[j]! * lit - c[i + j]! / 255) * green * before
            if (plot > 0) k = k * (1 - gone) + shadow[j]! * shade
            if (dark > 0) k -= shadow[j]! * dark
            c[i + j] = a > 0 ? Math.min(a, Math.max(0, k)) / a * 255 : 0
        }
        c[i + 3] = a * 255
    }
}

export interface Order { sheet: string; isNight: boolean; /** One picture on the grass of another land; without it, the whole sheet. */ settled?: { sprite: Sprite; marks: string; mark: Sprite; land: Land; scale: number } }

export class Kitchen {
    /** The sheets opened last: several pictures are often cut out of one. */
    #open = new Map<string, { image: Promise<ImageBitmap>; users: number }>()
    #busy = 0
    #waiting: (() => void)[] = []

    /** At most three at a time: each needs 16 MB or more while it is made. */
    async make(o: Order): Promise<ImageBitmap> {
        if (this.#busy >= 3) await new Promise<void>(go => this.#waiting.push(go))
        else this.#busy++
        try { return await this.#made(o) } finally { const next = this.#waiting.shift(); if (next) next(); else this.#busy-- }
    }
    async #made(o: Order): Promise<ImageBitmap> {
        const t = o.settled
        let c: OffscreenCanvas, g: OffscreenCanvasRenderingContext2D
        if (t) {
            const s = t.sprite, [sheet, marks] = [this.#kept(o.sheet), this.#kept(t.marks)]
            c = new OffscreenCanvas(s.w, s.h); g = c.getContext('2d', { willReadFrequently: true })!
            try {
                const [image, mark] = await Promise.all([sheet.image, marks.image]), m = new OffscreenCanvas(s.w, s.h).getContext('2d', { willReadFrequently: true })!
                g.drawImage(image, s.x, s.y, s.w, s.h, 0, 0, s.w, s.h)
                m.drawImage(mark, t.mark.x, t.mark.y, t.mark.w, t.mark.h, s.ax - t.mark.ax, s.h - (s.ay - t.mark.ay) - t.mark.h, t.mark.w, t.mark.h)
                const d = g.getImageData(0, 0, s.w, s.h)
                settle(d.data, m.getImageData(0, 0, s.w, s.h).data, s, t.land, t.scale)
                g.putImageData(d, 0, 0)
            } finally { sheet.users--; marks.users-- }
        } else {
            const image = await this.#read(o.sheet)
            if (!o.isNight) return image
            c = new OffscreenCanvas(image.width, image.height); g = c.getContext('2d')!
            g.drawImage(image, 0, 0); image.close()
        }
        // In the evening darker and bluer
        if (o.isNight) { g.globalCompositeOperation = 'source-atop'; g.fillStyle = 'rgb(15.3 22.95 61.2 / 0.56)'; g.fillRect(0, 0, c.width, c.height) }
        return c.transferToImageBitmap()
    }
    async #read(url: string): Promise<ImageBitmap> {
        const r = await fetch(url)
        if (!r.ok) throw new Error(`${url}: ${r.status}`)
        return createImageBitmap(await r.blob())
    }
    /** Whoever takes one counts itself among its users until it has drawn it. */
    #kept(url: string): { image: Promise<ImageBitmap>; users: number } {
        const e = this.#open.get(url) ?? { image: this.#read(url), users: 0 }
        e.users++
        this.#open.delete(url); this.#open.set(url, e)
        e.image.catch(() => this.#open.delete(url))
        for (const [old, o] of this.#open) { if (this.#open.size <= 4) break; if (o.users === 0) { this.#open.delete(old); void o.image.then(i => i.close(), () => {}) } }
        return e
    }
}

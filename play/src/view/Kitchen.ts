// Opens the sheets and makes what is not in them: their evening, and buildings on the grass of other lands. Needs no PixiJS, so it runs in a worker.
import { cutOf, type Shrink } from './Cut.ts'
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

/** One picture: `sprite` cut out of its sheet, whole or as its half or quarter. `settled`: on the grass of another land. */
export interface Order { sheet: string; isNight: boolean; sprite: Sprite; shrink: Shrink; settled?: { marks: string; mark: Sprite; land: Land; scale: number } }

/** What to make next: first what the open sheets have, since opening one takes longer than all that is cut out of it. */
export function nextOrder<T extends { order: Order }>(waiting: readonly T[], open: { has(sheet: string): boolean }): T | undefined {
    return waiting.find(w => open.has(w.order.sheet) && (!w.order.settled || open.has(w.order.settled.marks))) ?? waiting[0]
}

export class Kitchen {
    /** The sheets opened last: many pictures are cut out of one. */
    #open = new Map<string, { image: Promise<ImageBitmap>; users: number }>()
    #busy = 0
    #waiting: { order: Order; go: () => void }[] = []

    /** At most three at a time: each opens a sheet of up to 16 MB. */
    async make(o: Order): Promise<ImageBitmap> {
        if (this.#busy >= 3) await new Promise<void>(go => this.#waiting.push({ order: o, go }))
        else this.#busy++
        try { return await this.#made(o) } finally {
            const next = nextOrder(this.#waiting, this.#open)
            if (next) { this.#waiting.splice(this.#waiting.indexOf(next), 1); next.go() } else if (--this.#busy === 0) this.#close(0)
        }
    }
    async #made({ sheet: url, isNight, sprite: s, shrink, settled: t }: Order): Promise<ImageBitmap> {
        const sheet = this.#kept(url), marks = t && this.#kept(t.marks), { left, top, width, height } = cutOf(s, 1)
        // Without new grass it is cut out at half its size at once: each pixel is the middle of four all the same, and one canvas less is made
        const k = !t && shrink > 1 ? 2 : 1, c = new OffscreenCanvas(width / k, height / k), g = c.getContext('2d', { willReadFrequently: true })!
        try {
            const [image, mark] = await Promise.all([sheet.image, marks?.image])
            g.imageSmoothingEnabled = k > 1; g.imageSmoothingQuality = 'low'
            g.drawImage(image, s.x, s.y, s.w, s.h, left / k, top / k, s.w / k, s.h / k)
            if (t && mark) {
                const m = new OffscreenCanvas(s.w, s.h).getContext('2d', { willReadFrequently: true })!
                m.drawImage(mark, t.mark.x, t.mark.y, t.mark.w, t.mark.h, s.ax - t.mark.ax, s.h - (s.ay - t.mark.ay) - t.mark.h, t.mark.w, t.mark.h)
                const d = g.getImageData(left, top, s.w, s.h)
                settle(d.data, m.getImageData(0, 0, s.w, s.h).data, s, t.land, t.scale)
                g.putImageData(d, left, top)
            }
        } finally { sheet.users--; if (marks) marks.users-- }
        // In the evening darker and bluer
        if (isNight) { g.globalCompositeOperation = 'source-atop'; g.fillStyle = 'rgb(15.3 22.95 61.2 / 0.56)'; g.fillRect(0, 0, c.width, c.height) }
        let small = c
        // Half by half: each new pixel is the middle of four
        for (let n = k; n < shrink; n *= 2) {
            const h = new OffscreenCanvas(small.width / 2, small.height / 2), to = h.getContext('2d', { willReadFrequently: true })!
            to.imageSmoothingEnabled = true; to.imageSmoothingQuality = 'low'
            to.drawImage(small, 0, 0, h.width, h.height); small = h
        }
        return small.transferToImageBitmap()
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
        this.#close(4)
        return e
    }
    /** Closes sheets that nobody uses until only `most` are open. */
    #close(most: number): void { for (const [url, o] of this.#open) { if (this.#open.size <= most) break; if (o.users === 0) { this.#open.delete(url); void o.image.then(i => i.close(), () => {}) } } }
}

// Draws the small pictures. Runs in `thumbs.worker.ts`; the page sends what to cut out of which sheet, so no list is read here.
import { settle } from '../view/Kitchen.ts'
import type { Land, Sprite } from '../view/types.ts'
import { Painter } from '../view/ground/Painter.ts'
import type { Box } from '../view/Art.ts'
import type { Key } from '../view/ground/Waterways.ts'

interface Part { sheet: string; sprite: Sprite }
/** One thing to draw: out of a sheet (`scale`: pixels to a point there), or a square of water, road or rails. */
export type Cut = (Part & { scale: number; /** On the grass of another land. */ settled?: Part & { land: Land }; /** The light of its lamps. */ glow?: Part }) | { water: Key }
export interface Order {
    /** In points, y goes down. */
    box: Box
    /** Pixels to a point of the drawing, for a screen with two pixels to a point. */
    scale: number
    isNight?: boolean
    /** Below everything: a whole land, or a slanted plate of plain grass. */
    land?: Land; grass?: { corners: readonly (readonly [number, number])[]; color: string }
    cuts: readonly Cut[]
    /** Number of the cut, place of its zero point, size; what is drawn first lies below. */
    parts: readonly (readonly [cut: number, x: number, y: number, size?: number])[]
}
export const pixels = (points: number, scale: number): number => Math.max(1, Math.ceil(points * scale - 1e-9))
export const sheetsOf = (o: Order): string[] => o.cuts.flatMap(c => 'water' in c ? [] : [c, c.settled, c.glow].flatMap(p => p ? [p.sheet] : []))
/** The next of those that wait: one whose sheets are all open, otherwise the oldest. */
export const nearest = <T extends { order: Order }>(waiting: readonly T[], isOpen: (sheet: string) => boolean): T | undefined => waiting.find(w => sheetsOf(w.order).every(isOpen)) ?? waiting[0]

type Canvas = OffscreenCanvasRenderingContext2D
/** Drawn by the processor: sheets and small pictures would only be carried to the graphics memory and back. */
function canvas(w: number, h: number): Canvas { const c = new OffscreenCanvas(w, h).getContext('2d', { willReadFrequently: true })!; c.imageSmoothingQuality = 'high'; return c }
const boxOf = (s: Sprite, k: number): Box => ({ x: -s.ax * k, y: -(s.h - s.ay) * k, width: s.w * k, height: s.h * k })
const put = (c: Canvas, i: CanvasImageSource, b: Box, x = 0, y = 0, k = 1) => c.drawImage(i, x + b.x * k, y + b.y * k, b.width * k, b.height * k)
const cutOut = (c: Canvas, i: ImageBitmap, s: Sprite, b: Box, x = 0, y = 0, k = 1) => c.drawImage(i, s.x, s.y, s.w, s.h, x + b.x * k, y + b.y * k, b.width * k, b.height * k)

export class ThumbKitchen {
    /** A sheet takes up to 16 MB. One thing needs at most three: itself, its marks, its light. */
    static readonly mostSheets = 3
    readonly #painter: Painter
    /** The one longest unused first. */
    readonly #open = new Map<string, ImageBitmap>()
    readonly #folder: string
    /** `folder`: the address of the sheets, ends with `/`. */
    constructor(folder: string) { this.#folder = folder; this.#painter = new Painter(folder) }
    isOpen(sheet: string): boolean { return this.#open.has(sheet) }
    /** Gives the sheets back. */
    rest(): void { for (const i of this.#open.values()) i.close(); this.#open.clear() }

    /** Only one at a time. */
    async make(o: Order, ratio: number): Promise<ImageBitmap> {
        const scale = o.scale * ratio / 2, w = pixels(o.box.width, scale), h = pixels(o.box.height, scale), c = canvas(w, h)
        c.setTransform(scale, 0, 0, scale, -o.box.x * scale, h - (o.box.y + o.box.height) * scale)
        if (o.land) { const g = await this.#painter.ground(o.land, 0, 0, scale, o.isNight ?? false); put(c, g.bitmap, { x: -g.anchor.x * g.width, y: -g.anchor.y * g.height, width: g.width, height: g.height }); g.bitmap.close() }
        if (o.grass) { c.fillStyle = o.grass.color; c.beginPath(); for (const [x, y] of o.grass.corners) c.lineTo(x, y); c.fill() }
        const first = o.cuts[0]
        if (!o.land && o.parts.length === 1 && first && !('water' in first)) { const [, x, y, k] = o.parts[0]!; cutOut(c, await this.#sheet(first.sheet), first.sprite, boxOf(first.sprite, 1 / first.scale), x, y, k); return c.canvas.transferToImageBitmap() }
        // First every thing by itself, sheet by sheet; then all in their order
        const ready: { image: OffscreenCanvas; box: Box }[] = [], name = (n: number) => { const t = o.cuts[n]!; return 'water' in t ? '' : t.sheet }
        for (const n of [...o.cuts.keys()].sort((a, b) => name(a) < name(b) ? -1 : name(a) > name(b) ? 1 : a - b)) ready[n] = await this.#thing(o.cuts[n]!, scale * 1.5, o.isNight ?? false)
        for (const [n, x, y, k] of o.parts) put(c, ready[n]!.image, ready[n]!.box, x, y, k)
        return c.canvas.transferToImageBitmap()
    }
    async #thing(t: Cut, scale: number, isNight: boolean): Promise<{ image: OffscreenCanvas; box: Box }> {
        if ('water' in t) {
            const p = this.#painter.water({ ...t.water, isNight }, scale), c = canvas(p.bitmap.width, p.bitmap.height)
            c.drawImage(p.bitmap, 0, 0); p.bitmap.close()
            return { image: c.canvas, box: { x: -p.anchor.x * p.width, y: -p.anchor.y * p.height, width: p.width, height: p.height } }
        }
        const s = t.sprite, own = boxOf(s, 1 / t.scale), light = isNight ? t.glow : undefined, shine = light && boxOf(light.sprite, 3 / t.scale)
        const x = Math.min(own.x, shine?.x ?? own.x), y = Math.min(own.y, shine?.y ?? own.y), right = Math.max(own.x + own.width, shine ? shine.x + shine.width : -Infinity), low = Math.max(own.y + own.height, shine ? shine.y + shine.height : -Infinity)
        const c = canvas(pixels(right - x, scale), pixels(low - y, scale)), sheet = await this.#sheet(t.sheet)
        c.setTransform(scale, 0, 0, scale, -x * scale, -y * scale)
        if (t.settled) {
            const marks = await this.#sheet(t.settled.sheet), m = t.settled.sprite, a = canvas(s.w, s.h), b = canvas(s.w, s.h)
            a.drawImage(sheet, s.x, s.y, s.w, s.h, 0, 0, s.w, s.h)
            b.drawImage(marks, m.x, m.y, m.w, m.h, s.ax - m.ax, s.h - (s.ay - m.ay) - m.h, m.w, m.h)
            const d = a.getImageData(0, 0, s.w, s.h)
            settle(d.data, b.getImageData(0, 0, s.w, s.h).data, s, t.settled.land, t.scale)
            a.putImageData(d, 0, 0); put(c, a.canvas, own)
        } else cutOut(c, sheet, s, own)
        if (isNight) { c.globalCompositeOperation = 'source-atop'; c.fillStyle = 'rgb(15.3 22.95 61.2 / 0.56)'; c.fillRect(x, y, right - x, low - y) }
        if (light) { c.globalCompositeOperation = 'lighter'; cutOut(c, await this.#sheet(light.sheet), light.sprite, shine!) }
        return { image: c.canvas, box: { x, y, width: c.canvas.width / scale, height: c.canvas.height / scale } }
    }
    async #sheet(name: string): Promise<ImageBitmap> {
        let i = this.#open.get(name)
        if (i) this.#open.delete(name)
        else {
            for (const [old, o] of this.#open) { if (this.#open.size < ThumbKitchen.mostSheets) break; this.#open.delete(old); o.close() }
            const r = await fetch(this.#folder + name)
            if (!r.ok) throw new Error(`${name}: ${r.status}`)
            i = await createImageBitmap(await r.blob())
        }
        this.#open.set(name, i)
        return i
    }
}

// What `ValeGround` and `LandGround` share. The Mac reckons with `Float`, and where trees stand depends on it: every step here is rounded to one.
import { Dice } from '../../core/Dice.ts'

export type F3 = readonly [number, number, number]
const f = Math.fround

function hash(x: number, y: number): number {
    let v = Math.imul(x, 374761393) + Math.imul(y, 668265263) | 0
    v = Math.imul(v ^ v >>> 13, 1274126177)
    return ((v ^ v >>> 16) & 0xFFFFFF) / 16777216
}
export function noise(x0: number, y0: number): number {
    const x = f(x0), y = f(y0), i = Math.floor(x), j = Math.floor(y), a = f(x - i), b = f(y - j), u = f(f(a * a) * f(3 - f(2 * a))), v = f(f(b * b) * f(3 - f(2 * b)))
    const p = hash(i, j), q = hash(i + 1, j), r = hash(i, j + 1), s = hash(i + 1, j + 1)
    return f(f(f(p + f(f(q - p) * u)) * f(1 - v)) + f(f(r + f(f(s - r) * u)) * v))
}
export const limit = (x: number, low: number, high: number): number => x < low ? low : x > high ? high : x
export function smooth(a: number, b: number, x: number): number { const t = limit((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) }
export function bump(a: number, b: number, x: number): number { const t = (x - a) / (b - a); return t <= 0 || t >= 1 ? 0 : Math.sin(t * Math.PI) }
export const tint = (h: number): F3 => [(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255]
export const blend = (a: F3, b: F3, t: number): F3 => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]
export const times = (a: F3, k: number): F3 => [a[0] * k, a[1] * k, a[2] * k]

/** A part of the field's drawing in points, y UP as on the Mac. */
export interface Box { x: number; y: number; width: number; height: number }
export const side = 512
/** A canvas that is read again. Not on the graphics processor, so it looks the same everywhere. */
export function canvas(w: number, h: number): OffscreenCanvasRenderingContext2D { return new OffscreenCanvas(w, h).getContext('2d', { willReadFrequently: true })! }

/** Blades of grass that repeat without a seam, from about -1 to 1. */
export function blades(d: Dice, scale: number, left: number, right: number): Float32Array {
    const c = canvas(side, side), any = (a: number, b: number) => a + (b - a) * d.below(1000) / 1000
    c.fillStyle = 'rgb(127.5 127.5 127.5)'; c.fillRect(0, 0, side, side)
    c.setTransform(1, 0, 0, -1, 0, side); c.lineCap = 'round'; c.lineWidth = 1.15 * scale
    for (const tone of [0.2, 0.84, 0.34, 0.72, 0.26, 0.92]) {
        c.beginPath()
        for (let n = 0; n < 1700; n++) {
            const x = any(0, side), y = any(0, side), h = any(2.5, 6) * scale, lean = any(left, right) * scale
            for (const a of [0, -side]) if (a === 0 || x > side - 12) for (const b of [0, -side]) if (b === 0 || y > side - 12) { c.moveTo(x + a, y + b); c.lineTo(x + a + lean, y + b + h) }
        }
        c.strokeStyle = `rgb(${tone * 255} ${tone * 255} ${tone * 255} / 0.55)`; c.stroke()
    }
    const p = c.getImageData(0, 0, side, side).data, out = new Float32Array(side * side)
    for (let i = 0; i < out.length; i++) out[i] = (p[i * 4]! - 128) / 100
    return out
}
/** Mown stripes. */
export const stripes = Float32Array.from({ length: 256 }, (_, k) => limit(Math.sin(k / 128 * Math.PI) * 3.2, -1, 1))
/** Writes a picture in strips, so that a phone needs little memory besides the picture. */
export function strips(c: OffscreenCanvasRenderingContext2D, w: number, h: number, row: (j: number, to: Uint32Array, at: number) => void): void {
    const high = 128, image = new ImageData(w, high), to = new Uint32Array(image.data.buffer)
    for (let j = 0; j < h; j += high) { for (let n = 0; n < high && j + n < h; n++) row(j + n, to, n * w); c.putImageData(image, 0, j) }
}
/** One point of a ground, cut off as on the Mac. */
export function packed(r: number, g: number, b: number, isNight: boolean): number {
    if (isNight) { r = r * 0.44 + 0.034; g = g * 0.44 + 0.05; b = b * 0.44 + 0.134 }
    return (0xFF000000 | limit(b * 255, 0, 255) << 16 | limit(g * 255, 0, 255) << 8 | limit(r * 255, 0, 255)) >>> 0
}

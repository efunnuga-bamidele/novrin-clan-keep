// Water, roads and rails, one picture for each square. Its shape follows the eight squares around it, so that rivers wind and roads join.
import { Turn } from '../View.ts'
import type { Land } from '../types.ts'
import { blend as mix, limit, smooth, times, tint as rgb, type F3 } from './Noise.ts'

/** The same cases in the same order as the core's. */
export type Ground = 'water' | 'road' | 'rail' | 'bridge' | 'railBridge'
const order: readonly Ground[] = ['water', 'road', 'rail', 'bridge', 'railBridge'], f = Math.fround
const blend = (a: F3, b: F3, t: number): F3 => mix(a, b, limit(t, 0, 1))
/** The pattern repeats after this many squares, so that few pictures serve a long river. */
const period = 4, around = (v: number, n: number) => ((v % n) + n) % n
function hash(x: number, y: number, n: number): number {
    let v = Math.imul(around(x, n), 374761393) + Math.imul(around(y, n), 668265263) + Math.imul(n, 974711) | 0
    v = Math.imul(v ^ v >>> 13, 1274126177)
    return ((v ^ v >>> 16) & 0xFFFFFF) / 16777216
}
/** `fine`: knots in a square. */
function noise(x: number, y: number, fine: number): number {
    const n = period * fine, p = f(f(x) * fine), q = f(f(y) * fine), i = Math.floor(p), j = Math.floor(q), a = p - i, b = q - j, u = a * a * (3 - 2 * a), v = b * b * (3 - 2 * b)
    return (hash(i, j, n) * (1 - u) + hash(i + 1, j, n) * u) * (1 - v) + (hash(i, j + 1, n) * (1 - u) + hash(i + 1, j + 1, n) * u) * v
}
/** How deep a place lies inside the squares of its kind: 0 at their edge, about half a square in the middle. Corners are round, outside and inside. */
function depth(x: number, y: number, m: number): number {
    const left = m & 8 ? 9 : x, right = m & 16 ? 9 : 1 - x, up = m & 2 ? 9 : y, down = m & 64 ? 9 : 1 - y
    const corner = (a: number, b: number) => a < 0.5 && b < 0.5 ? 0.5 - Math.sqrt((0.5 - a) ** 2 + (0.5 - b) ** 2) : Math.min(a, b)
    let d = Math.min(corner(left, up), corner(right, up), corner(left, down), corner(right, down))
    const inner = (own: number, both: number, a: number, b: number) => { if ((m & own) === 0 && (m & both) === both) d = Math.min(d, Math.sqrt(a * a + b * b)) }
    inner(1, 10, x, y); inner(4, 18, 1 - x, y); inner(32, 72, x, 1 - y); inner(128, 80, 1 - x, 1 - y)
    return d
}

export interface Key { ground: Ground; mask: number; x: number; y: number; land: Land; tier: number; isNight: boolean }
/** One picture's points, premultiplied as on the Mac. */
export interface Square { pixels: Uint8Array; w: number; h: number }
type Spot = { x: number; y: number }
/** A little more than the square, so that no line shows between two of them. y UP. */
export const squareBox = { x: -33, y: -33, width: 66, height: 34 }

export const Waterways = {
    /** Finer than the rendered buildings beside it nobody sees it. */
    sharpest: 3,
    /** The eight around it: bit n for (dx, dy) in rows, without the middle. */
    mask: (s: Spot, isIt: (x: number, y: number) => boolean): number => Turn.around.reduce((m, [x, y], n) => isIt(s.x + x, s.y + y) ? m | 1 << n : m, 0),
    /** What one picture needs to know; `s`: the square as it is seen. */
    key: (ground: Ground, s: Spot, mask: number, land: Land, tier: number, isNight: boolean): Key => ({ ground, mask, x: around(s.x, period), y: around(s.y, period), land, tier, isNight }),
    name: (k: Key): string => `ground ${order.indexOf(k.ground)} ${k.mask} ${k.x} ${k.y} ${k.tier}`,
    /** A bridge is drawn as the water below it; the bridge itself is a model. */
    paint(k: Key, scale: number): Square {
        const box = squareBox, w = Math.round(box.width * scale), h = Math.round(box.height * scale), pixels = new Uint8Array(w * h * 4), kind = k.ground === 'rail' ? rail : k.ground === 'road' ? road : water
        for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
            const a = (box.x + (i + 0.5) / scale) / 32, b = ((j + 0.5) / scale - box.y - box.height) / 16, gx = (a + b) / 2, gy = (b - a) / 2
            if (!(gx > -0.02 && gy > -0.02 && gx < 1.02 && gy < 1.02)) continue
            let [c, alpha] = kind(limit(gx, 0, 0.9999), limit(gy, 0, 0.9999), k)
            if (k.isNight) c = mix(c, [0.06, 0.09, 0.24], 0.56)
            alpha = limit(alpha, 0, 1)
            const n = (j * w + i) * 4
            for (let q = 0; q < 3; q++) pixels[n + q] = limit(c[q as 0 | 1 | 2], 0, 1) * alpha * 255 + 0.5
            pixels[n + 3] = alpha * 255 + 0.5
        }
        return { pixels, w, h }
    },
}

const colors = { soil: [rgb(0x7A5C36), rgb(0x5B4329)], foam: [0.95, 1, 0.98], crest: [0.93, 1, 1], shallow: rgb(0x6CC9C4), earth: [rgb(0xC39B62), rgb(0xA67F4C)], cobble: [rgb(0xB9B2A3), rgb(0x8F897D), rgb(0x5E574B)], kerb: [rgb(0xD3CBB8), rgb(0x9A917F)], tar: [rgb(0x565B63), rgb(0x484D55)], line: rgb(0xF3EFE2), stone: [rgb(0xC9C5BA), rgb(0xB3AFA4)], gravel: [rgb(0x9C948A), rgb(0x6F685F)], wood: [rgb(0x6B4A2E), rgb(0x553922)], shine: rgb(0xE2E6EA), steel: rgb(0x6C747C) } satisfies Record<string, F3 | F3[]>

function water(x: number, y: number, k: Key): [F3, number] {
    const u = k.x + x, v = k.y + y, wild = (noise(u, v, 2) - 0.5) * 0.16 + (noise(u, v, 7) - 0.5) * 0.05, d = depth(x, y, k.mask) + wild
    // From the grass down: worn grass, wet earth, shallow water with foam, deep water
    const sand = rgb(k.land === 'shore' ? 0xE6CF98 : 0xB99B63), deep = rgb(k.land === 'moor' ? 0x3E6E7E : 0x2B87A8)
    // The far bank is seen from the front and is darker; it throws a shadow on the water
    const far = Math.min(k.mask & 2 ? 9 : y, k.mask & 8 ? 9 : x) + wild
    let c: F3
    if (d < 0.15) {
        const soil = blend(colors.soil[0]!, colors.soil[1]!, noise(u, v, 9))
        c = blend(blend(soil, sand, 0.35), soil, smooth(0.05, 0.15, d) * 0.6)
        return [far < 0.16 ? times(c, 0.72) : c, smooth(0, 0.07, d)]
    }
    c = blend(blend(sand, colors.shallow, smooth(0.15, 0.2, d)), deep, smooth(0.2, 0.5, d))
    const wave = noise(u + 0.35 * Math.sin(v * Math.PI / 2), v, 5) * 0.6 + noise(u, v, 11) * 0.4, add = (wave - 0.5) * 0.09
    c = [c[0] + add, c[1] + add, c[2] + add]
    if (wave > 0.73) c = blend(c, colors.crest as unknown as F3, (wave - 0.73) * 3.2)
    // Foam along the bank
    c = blend(c, colors.foam as unknown as F3, (1 - smooth(0, 0.025, Math.abs(d - 0.185))) * 0.65)
    return [times(c, 1 - 0.34 * (1 - smooth(0.12, 0.34, far))), 1]
}
function road(x: number, y: number, k: Key): [F3, number] {
    const u = k.x + x, v = k.y + y, m = k.mask, tier = k.tier, wild = tier > 1 ? 0 : ((noise(u, v, 3) - 0.5) * 0.14 + (noise(u, v, 8) - 0.5) * 0.06) * (tier === 0 ? 1 : 0.45)
    const d = depth(x, y, m) + wild, along = (m & 24) !== 0, down = (m & 66) !== 0
    if (tier === 0) {
        // Trodden earth with two ruts
        let c = blend(colors.earth[0]!, colors.earth[1]!, noise(u, v, 12) * 0.7 + noise(u, v, 2) * 0.5)
        if (along !== down) { const t = along ? y : x; c = times(c, 1 - 0.16 * (1 - smooth(0.03, 0.09, Math.min(Math.abs(t - 0.34), Math.abs(t - 0.66)) + wild * 0.3))) }
        return [times(c, 0.84 + 0.16 * smooth(0.06, 0.2, d)), smooth(0.04, 0.14, d)]
    }
    if (tier === 1) {
        // Cobbles in rows, each a little different, with a kerb
        const q = Math.floor(v * 6), uu = u * 6 + (q % 2 === 0 ? 0.5 : 0), p = Math.floor(uu), gap = smooth(0.33, 0.47, Math.max(Math.abs(uu - p - 0.5), Math.abs(v * 6 - q - 0.5)))
        const c = d < 0.13 ? blend(colors.kerb[0]!, colors.kerb[1]!, smooth(0.1, 0.13, d)) : blend(blend(colors.cobble[0]!, colors.cobble[1]!, hash(p, q, period * 6)), colors.cobble[2]!, gap)
        return [c, smooth(0.03, 0.06, d)]
    }
    // Asphalt, pavement and a white line
    const grain = noise(u, v, 12)
    let c = blend(colors.tar[0]!, colors.tar[1]!, grain)
    if (along !== down) { const [s, t] = along ? [y, x] : [x, y]; if (Math.abs(s - 0.5) < 0.028 && Math.abs(t - 0.5) < 0.24) c = colors.line }
    if (d < 0.17) c = times(blend(colors.stone[0]!, colors.stone[1]!, grain), d > 0.145 ? 0.72 : 1)
    return [c, smooth(0.02, 0.04, d)]
}
function rail(x: number, y: number, k: Key): [F3, number] {
    const u = k.x + x, v = k.y + y, m = k.mask, grain = noise(u, v, 12), d = depth(x, y, m) + (noise(u, v, 4) - 0.5) * 0.08, along = (m & 24) !== 0, down = (m & 66) !== 0
    let c = blend(colors.gravel[0]!, colors.gravel[1]!, grain * 1.3 - 0.15)
    /** Across the way and along it, in squares. */
    const track = (t: number, s: number) => {
        if (Math.abs(t) < 0.27 && Math.abs(s * 5 % 1 - 0.5) < 0.2) c = blend(colors.wood[0]!, colors.wood[1]!, grain)
        const r = Math.abs(Math.abs(t) - 0.17)
        if (r < 0.035) c = r < 0.016 ? colors.shine : colors.steel
    }
    if (along && down && (m & 24) !== 24 && (m & 66) !== 66) {
        // A bend round the corner between the two
        const cx = m & 16 ? 1 : 0, cy = m & 64 ? 1 : 0
        track(Math.sqrt((x - cx) ** 2 + (y - cy) ** 2) - 0.5, Math.atan2(Math.abs(y - cy), Math.abs(x - cx)) * 2 / Math.PI * 0.8)
    } else {
        if (along || !down) track(y - 0.5, x)
        if (down) track(x - 0.5, y)
    }
    return [c, smooth(0.08, 0.17, d)]
}

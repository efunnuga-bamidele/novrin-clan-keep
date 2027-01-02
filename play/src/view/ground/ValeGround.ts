// The grass, the bank round the field and the forest floor of the vale, and its paths: soft patches on a coarse net, blades of grass pixel by pixel.
import { Dice } from '../../core/Dice.ts'
import { Turn, type Point } from '../View.ts'
import type { Land } from '../types.ts'
import { blades, blend, bump, canvas, limit, noise, packed, smooth, strips, stripes, times, tint, type Box, type F3 } from './Noise.ts'
import { look, pathBox } from './Look.ts'

const f = Math.fround
export interface Stone { at: Point; kind: number; size: number }

/** Squares beyond the crest of the bank, less than 0 on the field, and the way out from it. `r`: how round the corners are, `half`: half the field. */
export function crest(gx: number, gy: number, r: number, half: number, wild: number): [number, number, number] {
    const x = f(f(Math.abs(f(gx - 16)) - half) + r), y = f(f(Math.abs(f(gy - 16)) - half) + r), a = Math.max(x, 0), b = Math.max(y, 0), l = f(Math.sqrt(f(f(a * a) + f(b * b)))), sx = gx < 16 ? -1 : 1, sy = gy < 16 ? -1 : 1
    const d = f(f(f(l + Math.min(0, Math.max(x, y))) - r) + wild)
    return l > 0.001 ? [d, a / l * sx, b / l * sy] : x > y ? [d, sx, 0] : [d, 0, sy]
}
export const ragged = (one: number, two: number): number => f(f(f(one - 0.5) * 1.5) + f(f(two - 0.5) * f(0.35)))
function edge(x: number, y: number, more: number): [number, number, number] {
    const gx = f(x), gy = f(y), a = f(0.33), b = f(1.1)
    return crest(gx, gy, 5, 17.5 + more, ragged(noise(f(gx * a) + 50, f(gy * a) + 50), noise(f(gx * b) + 90, f(gy * b) + 90)))
}

export const ValeGround = {
    paint(c: OffscreenCanvasRenderingContext2D, w: number, h: number, box: Box, scale: number, isNight: boolean, grown: number, turn: Turn): void {
        const more = 2 * grown, halfWide = box.width / 2, halfHigh = box.height / 2, left = box.x, top = box.y + box.height, cols = Math.trunc(box.width / 8) + 2, rows = Math.trunc(box.height / 8) + 2, back = turn.back
        // The coarse net: colour, distance to the crest, light on the outer slope, share of mown grass
        const S = 6, net = new Float32Array(cols * rows * S), far = look('vale').around, dark = tint(0x74A635), light = tint(0x9DC84A), woods = [tint(0x4B7A2E), tint(0x648F38), tint(0x77703A)] as const
        for (let j = 0, o = 0; j < rows; j++) for (let i = 0; i < cols; i++, o += S) {
            const x = left + i * 8, y = top - j * 8, a = x / 32, b = -y / 16, [gx, gy] = back.point((a + b) / 2, (b - a) / 2), [d, wx, wy] = edge(gx, gy, more), out = turn.direction(wx, wy)
            const big = noise(gx * 0.13 + 20, gy * 0.13 + 20) * 0.65 + noise(gx * 0.31 + 70, gy * 0.31 + 70) * 0.35
            let k = times(blend(dark, light, smooth(0.28, 0.74, big)), 1 + (noise(gx * 0.8 + 30, gy * 0.8 + 30) - 0.5) * 0.1)
            const inside = Math.max(Math.abs(gx - 16), Math.abs(gy - 16)) + (noise(gx * 0.9 + 11, gy * 0.9 + 11) - 0.5) * 0.5, mown = 1 - smooth(12.9 + more, 13.5 + more, inside)
            k = blend(times(k, 0.94), [k[0] * 1.05, k[1] * 1.045, k[2]], mown)
            // Warm light from the upper left over the whole field
            k = times(k, 1.05 - 0.1 * smooth(-700, 800, x - (y + 512) * 0.6))
            const leaves = smooth(0.5, 0.78, noise(gx * 0.45 + 130, gy * 0.45 + 130)), deep = noise(gx * 0.24 + 170, gy * 0.24 + 170)
            k = blend(k, times(blend(blend(woods[0], woods[1], deep), woods[2], leaves * 0.5), 1 - 0.2 * smooth(3, 10, d)), smooth(0.35, 1.3, d))
            k = blend(k, far, smooth(0.78, 1, Math.max(Math.abs(x) / halfWide, Math.abs(y + 510) / halfHigh)))
            net[o] = k[0]; net[o + 1] = k[1]; net[o + 2] = k[2]; net[o + 3] = d; net[o + 4] = out[0] * -0.5 + out[1] * 0.866; net[o + 5] = mown
        }
        const grass = blades(new Dice(4711), scale, -2.2, 2.2), cross = new Float32Array(4096), line = new Float32Array(cols * S), soil = tint(0x9A7442), px = 1 / scale
        // The bank across: how dark, how much bare earth, its two slopes
        for (let k = 0; k < 1024; k++) { const d = k / 1024 * 5 - 2; cross[k * 4] = 1 - 0.4 * bump(0.55, 1.5, d) + 0.1 * bump(-0.55, 0.35, d); cross[k * 4 + 1] = 0.8 * bump(0.18, 0.95, d); cross[k * 4 + 2] = bump(0.1, 1.1, d) * 0.27 - bump(-1.1, 0.05, d) * 0.15 }
        strips(c, w, h, (j, to, at) => {
            const y = top - (j + 0.5) * px, v = (top - y) / 8, r = Math.trunc(v), fv = v - r, b = -y / 16, blade0 = (j & 511) * 512, first = r * cols * S
            for (let i = 0; i < line.length; i++) { const p = net[first + i]!; line[i] = p + (net[first + line.length + i]! - p) * fv }
            for (let i = 0; i < w; i++) {
                const u = (i + 0.5) * px / 8, k = u | 0, t = u - k, p = k * S, q = p + S, blade = grass[blade0 + (i & 511)]!
                const d = line[p + 3]! + (line[q + 3]! - line[p + 3]!) * t + blade * 0.13, mown = line[p + 5]! + (line[q + 5]! - line[p + 5]!) * t, s = limit((d + 2) * 204.8, 0, 1023) << 2, bare = cross[s + 1]!
                let light = 1 + blade * (0.125 - 0.045 * mown)
                if (mown > 0) { const a = (left + (i + 0.5) * px) / 32; light += 0.027 * mown * stripes[(a + b) * 64 & 255]! * stripes[(b - a) * 64 & 255]! }
                light = light * cross[s]! + cross[s + 2]! * (line[p + 4]! + (line[q + 4]! - line[p + 4]!) * t)
                const red = line[p]! + (line[q]! - line[p]!) * t, green = line[p + 1]! + (line[q + 1]! - line[p + 1]!) * t, blue = line[p + 2]! + (line[q + 2]! - line[p + 2]!) * t
                to[at + i] = packed((red + (soil[0] - red) * bare) * light, (green + (soil[1] - green) * bare) * light, (blue + (soil[2] - blue) * bare) * light, isNight)
            }
        })
    },
    /** Where stones lie along the bank, the furthest first. */
    stones(grown = 0, view = new Turn()): Stone[] {
        return along(new Dice(99), 30 + 4 * grown, view, (x, y) => edge(x, y, 2 * grown)[0], d => d.below(4) === 0 ? 1.2 : 0.55 + d.below(35) / 100, closeBy)
    },
    /** Trodden earth along the curves, its edges eaten by the grass. */
    paths(curves: readonly (readonly [Point, Point, Point])[], land: Land, grown: number, isNight: boolean): OffscreenCanvasRenderingContext2D {
        const box = pathBox(grown), w = box.width, h = box.height, mw = w / 2, mh = h / 2, m = canvas(mw, mh)
        m.fillStyle = '#000'; m.fillRect(0, 0, mw, mh); m.setTransform(0.5, 0, 0, 0.5, -box.x / 2, mh + box.y / 2); m.lineCap = 'round'; m.lineJoin = 'round'
        m.beginPath()
        for (const [a, b, c] of curves) { m.moveTo(a.x, a.y); m.quadraticCurveTo(b.x, b.y, c.x, c.y) }
        // From wide and dark to narrow and light: how near the middle is
        for (let k = 1; k <= 9; k++) { const t = k / 9 * 255; m.strokeStyle = `rgb(${t} ${t} ${t})`; m.lineWidth = 36 - k * 3.2; m.stroke() }
        const data = m.getImageData(0, 0, mw, mh).data, mask = new Uint8Array(mw * mh)
        for (let i = 0; i < mask.length; i++) mask[i] = data[i * 4]!
        const grass = blades(new Dice(4711), 1, -2.2, 2.2), [rim, earth, warm] = trodden[land].map(tint) as [F3, F3, F3], out = canvas(w, h)
        strips(out, w, h, (j, to, at) => {
            const r = Math.min(mh - 2, j >> 1), fv = (j & 1) * 0.5
            for (let i = 0; i < w; i++) {
                to[at + i] = 0
                const o = r * mw + Math.min(mw - 2, i >> 1), a = mask[o]!, b = mask[o + 1]!, e = mask[o + mw]!, g = mask[o + mw + 1]!
                if (a + b + e + g === 0) continue
                const fu = (i & 1) * 0.5, near0 = ((a + (b - a) * fu) * (1 - fv) + (e + (g - e) * fu) * fv) / 255, blade = grass[(j & 511) * 512 + (i & 511)]!
                const near = near0 + blade * 0.13 + (noise(i / 21, j / 12) - 0.5) * 0.34, alpha = Math.trunc(smooth(0.24, 0.5, near) * 0.96 * 255)
                if (alpha <= 0) continue
                // A little sunk: the side towards the sun lies in shadow, the other catches light
                const slope = ((b - a) * 0.8 + (e - a) * 1.2) / 255, light = 1 + blade * 0.05 + (noise(i / 4, j / 2.6) - 0.5) * 0.13 - slope * 0.55, t = smooth(0.35, 0.8, noise(i / 46 + 9, j / 24 + 9)), s = smooth(0.34, 0.72, near)
                const one = (q: 0 | 1 | 2) => (rim[q] + (earth[q] + (warm[q] - earth[q]) * t - rim[q]) * s) * light
                to[at + i] = (packed(one(0), one(1), one(2), isNight) & 0xFFFFFF | alpha << 24) >>> 0
            }
        })
        return out
    },
}
/** The rim, the earth and its lighter patches on the paths of each land. */
const trodden: Record<Land, number[]> = { vale: [0x80653A, 0xBF9660, 0xD2AC74], shore: [0x9C8348, 0xD8BA7C, 0xEAD29C], moor: [0x54402E, 0x84654A, 0x9E7C5C], cliffs: [0x96683E, 0xC78C58, 0xDCA974], fells: [0x7488A6, 0x8C8A94, 0xA5A0A4] }

/** Two or three close together, then a gap. */
export const closeBy = (d: Dice): number => d.below(5) < 3 ? 0.06 : 0.2 + d.below(14) / 100
export function along(d: Dice, reach: number, view: Turn, off: (x: number, y: number) => number, size: (d: Dice) => number, step: (d: Dice) => number): Stone[] {
    const out: Stone[] = []
    for (let turn = 0; turn < 2 * Math.PI;) {
        let near = 8, away = reach
        for (let n = 0; n < 14; n++) { const m = (near + away) / 2; if (off(16 + Math.cos(turn) * m, 16 + Math.sin(turn) * m) < f(0.3)) near = m; else away = m }
        out.push({ at: view.screen(16 + Math.cos(turn) * near, 16 + Math.sin(turn) * near), kind: d.below(4), size: size(d) })
        turn += step(d)
    }
    return out.sort((a, b) => a.at.y - b.at.y)
}

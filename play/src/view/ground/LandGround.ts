// The painted ground of the lands other than the vale: field, bank, wild ground, and a sea or dark pools. One row of `paints` for each land.
import { Dice } from '../../core/Dice.ts'
import { Turn, type Point } from '../View.ts'
import type { Land } from '../types.ts'
import { blades, blend, bump, limit, noise, packed, side, smooth, strips, stripes, times, tint, type Box, type F3 } from './Noise.ts'
import { look } from './Look.ts'
import { along, closeBy, crest, ragged, type Stone } from './ValeGround.ts'

type Wild = Exclude<Land, 'vale'>
interface Paint {
    field: [number, number]; wild: [number, number]; patches: [number, number]; soil: number
    /** Bare earth and shadow on the bank, blades of grass and ripples on the ground outside */
    bare: number; bank: number; blades: number; ripples: number
    /** Water from the edge to the deep, and how wide that is; the wet ground beside it; lines of foam: where, how wide, how strong */
    shallow: number; middle: number; deep: number; depth: number; clear: number; wet: number; wetWide: number; foam: number; lines: F3[]; waves: number
    /** Blades of grass on the field */
    lawn: number
}
const paints: Record<Wild, Paint> = {
        shore: { lawn: 0.115, field: [0xB2BD66, 0xCFD184], wild: [0xE6C98C, 0xF3DFAE], patches: [0xB9BC6C, 0xDDB678], soil: 0xDDB878, bare: 0.5, bank: 0.55, blades: 0.045, ripples: 0.05, shallow: 0x8FDCCB, middle: 0x45B4BE, deep: 0x2C8CA6, depth: 6, clear: 0.9, wet: 0.24, wetWide: 0.9, foam: 0xFFFDF2, lines: [[0.06, 0.2, 0.95], [0.85, 0.13, 0.5], [1.8, 0.1, 0.25]], waves: 0.11 },
        moor: { lawn: 0.115, field: [0xA0A85F, 0xC7C98C], wild: [0x857B48, 0xA89E62], patches: [0x8A5A80, 0xA8683C], soil: 0x4E3628, bare: 0.9, bank: 1, blades: 0.13, ripples: 0, shallow: 0x5B4838, middle: 0x36343F, deep: 0x2B303E, depth: 2.2, clear: 0.35, wet: 0.5, wetWide: 0.7, foam: 0xA9B6CC, lines: [[0.3, 0.1, 0.3]], waves: 0.16 },
        cliffs: { lawn: 0.115, field: [0x93AE6A, 0xB6C988], wild: [0xCFA661, 0xE8C988], patches: [0xA5AC5C, 0xC08A56], soil: 0xC98A58, bare: 0.75, bank: 0.85, blades: 0.1, ripples: 0, shallow: 0xA8E4E2, middle: 0x5CB6D2, deep: 0x4B86A8, depth: 5, clear: 0.6, wet: 0.2, wetWide: 0.6, foam: 0xFFFFFF, lines: [[0.06, 0.22, 0.95], [0.8, 0.13, 0.5], [1.7, 0.1, 0.25]], waves: 0.1 },
        fells: { field: [0x9CC1EA, 0xBBD8F5], wild: [0xB6CAE1, 0xDAE5F1], patches: [0x9BB4D3, 0xE6EDF5], soil: 0x86A6D0, bare: 0.55, bank: 0.7, blades: 0.02, ripples: 0.04, shallow: 0xD3EBF6, middle: 0x8CC4DF, deep: 0x5B9FC8, depth: 1.9, clear: 0.3, wet: 0.1, wetWide: 0.6, foam: 0xF4FAFF, lines: [[0.08, 0.2, 0.85]], waves: 0.025, lawn: 0.05 }
}
const f = Math.fround
/** Squares beyond the crest of the bank, less than 0 on the field, and the way out from it. */
function edge(l: Wild, x: number, y: number): [number, number, number] {
    const gx = f(x), gy = f(y), s = l === 'shore' ? 210 : l === 'moor' ? 340 : l === 'cliffs' ? 470 : 610, a = f(0.33), b = f(1.1)
    return crest(gx, gy, 6, 17.5, ragged(noise(f(gx * a) + s, f(gy * a) + s), noise(f(gx * b) + s, f(gy * b) + 90)))
}
const three = (...all: F3[]): F3[] => all.map(p => [f(p[0]), f(p[1]), f(p[2])])
/** At `fallAt` a stream goes over the brink. */
const fallAt = 704
const islets = three([13, 41.2, 2.9], [41.4, 13.8, 3], [39.6, 24.4, 1.5], [22, 40.4, 1.3]), lagoons = three([20.6, -8.2, 2.7], [-7.6, 23.6, 2.3])
const pools = three([13, 40.4, 2.5], [40, 9, 2.6], [-7.4, 16, 2.3], [19, -7.6, 2.4], [26.5, 38.4, 1.5], [39.6, 25.5, 1.8], [-8, 28, 1.8], [3, -9, 2])
const tarns = three([11 + f(24.05), f(24.05) - 11, 1.25], [9, -6.6, 1.9], [-7.6, 21, 1.7])
const frozen = three([11.6, 40, 3], [40.4, 11, 2.8], [-7.8, 18, 2.6], [20, -7.9, 2.5], [27.4, 38.6, 1.6], [38.8, 26.4, 1.7], [3, -8.6, 1.8])
/** The cliffs end in front: how high on the picture the brink is at x, and how deep the wall falls. */
function brink(x0: number): number {
    const x = f(x0), part = (a: number, b: number, c: number, k: number) => f(f(noise(f(x / a) + b, c) - 0.5) * k)
    return f(f(f(f(f(f(Math.sqrt(f(f(x * x) + 25600))) * 0.5) - 1166) + part(150, 30, 7.5, 66)) + part(46, 80, 3.5, 28)) + part(13, 210, 1.5, 8))
}
const depth = (x: number): number => 166 + noise(x / 120 + 60, 9.5) * 44
/** The bridge to the pillar at x = -880 begins at the brink, 3.6 squares back and 4.4 up. */
export const bridgeFoot = brink(-765) - 212
const pillars: F3[] = [[-880, bridgeFoot, 1.15], [789, -935, 0.85], [911, -935, 0.8], [-1010, -880, 0.95], [1030, -850, 0.95], [470, -1130, 0.95], [-770, -1035, 0.75], [960, -1015, 0.75]]
const haze = tint(0xA4C6DC), turf = tint(0xC2B05A), stream = tint(0x9ED8EC), seabed = tint(0x8A5C48), white: F3 = [1, 1, 1], layers = [0xE2A86A, 0xC26F45, 0xF0CB94, 0xB85F3E, 0xD9965A].map(tint)
interface Column { brink: number; deep: number; face: number; bend: number; fall: number; lip: number; mist: number }
/** The striped wall `down` points below the brink. */
function wall(k: Column, x: number, down: number): F3 {
    let c: F3
    if (down < k.lip) c = times(turf, 1.06 - down / k.lip * 0.34)
    else {
        const s = down * 0.036 + k.bend, n = Math.floor(s), t = s - n
        // Each layer stands out a little above the next
        let light = k.face + 0.13 * (1 - smooth(0.06, 0.26, t)) - 0.2 * smooth(0.74, 0.98, t)
        light *= 1 - 0.34 * smooth(0.3, 0.14, noise(x / 8 + n * 17, down / 70 + 40)); light *= 0.66 + 0.34 * smooth(6, 34, down)
        c = blend(times(layers[n % 5]!, (1 + 0.045 * Math.sin(s * 21)) * light), haze, 0.5 * (down / k.deep) ** 2)
    }
    return k.fall > 0 ? blend(c, blend(stream, white, smooth(0.3, 0.7, noise(x / 3.4 + 90, down / 46 + 20))), k.fall) : c
}
/** Squares into the water, less than 0 on dry ground. */
function water(l: Wild, gx0: number, gy0: number, d: number): number {
    const gx = f(gx0), gy = f(gy0), a = f(0.42), b = f(1.2), wild = f(f(f(noise(f(gx * a) + 400, f(gy * a) + 400) - 0.5) * 1.5) + f(f(noise(f(gx * b) + 430, f(gy * b) + 430) - 0.5) * f(0.3)))
    const round = (c: F3) => { const x = f(gx - c[0]), y = f(gy - c[1]); return f(f(f(Math.sqrt(f(f(x * x) + f(y * y)))) - c[2]) + f(wild * f(0.55))) }
    if (l === 'cliffs') {
        const x = f(f(gx - gy) * 32), y = f(-f(gx + gy) * 16)
        return Math.max(-9, ...tarns.map(t => -round(t)), y < -770 && y > -984 ? f(f(26 - Math.abs(f(x - fallAt))) / 40) : -9)
    }
    if (l !== 'shore') { let out = -9; for (const p of l === 'fells' ? frozen : pools) out = Math.max(out, -round(p)); return out }
    // Dunes behind the field, an island all in all
    const x = f(f(gx - gy) * 32), y = f(f(-f(gx + gy) * 32) + 120), p = f(x / 1280), q = f(y / 640), r = f(Math.sqrt(f(f(p * p) + f(q * q)))), u = f(p / 1280), v = f(q / 640), slope = Math.max(f(0.0004), f(Math.sqrt(f(f(u * u) + f(v * v)))))
    let out = Math.min(f(f(f(f(f(r - 1) * r) / slope) / 45) + wild), f(f(d - f(3.1)) - f(wild * f(0.8))))
    for (const i of islets) out = Math.min(out, round(i))
    for (const i of lagoons) out = Math.max(out, Math.min(-round(i), f(d - f(1.6))))
    return out
}
/** Whether something may grow here. */
export function isDry(l: Land, x: number, y: number): boolean {
    if (l === 'vale') return true
    if (l === 'cliffs' && f(-(x + y) * 16) < f(brink(f(f(x - y) * 32)) + 34)) return false
    return water(l, x, y, edge(l, x, y)[0]) < f(-0.55)
}
/** Two squares that repeat without a seam, from about -1 to 1: blades of grass, and the crests of small waves. */
function textures(scale: number): { grass: Float32Array; waves: Float32Array } {
    const d = new Dice(815), grass = blades(d, scale, -1, 3.4), waves = new Float32Array(side * side), tau = Math.PI / 256, all = Array.from({ length: 7 }, (): F3 => { const a = d.below(13) - 6, b = 11 + d.below(18); return [a, b, d.below(628) / 100] })
    for (let y = 0; y < side; y++) for (let x = 0; x < side; x++) {
        const bend = Math.sin(x * tau * 3 + y * tau * 2) * 1.3
        let v = 0
        for (const k of all) v += Math.sin(x * tau * k[0] + y * tau * k[1] + k[2] + bend)
        waves[y * side + x] = limit(v / 3.2, -1, 1.4)
    }
    return { grass, waves }
}

export const LandGround = {
    paint(c: OffscreenCanvasRenderingContext2D, w: number, h: number, box: Box, l: Wild, scale: number, isNight: boolean, turn: Turn): void {
        const k = paints[l], left = box.x, top = box.y + box.height, cols = Math.trunc(box.width / 8) + 2, rows = Math.trunc(box.height / 8) + 2, back = turn.back
        // The coarse net: colour, distance to the crest, light on the slope, share of mown grass, water, blades of grass
        const S = 8, net = new Float32Array(cols * rows * S), field = k.field.map(tint), wild = k.wild.map(tint), patch = k.patches.map(tint), isSea = l === 'shore', around = look(l).around, bright = tint(0xF0F5FA), blue = tint(0x6389C6)
        const heap = (x: number, y: number) => noise(x * 0.36 + 820, y * 0.36 + 820) + noise(x * 0.85 + 850, y * 0.85 + 850) * 0.3, [sx, sy] = back.direction(-0.3, 0.3)
        for (let j = 0, o = 0; j < rows; j++) for (let i = 0; i < cols; i++, o += S) {
            const x = left + i * 8, y = top - j * 8, a = x / 32, b = -y / 16, [gx, gy] = back.point((a + b) / 2, (b - a) / 2), [d, wx, wy] = edge(l, gx, gy), out = turn.direction(wx, wy), wet = water(l, gx, gy, d)
            const t = smooth(0.28, 0.74, noise(gx * 0.13 + 220, gy * 0.13 + 220) * 0.65 + noise(gx * 0.31 + 270, gy * 0.31 + 270) * 0.35)
            const inside = Math.max(Math.abs(gx - 16), Math.abs(gy - 16)) + (noise(gx * 0.9 + 11, gy * 0.9 + 11) - 0.5) * 0.5, mown = 1 - smooth(12.9, 13.5, inside)
            let n = times(blend(field[0]!, field[1]!, t), (1 + (noise(gx * 0.8 + 30, gy * 0.8 + 30) - 0.5) * 0.1) * (0.95 + 0.09 * mown) * (1.05 - 0.1 * smooth(-700, 800, x - (y + 512) * 0.6)))
            const one = smooth(0.5, 0.74, noise(gx * 0.4 + 530, gy * 0.4 + 530)), two = smooth(0.54, 0.78, noise(gx * 0.5 + 630, gy * 0.5 + 630))
            // On the shore grass keeps away from the water
            const green = one * (isSea ? 0.75 * smooth(-0.9, -2.2, wet) : 0.62)
            let e = times(blend(blend(blend(wild[0]!, wild[1]!, noise(gx * 0.24 + 170, gy * 0.24 + 170)), patch[0]!, green), patch[1]!, two * 0.5), 1 + (noise(gx * 1.6 + 30, gy * 1.6 + 30) - 0.5) * 0.08)
            if (l === 'fells') {
                // Drifts: one side in blue shadow, the other in the light
                const tilt = heap(gx + sx, gy + sy) - heap(gx - sx, gy - sy)
                e = blend(e, tilt < 0 ? bright : blue, Math.min(0.82, Math.abs(tilt) * 2)); n = times(n, 1 - tilt * 0.1)
            }
            const outside = isSea ? smooth(-1.3, 0.5, d + (noise(gx * 0.7 + 730, gy * 0.7 + 730) - 0.5) * 2.2) : smooth(0.35, 1.3, d)
            n = blend(n, e, outside)
            if (!isSea || turn.n !== 0) n = blend(n, around, smooth(0.78, 1, Math.max(Math.abs(x) / 1500, Math.abs(y + 510) / 910)))
            net[o] = n[0]; net[o + 1] = n[1]; net[o + 2] = n[2]; net[o + 3] = d; net[o + 4] = out[0] * -0.5 + out[1] * 0.866; net[o + 5] = mown; net[o + 6] = wet
            net[o + 7] = k.lawn + (k.blades + (isSea ? green * 0.1 : 0) - k.lawn) * outside - k.lawn * 0.35 * mown
        }
        const shallow = tint(k.shallow), middle = tint(k.middle), deep = tint(k.deep), cross = new Float32Array(4096), sea = new Float32Array(4096), shore = new Float32Array(2048)
        for (let i = 0; i < 1024; i++) {
            const d = i / 1024 * 5 - 2, w = i / 1024 * 10 - 2, q = i * 4
            cross[q] = 1 + k.bank * (0.1 * bump(-0.55, 0.35, d) - 0.4 * bump(0.55, 1.5, d)); cross[q + 1] = k.bare * bump(0.1, 1.15, d); cross[q + 2] = (bump(0.1, 1.1, d) * 0.27 - bump(-1.1, 0.05, d) * 0.15) * k.bank
            // Across the edge of the water, from 2 squares before it to 8 within: its colour and how much it hides; wet ground and foam
            const c = blend(blend(shallow, middle, smooth(0, k.depth * 0.45, w)), deep, smooth(k.depth * 0.3, k.depth, w))
            sea[q] = c[0]; sea[q + 1] = c[1]; sea[q + 2] = c[2]; sea[q + 3] = smooth(-0.04, k.clear, w) * 0.45 + smooth(-0.04, 0.1, w) * 0.55
            shore[i * 2] = 1 - k.wet * smooth(-k.wetWide, -k.wetWide * 0.25, w); shore[i * 2 + 1] = k.lines.reduce((m, n) => Math.max(m, n[2] * smooth(n[1], 0, Math.abs(w - n[0]))), 0)
        }
        const { grass, waves } = textures(scale), soil = tint(k.soil), foam = tint(k.foam), px = 1 / scale, line = new Float32Array(cols * S)
        const columns = l !== 'cliffs' ? [] : Array.from({ length: w }, (_, i): Column => {
            const x = left + (i + 0.5) * px, slope = brink(x + 7) - brink(x - 7)
            return { brink: brink(x), deep: depth(x), face: 0.93 - limit(slope * 0.016, -0.26, 0.26), bend: 3 + noise(x / 260 + 20, 5.5) * 2.4 + noise(x / 70 + 50, 6.5) * 0.5, fall: smooth(30, 22, Math.abs(x - fallAt)), lip: 8 + noise(x / 5 + 300, 2.5) * 9, mist: (x - fallAt) / 78 }
        })
        /** Below the brink: the wall, then the sea at its foot. */
        const below = (q: Column, x: number, y: number, wave: number, near: F3[]): number => {
            const down = q.brink - y
            let c: F3
            if (down < q.deep) c = wall(q, x, down)
            else {
                let at = (down - q.deep) / 42
                for (const p of near) { const a = (x - p[0]) / 45, b = (y - p[1]) / 22.6; if (Math.abs(a) < 4) at = Math.min(at, Math.sqrt(a * a + b * b) - p[2]) }
                const n = limit((at + wave * 0.12 + 2) * 102.4, 0, 1023) | 0, top = Math.max(0, wave - 0.35), add = top * top * k.waves * 2.2, m = 1 + wave * k.waves
                c = blend(blend(seabed, [sea[n * 4]! * m + add, sea[n * 4 + 1]! * m + add, sea[n * 4 + 2]! * m + add], sea[n * 4 + 3]!), foam, Math.min(1, shore[n * 2 + 1]! * (0.85 + wave * 0.5)))
            }
            // Spray where the stream meets the sea
            const b = (down - q.deep - 4) / 40, mist = q.mist * q.mist + b * b
            if (mist < 1) c = blend(c, [0.96, 0.99, 1], (1 - mist) * 0.8)
            return packed(c[0], c[1], c[2], isNight)
        }
        strips(c, w, h, (j, to, at) => {
            const y = top - (j + 0.5) * px, v = (top - y) / 8, r = Math.trunc(v), fv = v - r, b = -y / 16, row = (j & 511) * 512, other = ((j * 3 >> 2) + 211 & 511) * 512, first = r * cols * S
            for (let i = 0; i < line.length; i++) { const p = net[first + i]!; line[i] = p + (net[first + line.length + i]! - p) * fv }
            const near = columns.length === 0 ? [] : pillars.filter(p => Math.abs((y - p[1]) / 22.6) < 4)
            for (let i = 0; i < w; i++) {
                const ripple = waves[row + (i & 511)]!, second = waves[other + ((i * 5 >> 3) + 97 & 511)]!
                if (columns.length !== 0 && y < columns[i]!.brink) { to[at + i] = below(columns[i]!, left + (i + 0.5) * px, y, (ripple + second) * 0.5, near); continue }
                const u = (i + 0.5) * px / 8, n = u | 0, t = u - n, p = n * S, q = p + S, blade = grass[row + (i & 511)]!, wet = line[p + 6]! + (line[q + 6]! - line[p + 6]!) * t
                // Two nets of waves of different width, so that none is seen to repeat
                const wave = wet > -2 ? (ripple + second) * 0.5 : ripple * 0.5, w0 = limit((wet + wave * 0.1 + blade * 0.03 + 2) * 102.4, 0, 1023) | 0, w4 = w0 * 4, top = wave > 0.35 ? (wave - 0.35) * (wave - 0.35) * k.waves * 2.2 : 0, m = 1 + wave * k.waves
                // Far out there is only water
                if (wet > 2.3) { to[at + i] = packed(sea[w4]! * m + top, sea[w4 + 1]! * m + top, sea[w4 + 2]! * m + top, isNight); continue }
                const d = line[p + 3]! + (line[q + 3]! - line[p + 3]!) * t, mown = line[p + 5]! + (line[q + 5]! - line[p + 5]!) * t, s = limit((d + blade * 0.13 + 2) * 204.8, 0, 1023) << 2, bare = cross[s + 1]!
                let light = 1 + blade * (line[p + 7]! + (line[q + 7]! - line[p + 7]!) * t) + wave * k.ripples * limit(d + 1, 0, 1)
                if (mown > 0) { const a = (left + (i + 0.5) * px) / 32; light += 0.027 * mown * stripes[(a + b) * 64 & 255]! * stripes[(b - a) * 64 & 255]! }
                light = light * cross[s]! + cross[s + 2]! * (line[p + 4]! + (line[q + 4]! - line[p + 4]!) * t)
                let red = line[p]! + (line[q]! - line[p]!) * t, green = line[p + 1]! + (line[q + 1]! - line[p + 1]!) * t, blue = line[p + 2]! + (line[q + 2]! - line[p + 2]!) * t
                red = (red + (soil[0] - red) * bare) * light; green = (green + (soil[1] - green) * bare) * light; blue = (blue + (soil[2] - blue) * bare) * light
                if (wet > -1.9) {
                    const damp = shore[w0 * 2]!, hides = sea[w4 + 3]!, white = Math.min(1, shore[w0 * 2 + 1]! * (0.85 + wave * 0.5))
                    red *= damp; green *= damp; blue *= damp
                    red += (sea[w4]! * m + top - red) * hides; green += (sea[w4 + 1]! * m + top - green) * hides; blue += (sea[w4 + 2]! * m + top - blue) * hides
                    red += (foam[0] - red) * white; green += (foam[1] - green) * white; blue += (foam[2] - blue) * white
                }
                to[at + i] = packed(red, green, blue, isNight)
            }
        })
    },
    /** Cracks in the frozen ponds: from one place a few crooked lines outwards, each with a branch. */
    cracks(view = new Turn()): [Point[], number][] {
        const d = new Dice(977), out: [Point[], number][] = [], any = (a: number, b: number) => a + (b - a) * d.below(1000) / 1000
        const run = (x: number, y: number, turn: number, long: number, wide: number): void => {
            const line = [view.screen(x, y)]
            for (let k = 0; k < 5; k++) { turn += any(-0.5, 0.5); x += Math.cos(turn) * long / 5; y += Math.sin(turn) * long / 5; line.push(view.screen(x, y)); if (k === 2 && wide > 1.5) run(x, y, turn + (d.below(2) === 0 ? 0.9 : -0.9), long * 0.4, wide * 0.6) }
            out.push([line, wide])
        }
        for (const p of frozen) { const x = p[0] + any(-0.4, 0.4), y = p[1] + any(-0.4, 0.4), first = any(0, 6.2), n = p[2] > 2 ? 5 : 3; for (let k = 0; k < n; k++) { const way = first + k * 6.28 / n + any(-0.3, 0.3); run(x, y, way, p[2] * any(0.5, 0.78), 2.2) } }
        return out
    },
    /** Where stones lie along the bank, the furthest first. */
    stones(l: Wild, view = new Turn()): Stone[] {
        const isCalm = l === 'cliffs' || l === 'fells'
        return along(new Dice({ shore: 131, moor: 177, cliffs: 211, fells: 263 }[l]), 30, view, (x, y) => edge(l, x, y)[0], d => isCalm ? 0.85 + d.below(40) / 100 : d.below(4) === 0 ? 1.15 : 0.55 + d.below(35) / 100, d => isCalm ? 0.13 + d.below(26) / 100 : closeBy(d))
    },
}

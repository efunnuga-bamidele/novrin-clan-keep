import { Dice } from "./Dice.ts"

/** The app's sounds, worked out from sine waves and noise. Nothing recorded. */
const names = ["tap", "no", "build", "done", "coin", "train", "land", "shot", "stone", "thud", "fall", "help", "horn", "star", "win", "lose"] as const
export type Sound = typeof names[number]

const rate = 44_100
/** So many samples lie between two places where the work may rest. */
const piece = 256
const { sin, exp, min, max, sqrt, PI } = Math

type Shape = (t: number) => number
type Part = { from: number, count: number, f: Shape }

/** What sounds together, in the order in which it is worked out: all noise comes from the same dice. */
function parts(s: Sound): Part[] {
    const out: Part[] = [], dice = new Dice(42)
    const add = (at: number, seconds: number, f: Shape) => { out.push({ from: Math.trunc(at * rate), count: Math.trunc(seconds * rate), f }) }
    const wood = (at: number, pitch: number, loud: number) =>
        add(at, 0.12, t => loud * min(1, t * 1800) * (sin(2 * PI * pitch * t) * exp(-t * 55) + 0.5 * sin(2 * PI * pitch * 2.6 * t) * exp(-t * 110)))
    const bell = (at: number, pitch: number, loud: number, long: number) =>
        add(at, long, t => loud * min(1, t * 300) * exp(-t * 5 / long) * (sin(2 * PI * pitch * t) + 0.25 * exp(-t * 8) * sin(2 * PI * pitch * 2.76 * t)))
    /** Noise through a soft filter: earth, wind, falling stones. */
    const rush = (at: number, seconds: number, loud: number, soft: number, shape: Shape) => {
        let low = 0, lower = 0
        add(at, seconds, t => {
            low += soft * (dice.below(20_001) / 10_000 - 1 - low)
            lower += soft * (low - lower)
            return loud * lower * shape(t) / sqrt(soft)
        })
    }
    /** A reed horn. */
    const horn = (at: number, pitch: number, loud: number, long: number) => add(at, long, t => {
        const swell = min(1, t * 9) * min(1, (long - t) * 6), p = 2 * PI * pitch * t
        return loud * swell * (sin(p) + 0.45 * sin(2 * p) + 0.22 * sin(3 * p) + 0.08 * sin(4 * p)) / 1.7
    })
    switch (s) {
        case "tap": wood(0, 620, 0.22); break
        case "no": wood(0, 210, 0.3); wood(0.09, 180, 0.24); break
        case "build": wood(0, 330, 0.34); wood(0.13, 350, 0.3); wood(0.26, 440, 0.34); break
        case "done": bell(0, 659.26, 0.16, 0.6); bell(0.12, 987.77, 0.13, 0.8); break
        case "coin": bell(0, 1318.5, 0.1, 0.25); bell(0.06, 1760, 0.09, 0.3); break
        case "train": wood(0, 480, 0.24); wood(0.07, 560, 0.2); break
        case "land": rush(0, 0.16, 0.5, 0.12, t => min(1, t * 200) * exp(-t * 26)); wood(0.01, 260, 0.14); break
        case "shot": rush(0, 0.12, 0.35, 0.5, t => min(1, t * 400) * exp(-t * 45)); wood(0, 720, 0.08); break
        case "stone": add(0, 0.3, t => 0.3 * min(1, t * 200) * sin(2 * PI * (95 - 80 * t) * t) * exp(-t * 14)); break
        case "thud": wood(0, 150, 0.2); break
        case "fall": rush(0, 0.7, 0.8, 0.07, t => min(1, t * 60) * exp(-t * 6)); wood(0.03, 120, 0.3); wood(0.16, 170, 0.18); wood(0.27, 140, 0.14); break
        case "help": [523.25, 659.26, 783.99].forEach((p, n) => bell(n * 0.05, p, 0.1, 0.9)); break
        case "horn": horn(0, 196, 0.2, 0.5); horn(0.48, 261.63, 0.22, 0.9); break
        case "star": bell(0, 783.99, 0.15, 0.9); bell(0.08, 1174.66, 0.12, 1); break
        case "win": horn(0, 261.63, 0.16, 0.35); horn(0.32, 329.63, 0.16, 0.35); horn(0.64, 392, 0.18, 1); bell(0.7, 1046.5, 0.1, 1.4); break
        case "lose": horn(0, 220, 0.16, 0.5); horn(0.45, 174.61, 0.16, 1); break
    }
    return out
}
/** Works a sound out bit by bit. Between two bits whoever asks may do something else. */
function* making(s: Sound): Generator<void, Float32Array<ArrayBuffer>> {
    const all = parts(s), sum = new Float64Array(max(...all.map(p => p.from + p.count)))
    for (const { from, count, f } of all) for (let i = 0; i < count; i++) {
        // The last hundredth of a second fades to nothing
        sum[from + i] += f(i / rate) * min(1, (count - i) / 441)
        if (i % piece === piece - 1) yield
    }
    const out = new Float32Array(sum.length)
    for (let i = 0; i < out.length; i++) { out[i] = max(-1, min(1, sum[i])); if (i % 4096 === 4095) yield }
    return out
}
export const Sound = {
    allCases: names as readonly Sound[],
    rate,
    making,
    /** All samples at once, between -1 and 1. */
    wave(s: Sound): Float32Array<ArrayBuffer> { for (const m = making(s);;) { const r = m.next(); if (r.done) return r.value } },
}

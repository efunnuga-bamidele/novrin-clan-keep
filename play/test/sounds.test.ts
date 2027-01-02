import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { test } from "node:test"
import { Settings } from "../src/core/Settings.ts"
import { Sound } from "../src/core/Sounds.ts"
import { Player, type Around } from "../src/ui/Player.ts"

const book = JSON.parse(readFileSync(new URL("golden/saved.json", import.meta.url), "utf8"))

test("every sound has the samples of the Mac", () => {
    assert.deepEqual(Object.keys(book.sounds).sort(), [...Sound.allCases].sort())
    for (const s of Sound.allCases) {
        const w = Sound.wave(s), { count, sums } = book.sounds[s]
        assert.equal(w.length, count, s)
        assert.equal(sums.length, Math.ceil(count / 1024), s)
        // Sums of 1024 samples, each times 1 to 7. With Node v26.15.1 on the Mac every sample is equal to the last bit;
        // another machine's sine may differ there: 1e-6 in a block is a thirtieth of one step of 16 bits
        sums.forEach((sum: number, n: number) => {
            let mine = 0
            for (let i = n * 1024; i < Math.min(count, n * 1024 + 1024); i++) mine += w[i] * (i % 7 + 1)
            assert.ok(Math.abs(mine - sum) < 1e-6, `${s}, block ${n}: ${mine} instead of ${sum}`)
        })
        assert.ok(w.every(x => Math.abs(x) <= 1), s)
    }
})

/** A sound device that notes what would be heard. Time goes on by itself a little with every look at the clock. */
function device(state = "suspended", tick = 0.5) {
    const heard: string[] = [], sizes = new Map(Sound.allCases.map(s => [book.sounds[s].count, s]))
    let time = 0, since = 0
    const d = {
        heard, opened: 0, longest: 0, playing: 0, mostPlaying: 0, resumeTakes: 0, pass: (ms: number) => { time += ms },
        around: {
            now: () => { time += tick; d.longest = Math.max(d.longest, time - since); return time },
            sleep: async (ms: number) => { await new Promise(r => setImmediate(r)); time += ms; since = time },
            open: () => {
                d.opened++
                const c = {
                    state, destination: {},
                    resume: async () => { time += d.resumeTakes; c.state = "running" }, suspend: async () => { c.state = "suspended" },
                    createBuffer: (_: number, length: number, rate: number) => ({ length, rate, copyToChannel: (w: Float32Array) => assert.equal(w.length, length) }),
                    createGain: () => ({ gain: { value: 1 }, connect: (x: unknown) => x, disconnect() {} }),
                    createBufferSource: () => {
                        const v = {
                            buffer: undefined as any, onended: undefined as any, connect: (g: any) => { v.loud = g; return g }, loud: undefined as any,
                            start: () => { heard.push(`${sizes.get(v.buffer.length)} ${v.loud.gain.value}`); d.mostPlaying = Math.max(d.mostPlaying, ++d.playing) },
                            stop: () => { heard.push("stop"); d.playing--; v.onended() },
                        }
                        return v
                    },
                }
                return c as unknown as AudioContext
            },
        } satisfies Around,
    }
    return d
}
const settle = async () => { for (let n = 0; n < 2000; n++) await new Promise(r => setImmediate(r)) }
const loud = new Settings()

test("nothing is opened before the first touch, nor when the sound is off", async () => {
    const d = device(), p = new Player(true, d.around), off = new Settings(), low = new Settings()
    off.hasSound = false; low.volume = 0
    p.play("thud", loud); p.touched(); p.play("thud", off); p.play("thud", low)
    await settle()
    assert.equal(d.opened, 0)
    p.play("thud", loud); await settle()
    assert.deepEqual(d.heard, ["thud 0.5"])
    const t = new Player(false, d.around)
    t.touched(); t.play("win", loud); t.play("no", off)
    assert.deepEqual([t.asked, d.opened], [["win"], 1])
})
test("in the background it is silent", async () => {
    const d = device(), p = new Player(true, d.around)
    p.touched(); p.play("thud", loud); await settle()
    p.front(false); p.play("no", loud); await settle()
    assert.deepEqual(d.heard, ["thud 0.5", "stop"])
    // Asked for in front, ready in the background
    p.front(true); p.play("no", loud); p.front(false); await settle()
    assert.deepEqual(d.heard, ["thud 0.5", "stop"])
    p.front(true); p.play("no", loud); await settle()
    assert.deepEqual(d.heard, ["thud 0.5", "stop", "no 0.5"])
})
test("each sound is heard once at a time", async () => {
    const d = device("running"), p = new Player(true, d.around)
    p.touched()
    for (let n = 0; n < 5; n++) { p.play("thud", loud); p.play("no", loud); await settle() }
    assert.equal(d.mostPlaying, 2)
    assert.equal(d.heard.filter(h => h !== "stop").length, 10)
})
test("what is late is not heard", async () => {
    const d = device(), p = new Player(true, d.around)
    d.resumeTakes = 300
    p.touched(); p.play("thud", loud); await settle()
    assert.deepEqual(d.heard, [])
    p.play("thud", loud); await settle()
    assert.deepEqual(d.heard, ["thud 0.5"])
})
test("sounds are made in pieces shorter than 8 ms", async () => {
    const d = device("running", 0.5), p = new Player(true, d.around)
    await p.prepare(loud)
    assert.equal(d.opened, 0)
    assert.ok(d.longest > 1 && d.longest <= 8, `${d.longest}`)
    // And no step between two looks at the clock is long on a real clock
    const steps: number[] = []
    for (const s of ["fall", "win"] as const) for (const m = Sound.making(s);;) { const t = performance.now(), r = m.next(); steps.push(performance.now() - t); if (r.done) break }
    assert.ok(steps.length > 300 && steps.sort((a, b) => a - b)[Math.floor(steps.length * 0.99)] < 2)
})

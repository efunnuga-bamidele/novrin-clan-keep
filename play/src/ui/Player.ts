import type { Settings } from "../core/Settings.ts"
import { Sound } from "../core/Sounds.ts"

/** What the player needs of its surroundings; tests put their own in its place. */
export interface Around {
    /** Milliseconds. */
    now(): number
    sleep(ms: number): Promise<void>
    open(): AudioContext
}
const page: Around = { now: () => performance.now(), sleep: ms => new Promise(done => setTimeout(done, ms)), open: () => new AudioContext() }

/** Plays the sounds. Nothing is worked out and no sound device is opened before the first one, and the page is never held up. */
export class Player {
    /** A sound that comes later than this many milliseconds does not belong to what is seen any more. */
    static readonly latest = 200
    /** Milliseconds of work in one go; the page must never stand still for more than 8. */
    static readonly most = 4
    /** Off in tests, demos and pictures: they never make a sound. */
    readonly isReal: boolean
    /** What would have been heard, for tests. */
    readonly asked: Sound[] = []
    private readonly around: Around
    private context: AudioContext | undefined
    private isTouched = false
    private isInFront = true
    private isPreparing = false
    private readonly made = new Map<Sound, Promise<Float32Array<ArrayBuffer>>>()
    private readonly buffers = new Map<Sound, AudioBuffer>()
    /** Each sound is heard once at a time, as on the Mac: when it comes again, it begins anew. */
    private readonly voices = new Map<Sound, AudioBufferSourceNode>()
    constructor(isReal: boolean, around: Around = page) { this.isReal = isReal; this.around = around }

    /** The player touched the page or pressed a key. Browsers allow no sound before. */
    touched(): void { this.isTouched = true }
    /** In the background nothing is heard. */
    front(isInFront: boolean): void {
        this.isInFront = isInFront
        if (isInFront) return
        for (const v of this.voices.values()) v.stop()
        this.voices.clear()
        this.context?.suspend().catch(() => {})
    }
    play(s: Sound, settings: Settings): void {
        if (!settings.hasSound || settings.volume <= 0) return
        if (!this.isReal) { this.asked.push(s); return }
        if (!this.isTouched || !this.isInFront) return
        // Without a sound device the game goes on in silence
        void this.start(s, settings.volume).catch(() => {})
    }
    /** Makes the sounds before they are needed, one by one, when nothing else is to be done. */
    async prepare(settings: Settings): Promise<void> {
        if (!this.isReal || !settings.hasSound || settings.volume <= 0 || this.isPreparing) return
        this.isPreparing = true
        for (const s of Sound.allCases) { await this.around.sleep(100); await this.make(s) }
    }

    private async start(s: Sound, volume: number): Promise<void> {
        const asked = this.around.now(), c = this.context ??= this.around.open()
        // A device that sleeps would keep the sounds and play them all at once when it wakes
        if (c.state !== "running") await c.resume()
        let b = this.buffers.get(s)
        if (!b) {
            const wave = await this.make(s)
            b = c.createBuffer(1, wave.length, Sound.rate)
            b.copyToChannel(wave, 0)
            this.buffers.set(s, b)
        }
        if (!this.isInFront || this.around.now() - asked > Player.latest) return
        this.voices.get(s)?.stop()
        const voice = c.createBufferSource(), loud = c.createGain()
        voice.buffer = b
        loud.gain.value = volume
        voice.connect(loud).connect(c.destination)
        voice.onended = () => { loud.disconnect(); if (this.voices.get(s) === voice) this.voices.delete(s) }
        this.voices.set(s, voice)
        voice.start()
    }
    private make(s: Sound): Promise<Float32Array<ArrayBuffer>> {
        let p = this.made.get(s)
        if (!p) { p = this.work(s); this.made.set(s, p) }
        return p
    }
    private async work(s: Sound): Promise<Float32Array<ArrayBuffer>> {
        const m = Sound.making(s)
        for (;;) {
            await this.around.sleep(0)
            const end = this.around.now() + Player.most
            do { const r = m.next(); if (r.done) return r.value } while (this.around.now() < end)
        }
    }
}

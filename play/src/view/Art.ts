// The pictures that `KeepArt` rendered (`Art.swift`, and the names of `BuildingArt.swift` and `TroopArt.swift`). Names and sizes are known at once; the sheets are opened when first needed.
import { ImageSource, Rectangle, Texture } from 'pixi.js'
import { bytesOf, cutOf, shrinkFor, type Box, type Shrink } from './Cut.ts'
import { Kitchen, type Order } from './Kitchen.ts'
import type { ArtIndex, Land, Sprite } from './types.ts'

/** Each has its own list `<set>.json` and its own sheets. */
export const artSets = ['defences', 'economy', 'modern', 'troops', 'machines', 'riders', 'lands', 'effects', 'weapons', 'people', 'food', 'industry', 'trade', 'crowd', 'ways', 'traffic', 'folk', 'goods'] as const
export type { Box } from './Cut.ts'
/**
 * A sprite with `texture` stands at `box`. In the evening a second one with `glow.texture` and blend mode `add` stands over it at `glow.box`.
 * An anchor of (-box.x / box.width, -box.y / box.height) puts the zero point on the sprite's place.
 */
export interface Picture { texture: Texture; box: Box; glow?: { texture: Texture; box: Box } }

/** Walls and roofs get better every second level. */
export const tier = (level: number): number => Math.min(3, Math.max(0, Math.trunc((level - 1) / 2)))
export type Pose = 'stand' | 'step' | 'strike'
/** `frame`: of 8 steps or of the 5 moments of a blow. */
export const moment = (pose: Pose, frame = 0): string => pose === 'stand' ? 'stand' : `${pose === 'step' ? 'walk' : 'strike'}${frame}`
/** The moment of a blow, `since` steps after the last one: the hit right away, and the wind-up (0, 1) before the next. Null: no blow. */
export function strikeFrame(since: number, beat: number): number | null {
    if (since >= beat - 4 && since < beat) return since < beat - 2 ? 0 : 1
    const after = Math.max(1, Math.min(6, beat - 4))
    return since >= 0 && since < after ? 2 + Math.trunc(since * 3 / after) : null
}

/** Milliseconds for bringing in pictures and planting, by how long frames take. */
export const share = (seconds: number): number => seconds > 0.05 ? seconds * 400 : 3
/** The names, without any picture. */
export class ArtNames {
    readonly #home = new Map<string, { index: ArtIndex; sprite: Sprite }>()
    constructor(indexes: Record<string, ArtIndex>) { for (const index of Object.values(indexes)) for (const [n, sprite] of Object.entries(index.sprites)) this.#home.set(n, { index, sprite }) }
    find(name: string): { index: ArtIndex; sprite: Sprite } | undefined { return this.#home.get(name) }
    has(name: string): boolean { return this.#home.has(name) }
    building(kind: string, level: number, isFoe = false): string | null { return this.#named(`${kind}${tier(level)}`, isFoe) }
    /** `mask`: which neighbours are walls too, as `Turn.beside`. */
    wall(level: number, mask: number, isLive = false): string | null { return (isLive ? this.#named(`fence${tier(level)}.${mask}`, false) : null) ?? this.#named(`wall${tier(level)}.${mask}`, false) }
    /** `isAlong`: it runs along x. */
    bridge(tier: number, isRail: boolean, isAlong: boolean): string | null { return this.#named(`${isRail ? 'railbridge' : `bridge${tier}`}.${isAlong ? 'x' : 'y'}`, false) }
    /** `isAway`: seen from behind. */
    troop(troop: string, pose: Pose, frame: number, isAway: boolean, isFoe: boolean): string | null { const n = `${troop}-${isAway ? 'back' : 'front'}-${moment(pose, frame)}${isFoe ? '-foe' : ''}`; return this.has(n) ? n : null }
    help(help: string): string | null { return this.#named(`help.${help}`, false) }
    /** What is left until everybody rebuilds it. */
    rubble(size: number): string | null { return this.#named(`rubble${size}`, false) }
    /** Boards and poles round a building that is being raised. */
    scaffold(size: number): string | null { return this.#named(`scaffold${size}`, false) }
    /** How large the picture is; known without opening a sheet. */
    box(name: string): Box | null { const s = this.find(name); return s ? boxOf(s.sprite, 1 / s.index.scale) : null }
    /** What the sprite's grass and plot are, for other lands. */
    marks(name: string): Sprite | undefined { const t = this.find(name)?.index.turfs; return t?.[name] ?? t?.[name.replace('.foe', '')] }
    #named(n: string, isFoe: boolean): string | null { return (isFoe ? [`${n}.foe`, n] : [n]).find(m => this.has(m)) ?? null }
}
const boxOf = (s: Sprite, k: number): Box => ({ x: -s.ax * k, y: -(s.h - s.ay) * k, width: s.w * k, height: s.h * k })

/** Makes pictures away from the main thread; give it the built `kitchen.worker.ts`. */
export function workerKitchen(worker: Worker): Pick<Kitchen, 'make'> {
    const waiting = new Map<number, (image: ImageBitmap | null) => void>()
    let n = 0
    worker.onmessage = (e: MessageEvent<[number, ImageBitmap | null]>) => { waiting.get(e.data[0])?.(e.data[1]); waiting.delete(e.data[0]) }
    return { make: order => new Promise((done, fail) => { waiting.set(++n, image => image ? done(image) : fail(new Error(order.sheet))); worker.postMessage([n, order]) }) }
}

/** What is seen together is sharpened together: a figure with all moments of its walk and blow. */
export const figureOf = (name: string): string => name.replace(/-(stand|walk\d|strike\d)(?=-foe$|$)/, '')

/** Brings an image into graphics memory right now. */
export type Upload = (s: ImageSource) => void
/** One picture, cut out of its sheet. Its texture stays the same while what it shows gets sharper or is given back. */
interface Cut {
    readonly name: string; readonly figure: string; readonly sprite: Sprite; readonly order: Omit<Order, 'shrink'>; readonly isLight: boolean
    readonly texture: Texture
    shrink: Shrink | null
    /** What is being made now. */
    making: Shrink | null
    ready: Promise<void>; round: number; seen: number; bytes: number
}

/**
 * Every picture has a texture of its own rather than a place on a shared page: what nobody shows is given back to the last byte, each can be as sharp as it is seen, nothing bleeds,
 * and bringing one in takes well under a millisecond. The renderer draws 16 textures in one go.
 */
export class Art extends ArtNames {
    /** Graphics memory for pictures. What the last `hold` named is never given back; only how sharp it is depends on this. */
    static readonly bound = 384e6
    bound: number
    /** The field's view sets it, and calls `pour` for every frame. Without it images are brought in when they are first drawn. */
    upload: Upload | null = null
    /** Images wait for the next frame. */
    onWaiting = (): void => {}
    /** The least recently used first. */
    readonly #cuts = new Map<string, Cut>()
    readonly #of = new WeakMap<Texture, Cut>()
    readonly #arrived: { put: () => void; bytes: number }[] = []
    #round = 0
    #held = new Set<string>()
    #shrink: Shrink = 2
    #look = 0
    #making = 0
    #epoch = 0
    readonly #folder: string
    readonly #kitchen: Pick<Kitchen, 'make'>
    constructor(indexes: Record<string, ArtIndex>, folder: string, kitchen: Pick<Kitchen, 'make'> = new Kitchen(), bound = Art.bound) { super(indexes); this.#folder = folder; this.#kitchen = kitchen; this.bound = bound }
    /** Reads the lists beside the sheets in `folder` (an address that ends with `/`). */
    static async load(folder: string, kitchen?: Pick<Kitchen, 'make'>): Promise<Art> {
        const lists = await Promise.all(artSets.map(async s => [s, await (await fetch(`${folder}${s}.json`)).json() as ArtIndex] as const))
        return new Art(Object.fromEntries(lists), folder, kitchen)
    }
    /** Bytes of graphics memory in use. */
    get bytes(): number { let n = 0; for (const c of this.#cuts.values()) n += c.bytes; return n }
    /** Nothing is being made or sharpened. */
    get isSettled(): boolean { return this.#making === 0 }

    /** Call it when the scene changes, with every picture that it shows: these stay, others are given back. Textures of others must not be used any more. */
    hold(names: Iterable<string>, land: Land = 'vale', isNight = false): void {
        this.#round++
        this.#held = new Set([...names].flatMap(n => this.#orders(n, land, isNight).map(o => o.key)))
        for (const [key, c] of this.#cuts) if (c.round !== this.#round && !this.#held.has(key) && c.shrink !== null) { this.#cuts.delete(key); this.#empty(c) }
    }
    /** Opens what these need before they are asked for. */
    async prepare(names: Iterable<string>, land: Land = 'vale', isNight = false): Promise<void> { await Promise.all([...names].map(n => this.picture(n, land, isNight))) }
    /** Null: there is no such picture. */
    async picture(name: string, land: Land = 'vale', isNight = false): Promise<Picture | null> {
        const s = this.find(name), orders = this.#orders(name, land, isNight)
        if (!s || !orders[0]) return null
        const [body, light] = orders.map(o => this.#cut(name, o)), glow = isNight ? s.index.glows[name] : undefined, k = 1 / s.index.scale
        await Promise.all([body!.ready, light?.ready])
        return { texture: body!.texture, box: boxOf(s.sprite, k), ...(glow && light ? { glow: { texture: light.texture, box: boxOf(glow, 3 * k) } } : {}) }
    }
    /** Whether its textures were given back: then it has to be asked for again. */
    isGone(p: Picture): boolean { return !this.#cuts.has(this.#keys.get(p.texture) ?? '') }
    readonly #keys = new WeakMap<Texture, string>()

    /**
     * How sharp things are seen, and the textures in sight. What is in sight gets what the screen shows; what is not needs no more than the half, and that of what was seen last goes first.
     * Everything keeps what it has until the other copy is there.
     */
    look(sharpness: number, inSight: Iterable<Texture>): void {
        const now = ++this.#look, figures = new Set<string>()
        this.#shrink = shrinkFor(sharpness)
        for (const t of inSight) { const c = this.#of.get(t); if (c) figures.add(c.figure) }
        const all = [...this.#cuts.values()].filter(c => !c.isLight), base: Shrink = this.#shrink === 4 ? 4 : 2
        for (const c of all) if (figures.has(c.figure)) c.seen = now
        let bytes = 0
        for (const c of this.#cuts.values()) bytes += c.isLight ? c.bytes : bytesOf(c.sprite, base)
        // Seen last first; the sharp ones of things just out of sight stay a while, so that going back and forth makes nothing anew
        for (const c of all.sort((a, b) => b.seen - a.seen)) {
            const more = bytesOf(c.sprite, 1) - bytesOf(c.sprite, base), isSharp = this.#shrink === 1 && c.seen > 0 && now - c.seen < 20 && bytes + more <= this.bound
            if (isSharp) bytes += more
            const to: Shrink = isSharp ? 1 : base
            if (c.making === null && c.shrink !== null && c.shrink !== to) this.#make(c, to).catch(() => {})
        }
    }
    /** Brings waiting images into graphics memory, as many as a frame can take. */
    /** `most`: bytes for this frame, though one picture always comes. Without a graphics card bringing one in only looks quick: the work is done afterwards, and piles up until nothing moves. */
    pour(ms = 3, most = Infinity): void {
        const t = performance.now(), before = this.#arrived.length
        for (let sum = 0; this.#arrived.length > 0 && performance.now() - t < ms;) {
            sum += this.#arrived[0]!.bytes
            if (sum > most && this.#arrived.length < before) break
            this.#arrived.shift()!.put()
        }
        if (before > 0) { this.#poured += before - this.#arrived.length; this.#pouring += performance.now() - t }
        if (this.#arrived.length > 0) this.onWaiting()
    }
    #poured = 0; #pouring = 0
    /** For tests: where pictures wait, and how long bringing one in takes. */
    get progress(): string { return `${this.#making - this.#arrived.length} being made, ${this.#arrived.length} waiting for memory, ${this.#poured} brought in at ${(this.#pouring / Math.max(1, this.#poured)).toFixed(1)} ms each` }
    /** The graphics memory was lost: nothing shows until `restock` has made everything again. */
    blank(): void { this.#epoch++; for (const c of this.#cuts.values()) this.#empty(c) }
    restock(): void { for (const c of this.#cuts.values()) { const to = c.making ?? this.#base(c); c.making = null; c.ready = this.#make(c, to); c.ready.catch(() => {}) } }

    #base(c: Pick<Cut, 'isLight'>): Shrink { return c.isLight ? 1 : this.#shrink === 4 ? 4 : 2 }
    #orders(name: string, land: Land, isNight: boolean): { key: string; sprite: Sprite; isLight: boolean; order: Omit<Order, 'shrink'> }[] {
        const s = this.find(name)
        if (!s) return []
        const { index, sprite } = s, sheet = this.#folder + index.sheets[sprite.sheet]!, mark = land === 'vale' ? undefined : this.marks(name), glow = isNight ? index.glows[name] : undefined, time = isNight ? 'night' : 'day'
        const first = { key: `${name} ${mark ? land : ''} ${time}`, sprite, isLight: false, order: { sheet, isNight, sprite, ...(mark ? { settled: { marks: this.#folder + index.sheets[mark.sheet]!, mark, land, scale: index.scale } } : {}) } }
        // Lamps do not get darker in the evening
        return glow ? [first, { key: `${name} light`, sprite: glow, isLight: true, order: { sheet: this.#folder + index.sheets[glow.sheet]!, isNight: false, sprite: glow } }] : [first]
    }
    #cut(name: string, { key, sprite, isLight, order }: { key: string; sprite: Sprite; isLight: boolean; order: Omit<Order, 'shrink'> }): Cut {
        let c = this.#cuts.get(key)
        if (!c) {
            // As large as in the sheet, whatever it shows
            const texture = new Texture({ source: Texture.EMPTY.source, orig: new Rectangle(0, 0, sprite.w, sprite.h), frame: new Rectangle(0, 0, 1, 1), dynamic: true })
            const made: Cut = { name, figure: figureOf(name), sprite, order, isLight, texture, shrink: null, making: null, ready: Promise.resolve(), round: 0, seen: 0, bytes: 0 }
            this.#of.set(texture, made); this.#keys.set(texture, key); this.#cuts.set(key, made)
            made.ready = this.#make(made, this.#base(made))
            made.ready.catch(() => { if (this.#cuts.get(key) === made) this.#cuts.delete(key) })
            c = made
        }
        c.round = this.#round
        return c
    }
    async #make(c: Cut, shrink: Shrink): Promise<void> {
        const epoch = this.#epoch, isOld = () => epoch !== this.#epoch || this.#cuts.get(this.#keys.get(c.texture)!) !== c
        c.making = shrink; this.#making++
        try {
            const image = await this.#kitchen.make({ ...c.order, shrink })
            const put = () => { if (isOld()) image.close(); else this.#put(c, shrink, image) }
            if (this.upload) await new Promise<void>((done, fail) => { this.#arrived.push({ bytes: bytesOf(c.sprite, shrink), put: () => { try { put(); done() } catch (e) { fail(e as Error) } } }); this.onWaiting() })
            else put()
        } finally { this.#making--; if (epoch === this.#epoch) c.making = null }
    }
    #put(c: Cut, shrink: Shrink, image: ImageBitmap): void {
        // With smaller copies, so that nothing flickers when the field is seen from far
        const source = new ImageSource({ resource: image, scaleMode: 'linear', autoGenerateMipmaps: true, autoGarbageCollect: false }), { frame } = cutOf(c.sprite, shrink)
        // The graphics card has it now; a second one in the page's memory would be as large again
        if (this.upload) { this.upload(source); image.close() }
        this.#show(c, source, frame)
        c.shrink = shrink; c.bytes = bytesOf(c.sprite, shrink)
    }
    #empty(c: Cut): void { this.#show(c, Texture.EMPTY.source as ImageSource, { x: 0, y: 0, width: 1, height: 1 }); c.shrink = null; c.bytes = 0 }
    #show(c: Cut, source: ImageSource, { x, y, width, height }: Box): void {
        const t = c.texture, old = t.source
        t.frame.x = x; t.frame.y = y; t.frame.width = width; t.frame.height = height
        t.source = source; t.update()
        if (old !== Texture.EMPTY.source && old !== source) { const image = old.resource as ImageBitmap | null; old.destroy(); image?.close() }
    }
}

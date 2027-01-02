// The pictures that `KeepArt` rendered (`Art.swift`, and the names of `BuildingArt.swift` and `TroopArt.swift`). Names and sizes are known at once; the sheets are opened when first needed.
import { ImageSource, Rectangle, Texture } from 'pixi.js'
import { Kitchen, type Order } from './Kitchen.ts'
import type { ArtIndex, Land, Sprite } from './types.ts'

/** Each has its own list `<set>.json` and its own sheets. */
export const artSets = ['defences', 'economy', 'modern', 'troops', 'machines', 'riders', 'lands', 'effects', 'weapons', 'people', 'food', 'industry', 'trade', 'crowd', 'ways', 'traffic', 'folk', 'goods'] as const
/** In points round the zero point of the drawing; y goes down. */
export interface Box { x: number; y: number; width: number; height: number }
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

/** One texture that fills the graphics memory: a sheet by day or in the evening, or one picture of another land. */
interface Page { source: Promise<ImageSource>; bytes: number; round: number }

export class Art extends ArtNames {
    /**
     * Graphics memory for pictures. A sheet needs up to 21 MB with its smaller copies, a large village by night about 15 sheets; a phone with 8 GB gives a page over 1 GB.
     * What the last `hold` named is never given back, so a scene that needs more gets it.
     */
    static readonly bound = 384 * 1024 * 1024
    /** The least recently used first. */
    readonly #pages = new Map<string, Page>()
    #round = 0
    #held = new Set<string>()
    readonly #folder: string
    readonly #kitchen: Pick<Kitchen, 'make'>
    readonly #bound: number
    constructor(indexes: Record<string, ArtIndex>, folder: string, kitchen: Pick<Kitchen, 'make'> = new Kitchen(), bound = Art.bound) { super(indexes); this.#folder = folder; this.#kitchen = kitchen; this.#bound = bound }
    /** Reads the lists beside the sheets in `folder` (an address that ends with `/`). */
    static async load(folder: string, kitchen?: Pick<Kitchen, 'make'>): Promise<Art> {
        const lists = await Promise.all(artSets.map(async s => [s, await (await fetch(`${folder}${s}.json`)).json() as ArtIndex] as const))
        return new Art(Object.fromEntries(lists), folder, kitchen)
    }
    /** Bytes of graphics memory in use. */
    get bytes(): number { let n = 0; for (const p of this.#pages.values()) n += p.bytes; return n }

    /** Call it when the scene changes, with every picture that it shows: these stay, others may be given back. Textures of others must not be used any more. */
    hold(names: Iterable<string>, land: Land = 'vale', isNight = false): void {
        this.#round++
        this.#held = new Set([...names].flatMap(n => this.#orders(n, land, isNight).map(o => o.key)))
        this.#trim()
    }
    /** Opens what these need before they are asked for. */
    async prepare(names: Iterable<string>, land: Land = 'vale', isNight = false): Promise<void> { await Promise.all([...names].map(n => this.picture(n, land, isNight))) }
    /** Null: there is no such picture. */
    async picture(name: string, land: Land = 'vale', isNight = false): Promise<Picture | null> {
        const s = this.find(name), orders = this.#orders(name, land, isNight)
        if (!s || !orders[0]) return null
        const [source, light] = await Promise.all(orders.map(o => this.#page(o))), settled = orders[0].order.settled !== undefined, glow = isNight ? s.index.glows[name] : undefined, k = 1 / s.index.scale
        return {
            texture: new Texture({ source: source!, frame: settled ? new Rectangle(0, 0, s.sprite.w, s.sprite.h) : new Rectangle(s.sprite.x, s.sprite.y, s.sprite.w, s.sprite.h) }), box: boxOf(s.sprite, k),
            ...(glow && light ? { glow: { texture: new Texture({ source: light, frame: new Rectangle(glow.x, glow.y, glow.w, glow.h) }), box: boxOf(glow, 3 * k) } } : {}),
        }
    }

    #orders(name: string, land: Land, isNight: boolean): { key: string; order: Order }[] {
        const s = this.find(name)
        if (!s) return []
        const { index, sprite } = s, sheet = this.#folder + index.sheets[sprite.sheet]!, mark = land === 'vale' ? undefined : this.marks(name), glow = isNight ? index.glows[name] : undefined, time = isNight ? 'night' : 'day'
        const first = mark
            ? { key: `${name} ${land} ${time}`, order: { sheet, isNight, settled: { sprite, marks: this.#folder + index.sheets[mark.sheet]!, mark, land, scale: index.scale } } }
            : { key: `${sheet} ${time}`, order: { sheet, isNight } }
        // Lamps do not get darker in the evening
        const light = glow && this.#folder + index.sheets[glow.sheet]!
        return light ? [first, { key: `${light} day`, order: { sheet: light, isNight: false } }] : [first]
    }
    #page({ key, order }: { key: string; order: Order }): Promise<ImageSource> {
        let p = this.#pages.get(key)
        if (!p) {
            const page: Page = { bytes: 0, round: 0, source: this.#kitchen.make(order).then(image => {
                // With smaller copies, so that nothing flickers when the field is seen from far
                page.bytes = Math.round(image.width * image.height * 4 * 4 / 3)
                const source = new ImageSource({ resource: image, scaleMode: 'linear', autoGenerateMipmaps: true })
                this.#trim()
                return source
            }) }
            page.source.catch(() => this.#pages.delete(key))
            p = page
        }
        p.round = this.#round
        this.#pages.delete(key); this.#pages.set(key, p)
        return p.source
    }
    #trim(): void {
        let bytes = this.bytes
        for (const [key, p] of this.#pages) {
            if (bytes <= this.#bound) return
            if (p.bytes === 0 || p.round === this.#round || this.#held.has(key)) continue
            this.#pages.delete(key); bytes -= p.bytes
            void p.source.then(s => { const image = s.resource as ImageBitmap; s.destroy(); image.close() })
        }
    }
}

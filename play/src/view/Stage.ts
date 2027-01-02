// What the moving things need of the field, and the sprites they are made of.
import { Container, Sprite, Texture } from 'pixi.js'
import { Spot, type Base } from '../core/Base.ts'
import type { Art, Picture } from './Art.ts'
import type { Land } from './types.ts'
import type { Turn } from './View.ts'

export interface Look { readonly base: Base; readonly land: Land; readonly isLight: boolean; readonly isFoe: boolean; readonly turn: Turn }
/** The field, as far as crowd and battle know it. Both containers sort their children, and stand in the space of `Iso`; they may be the same one. */
export interface Stage {
    readonly action: Container
    readonly crowd: Container
    readonly art: Art
    readonly look: Look
    onFrame(fn: (seconds: number) => void): void
    /** Shows a building or a wall again, if it was hidden. `name`: a picture of `Art`. */
    setPiece(id: string, as: { alpha?: number; tint?: number; name?: string }): void
    hidePiece(id: string): void
}
/** The ids of `setPiece`: a building by its number, a wall by its square. */
export const pieceId = { building: (id: number): string => `b${id}`, wall: (at: Spot): string => `w${Spot.key(at)}` }

/** The pictures at hand. `get` asks for those that are not, and gives null until they are there. */
export class Pictures {
    readonly #art: Pick<Art, 'picture'> & Partial<Pick<Art, 'isGone'>>
    #all = new Map<string, Picture | null>()
    #land: Land = 'vale'
    #isNight = false
    constructor(art: Pick<Art, 'picture'> & Partial<Pick<Art, 'isGone'>>) { this.#art = art }
    /** Another land or time of day: everything is asked for anew. True: it was another. */
    dress(land: Land, isNight: boolean): boolean {
        if (land === this.#land && isNight === this.#isNight) return false
        this.#land = land; this.#isNight = isNight; this.#all = new Map()
        return true
    }
    get(name: string): Picture | null {
        const p = this.#all.get(name)
        // What was given back in the meantime is asked for again
        if (p !== undefined && !(p && this.#art.isGone?.(p))) return p
        const all = this.#all
        all.set(name, null)
        // A sheet that did not open is asked for again with the next scene
        this.#art.picture(name, this.#land, this.#isNight).then(made => { all.set(name, made) }, () => undefined)
        return null
    }
    ahead(names: Iterable<string>): void { for (const n of names) this.get(n) }
    /** How many are still awaited. */
    get missing(): number { let n = 0; for (const p of this.#all.values()) if (!p) n++; return n }
}

/** A sprite that wears pictures of any sharpness. Not to be seen before its first one. */
export class Doll extends Container {
    readonly #body = new Sprite(Texture.EMPTY)
    #k = 1
    #wide = 1
    #high = 1
    #glow: Sprite | null = null
    constructor() { super(); this.visible = false; this.addChild(this.#body) }
    get texture(): Texture { return this.#body.texture }
    wear(p: Picture): void {
        this.#body.texture = p.texture
        this.#body.anchor.set(-p.box.x / p.box.width, -p.box.y / p.box.height)
        this.#k = p.box.width / p.texture.width
        if (p.glow) {
            const { texture, box } = p.glow
            if (!this.#glow) { this.#glow = new Sprite(); this.#glow.blendMode = 'add'; this.addChild(this.#glow) }
            this.#glow.texture = texture
            this.#glow.anchor.set(-box.x / box.width, -box.y / box.height)
            this.#glow.scale.set(box.width / texture.width / this.#k)
        }
        if (this.#glow) this.#glow.visible = p.glow !== undefined
        this.stretch(this.#wide, this.#high)
    }
    /** -1: mirrored. */
    stretch(wide: number, high: number): void { this.#wide = wide; this.#high = high; this.scale.set(wide * this.#k, high * this.#k) }
}
/** A plain rectangle of one colour. */
export function bar(tint: number, width: number, height: number, alpha = 1, anchorX = 0.5): Sprite {
    const s = new Sprite(Texture.WHITE)
    s.tint = tint; s.alpha = alpha; s.anchor.set(anchorX, 0.5); s.setSize(width, height)
    return s
}

// Keeps the small pictures of the pages (`ThumbStore` of `Thumbs.swift`). They are drawn in a worker (`ThumbKitchen.ts`); nothing here needs a page, so Node can test it.
import type { RGB } from '../view/Kitchen.ts'
import type { Order } from './ThumbKitchen.ts'

/** A small picture that is wanted: what it shows, how large it is, and how it is drawn. */
export interface Wish {
    readonly key: string
    /** In points, known before it is drawn, so that nothing moves when it comes. */
    readonly width: number; readonly height: number
    /** Stands there until the picture comes. Without it: what lies behind. */
    readonly ground?: RGB
    /** Asked only when it is really drawn. */
    readonly order: () => Order
}
/** What a picture is to the store; an `ImageBitmap` in the app. */
export interface Drawn { readonly width: number; readonly height: number; close(): void }
/** Gets the picture when it is there, and again when it was drawn for another sharpness. Draw it at once: the store may close it later. */
export type Tell<I> = (image: I) => void
interface Slot<I> { readonly wish: Wish; image?: I; readonly askers: Set<Tell<I>>; number: number; isBegun: boolean; isAhead: boolean }

export class ThumbStore<I extends Drawn = ImageBitmap> {
    /** So many may be with the worker: it takes those first whose sheet is open. */
    static readonly atOnce = 4
    /** At most this many pictures and bytes are kept beyond those that are on the screen just now. */
    readonly most: number
    readonly mostBytes: number
    drawn = 0
    failed = 0
    #bytes = 0
    #ratio = 2
    #running = 0
    #last = 0
    #isCalled = false
    readonly #slots = new Map<string, Slot<I>>()
    readonly #waiting = new Set<Slot<I>>()
    /** Those with a picture, the one longest unseen first. */
    readonly #order = new Map<string, Slot<I>>()
    readonly #make: (order: Order, ratio: number) => Promise<I>
    constructor(make: (order: Order, ratio: number) => Promise<I>, most = 200, mostBytes = 32_000_000) { this.#make = make; this.most = most; this.mostBytes = mostBytes }
    get bytes(): number { return this.#bytes }
    get count(): number { return this.#order.size }
    get isIdle(): boolean { return this.#running === 0 && this.#waiting.size === 0 }
    get ratio(): number { return this.#ratio }
    has(key: string): boolean { return this.#order.has(key) }

    /** It is on the screen now; `tell` may be called at once. The answer is to be called when it leaves. */
    want(w: Wish, tell: Tell<I>): () => void {
        const s = this.#slot(w), own: Tell<I> = i => tell(i)
        // The order on the page is the order of drawing
        if (s.askers.size === 0) s.number = ++this.#last
        s.askers.add(own)
        if (s.image) { this.#order.delete(w.key); this.#order.set(w.key, s); own(s.image) } else if (!s.isBegun) { s.isAhead = false; this.#waiting.add(s); this.#call() }
        return () => { if (s.askers.delete(own) && s.askers.size === 0) this.#left(s) }
    }
    /** Draws these when there is nothing else to do, one after the other. */
    prepare(all: readonly Wish[]): void {
        for (const w of all) { const s = this.#slot(w); if (!s.image && !s.isBegun && !this.#waiting.has(s)) { s.isAhead = true; s.number = ++this.#last; this.#waiting.add(s) } }
        this.#call()
    }
    /** Gives back every picture that is not on the screen. */
    forget(): void { for (const s of [...this.#order.values()]) if (s.askers.size === 0) this.#remove(s) }
    /** Pixels to a point. Those on the screen are drawn again, and stand there as they were until then. */
    sharpen(ratio: number): void {
        if (ratio === this.#ratio) return
        this.#ratio = ratio
        this.forget()
        for (const s of [...this.#order.values()]) { this.#close(s); if (!s.isBegun) this.#waiting.add(s) }
        this.#call()
    }

    #slot(w: Wish): Slot<I> {
        let s = this.#slots.get(w.key)
        if (!s) this.#slots.set(w.key, s = { wish: w, askers: new Set(), number: 0, isBegun: false, isAhead: false })
        return s
    }
    /** What has not been begun is not drawn. */
    #left(s: Slot<I>): void { if (s.image) this.#tidy(); else if (!s.isBegun) { this.#waiting.delete(s); this.#slots.delete(s.wish.key) } }
    /** After everything of this moment has been asked for. */
    #call(): void {
        if (this.#isCalled) return
        this.#isCalled = true
        queueMicrotask(() => { this.#isCalled = false; this.#begin() })
    }
    #begin(): void {
        const start = performance.now()
        while (this.#running < ThumbStore.atOnce) {
            // What a large village shows takes the page some milliseconds to say: one of them, then others have their turn
            if (performance.now() - start > 2) { setTimeout(() => this.#begin()); return }
            let s: Slot<I> | undefined
            for (const w of this.#waiting) if (!s || (w.isAhead === s.isAhead ? w.number < s.number : s.isAhead)) s = w
            if (!s || (s.isAhead && this.#running > 0)) return
            void this.#draw(s)
        }
    }
    async #draw(s: Slot<I>): Promise<void> {
        const ratio = this.#ratio
        this.#waiting.delete(s); s.isBegun = true; this.#running++
        let image: I | undefined
        try { image = await this.#make(s.wish.order(), ratio); this.drawn++ } catch (e) { this.failed++; console.warn(`No picture of ${s.wish.key}:`, e) }
        s.isBegun = false; this.#running--
        if (image && ratio !== this.#ratio) { image.close(); if (s.askers.size > 0 || s.isAhead) this.#waiting.add(s); else this.#slots.delete(s.wish.key) }
        else if (image) { s.image = image; this.#order.set(s.wish.key, s); this.#bytes += image.width * image.height * 4; for (const tell of s.askers) tell(image); this.#tidy() }
        // Whoever asks again tries again
        else if (s.askers.size === 0) this.#slots.delete(s.wish.key)
        this.#begin()
    }
    /** The oldest go first; what is being looked at stays. */
    #tidy(): void { for (const s of this.#order.values()) { if (this.#order.size <= this.most && this.#bytes <= this.mostBytes) return; if (s.askers.size === 0) this.#remove(s) } }
    #remove(s: Slot<I>): void { this.#close(s); this.#slots.delete(s.wish.key) }
    #close(s: Slot<I>): void { const i = s.image; if (!i) return; this.#bytes -= i.width * i.height * 4; s.image = undefined; this.#order.delete(s.wish.key); i.close() }
}

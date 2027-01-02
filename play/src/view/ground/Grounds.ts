// Asks the worker for grounds, paths and water. A picture that is no longer wanted comes back as `null`.
import type { Turn } from '../View.ts'
import type { Land } from '../types.ts'
import type { Picture } from './Painter.ts'
import type { Link } from './VillagePaths.ts'
import type { Key } from './Waterways.ts'

/** What goes to the worker. `lane`: of these only the newest that waits is painted; water squares are all wanted. */
export type Wish = { lane: 'coarse'; of: [Land, number, number, number, boolean] } | { lane: 'ground'; of: [Land, number, number, number, boolean] } | { lane: 'paths'; of: [Link[], Land, number, boolean, number, number?] } | { lane: 'water'; of: [Key, number] }
export type Answer = [number, Picture | null, string?]
/** What the waiting wishes become: a newer one makes the older one of its lane needless. */
export function queued<T extends { wish: Wish }>(waiting: readonly T[], next: T): { kept: T[]; needless: T[] } {
    const isOld = (w: T) => w.wish.lane !== 'water' && w.wish.lane === next.wish.lane
    return { kept: [...waiting.filter(w => !isOld(w)), next], needless: waiting.filter(isOld) }
}
/** The coarse land is there in a moment; then small things: nobody should wait for a road because a land is painted. */
export const first = <T extends { wish: Wish }>(waiting: readonly T[]): T | undefined => waiting.find(w => w.wish.lane === 'coarse') ?? waiting.find(w => w.wish.lane === 'water') ?? waiting.find(w => w.wish.lane === 'paths') ?? waiting[0]

/** Without a graphics card handing over a fine ground takes seconds, in the midst of a battle too; this one has a quarter of its pixels. */
export const softGround = 0.3
/** The same for the paths between the houses, which are made anew after almost every change: pixels from left to right. */
export const softPaths = 900
/** Pixels to a point of a ground (`Grounds.Key`). A larger field is seen from further away, so its picture need not have more points. */
export const groundScale = (land: Land, grown: number, sharpness: number, isSoft = false): number => isSoft ? softGround : Math.min(1.25 * 3000 / (3000 + 256 * (land === 'vale' ? grown : 0)), Math.max(0.6, sharpness))

/** Pixels to a point of the ground that is shown until the fine one is painted: a twentieth of the work. */
export const coarse = 0.15

export class Grounds {
    readonly #worker: Worker
    readonly #asked = new Map<number, { done: (p: Picture | null) => void; fail: (e: Error) => void }>()
    #n = 0
    /** `folder`: the address of the sheets, ends with `/`. */
    constructor(worker: Worker, folder: string) {
        this.#worker = worker
        worker.postMessage(new URL(folder, location.href).href)
        worker.onmessage = (e: MessageEvent<Answer>) => { const [n, picture, fault] = e.data, a = this.#asked.get(n); this.#asked.delete(n); if (!a) picture?.bitmap.close(); else if (fault) a.fail(new Error(fault)); else a.done(picture) }
        worker.onerror = e => { for (const a of this.#asked.values()) a.fail(new Error(e.message)); this.#asked.clear() }
    }
    ground(land: Land, grown: number, turn: Turn, scale: number, isNight: boolean): Promise<Picture | null> { return this.#ask({ lane: scale === coarse ? 'coarse' : 'ground', of: [land, grown, turn.n, scale, isNight] }) }
    paths(links: Link[], land: Land, grown: number, isLight: boolean, turn: Turn, isSoft = false): Promise<Picture | null> { return this.#ask({ lane: 'paths', of: [links, land, grown, isLight, turn.n, isSoft ? softPaths : undefined] }) }
    /** One square of water, road or rails. */
    water(key: Key, scale: number): Promise<Picture | null> { return this.#ask({ lane: 'water', of: [key, scale] }) }
    #ask(wish: Wish): Promise<Picture | null> { return new Promise((done, fail) => { const n = ++this.#n; this.#asked.set(n, { done, fail }); this.#worker.postMessage([n, wish]) }) }
}

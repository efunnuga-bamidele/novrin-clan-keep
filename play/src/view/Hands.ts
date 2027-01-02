// What fingers and the mouse mean, without any page: the mouse as in `Field.swift`, touch as in `docs/play.md`.
import type { Point } from './View.ts'

export interface Gestures {
    /** `hold`: it goes to whatever is in the hand. `pan`: it moves the field. */
    press(p: Point): 'pan' | 'hold'
    drag(p: Point): void
    /** `isTap`: it did not move, so something is picked. */
    release(p: Point, isTap: boolean): void
    /** What `press` and `drag` began ends, and nothing of it is built. */
    drop(): void
    pan(dx: number, dy: number): void
    zoom(f: number, at: Point): void
    /** A quarter: 1 clockwise, -1 the other way. */
    turn(quarters: number): void
}
export interface Finger { id: number; isTouch: boolean; /** As `PointerEvent.button`. */ button: number; at: Point; /** Seconds. */ time: number }

type State =
    | { is: 'none' }
    /** `isOnly`: with the right or middle button, or after two fingers: it moves the field and means nothing else. */
    | { is: 'one'; id: number; isTouch: boolean; way: 'pan' | 'hold'; isOnly: boolean; from: Point; since: number; hasMoved: boolean }
    | { is: 'two'; a: [number, Point]; b: [number, Point]; twist: number; hasTurned: boolean }

const far = (a: Point, b: Point): number => Math.hypot(a.x - b.x, a.y - b.y), between = (a: Point, b: Point): Point => ({ x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 })

export class Hands {
    /** A finger is less steady than a mouse. */
    static readonly still = { touch: 10, mouse: 4 }
    static readonly tap = 0.5
    static readonly twist = 30
    /** Where something is being dragged just now: near the edge of the window the view goes on that way. */
    held: Point | null = null
    #state: State = { is: 'none' }
    readonly #to: Gestures
    constructor(to: Gestures) { this.#to = to }
    get isIdle(): boolean { return this.#state.is === 'none' }

    down(f: Finger): void {
        const s = this.#state
        if (s.is === 'none') {
            const isOnly = !f.isTouch && f.button !== 0
            this.#state = { is: 'one', id: f.id, isTouch: f.isTouch, way: isOnly ? 'pan' : this.#to.press(f.at), isOnly, from: f.at, since: f.time, hasMoved: false }
        } else if (s.is === 'one' && s.isTouch && f.isTouch && s.id !== f.id) {
            if (!s.isOnly) this.#to.drop()
            this.held = null
            this.#state = { is: 'two', a: [s.id, s.from], b: [f.id, f.at], twist: 0, hasTurned: false }
        }
    }
    move(id: number, at: Point): void {
        const s = this.#state
        if (s.is === 'one' && s.id === id) {
            if (!s.hasMoved && far(at, s.from) < (s.isTouch ? Hands.still.touch : Hands.still.mouse)) return
            s.hasMoved = true
            if (s.way === 'pan') this.#to.pan(at.x - s.from.x, at.y - s.from.y); else { this.held = at; this.#to.drag(at) }
            s.from = at
        } else if (s.is === 'two' && (s.a[0] === id || s.b[0] === id)) {
            const [a, b] = [s.a[1], s.b[1]], [c, d] = s.a[0] === id ? [at, b] : [a, at], old = between(a, b), now = between(c, d)
            if (s.a[0] === id) s.a[1] = at; else s.b[1] = at
            this.#to.pan(now.x - old.x, now.y - old.y)
            this.#to.zoom(Math.max(1, far(c, d)) / Math.max(1, far(a, b)), now)
            const degrees = (Math.atan2(d.y - c.y, d.x - c.x) - Math.atan2(b.y - a.y, b.x - a.x)) * 180 / Math.PI
            s.twist += degrees > 180 ? degrees - 360 : degrees < -180 ? degrees + 360 : degrees
            // One quarter for each gesture, and only when it is clearly meant
            if (!s.hasTurned && Math.abs(s.twist) > Hands.twist) { s.hasTurned = true; this.#to.turn(s.twist > 0 ? 1 : -1) }
        }
    }
    up(id: number, at: Point, time: number): void {
        const s = this.#state
        if (s.is === 'one' && s.id === id) {
            this.#end()
            if (!s.isOnly) this.#to.release(at, !s.hasMoved && (!s.isTouch || time - s.since < Hands.tap))
        } else this.#leave(id)
    }
    /** The system took the pointer away: nothing is picked or built. */
    cancel(id: number): void {
        const s = this.#state
        if (s.is === 'one' && s.id === id) { this.#end(); if (!s.isOnly) this.#to.drop() } else this.#leave(id)
    }
    /** All pointers are gone, as when the page is hidden. */
    lose(): void { const s = this.#state; this.#end(); if (s.is === 'one' && !s.isOnly) this.#to.drop() }

    #end(): void { this.held = null; this.#state = { is: 'none' } }
    /** One of two fingers went: the other still moves the field. */
    #leave(id: number): void {
        const s = this.#state
        if (s.is !== 'two' || (s.a[0] !== id && s.b[0] !== id)) return
        const [rest, from] = s.a[0] === id ? s.b : s.a
        this.#state = { is: 'one', id: rest, isTouch: true, way: 'pan', isOnly: true, from, since: 0, hasMoved: true }
    }
}

export interface Wheel { deltaX: number; deltaY: number; deltaMode: number; ctrlKey: boolean; metaKey: boolean }
/** A wheel zooms, two fingers on a trackpad move; with Ctrl (which a browser sets for the trackpad's zoom) they zoom. */
export function wheel(e: Wheel): { zoom: number } | { pan: Point } {
    const most = (v: number) => Math.max(-4, Math.min(4, v)), isWheel = e.deltaMode !== 0 || (e.deltaX === 0 && Math.abs(e.deltaY) >= 100 && Number.isInteger(e.deltaY))
    if (isWheel) return { zoom: Math.exp(most(-e.deltaY / (e.deltaMode !== 0 ? 1.5 : 50)) * 0.08) }
    return e.ctrlKey || e.metaKey ? { zoom: Math.exp(-Math.max(-25, Math.min(25, e.deltaY)) * 0.01) } : { pan: { x: -e.deltaX, y: -e.deltaY } }
}

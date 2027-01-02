// The camera of `FieldView` in `Field.swift`, without any drawing. Places of the window are in points from its upper left; y goes down everywhere.
import { Iso, Turn, type Point } from './View.ts'

const limit = (v: number, low: number, high: number): number => Math.min(Math.max(v, low), high)
const steps = [0.7, 1, 1.4, 2, 2.8, 4, 6]

/** What lies over the edges of the window, in points. */
export interface Sides { top: number; right: number; bottom: number; left: number }
/** `whole` is what the land as a whole has to keep away from: it is a diamond, so a corner may be covered. `one` is for a single building. */
export interface Room { whole: Sides; one: Sides }
const none: Sides = { top: 0, right: 0, bottom: 0, left: 0 }

export class Camera {
    static readonly most = 2.6
    width = 0
    height = 0
    zoom = 1
    /** The place of the scene in the middle of the window. */
    middle: Point = { x: 0, y: 500 }
    turn = new Turn()
    grown = 0
    /** The bars and cards over the field. They hold the first view, the whole field and a picked building; the player may look anywhere. */
    room: Room = { whole: none, one: none }
    /** The whole field of a battle, or a village without the meadow round it. */
    isWide = true
    /** The player moved it, so a new size of the window does not bring the whole field back. */
    hasOwnView = false

    fitZoom(isWide = this.isWide, grown = this.grown): number {
        const w = 256 * grown, h = 128 * grown, r = this.room.whole, width = this.width - r.left - r.right, height = this.height - r.top - r.bottom
        // A phone that stands needs less than the 0.2 of the Mac's smallest window
        return Math.max(0.1, isWide ? Math.min(width / (2120 + w), height / (1130 + h)) : Math.min(width / (1780 + w), height / (980 + h)))
    }
    /** Far enough out to see the country round the village. */
    get leastZoom(): number { const z = this.fitZoom(); return Math.max(z * 0.4, Math.min(z, 0.08)) }
    /** The step of sharpness that is enough for this size. */
    static sharpness(zoom: number, resolution: number): number { return steps.find(s => s >= zoom * resolution * 0.98) ?? 6 }

    settle(): void {
        this.zoom = limit(this.zoom, this.leastZoom, Camera.most)
        // Every corner of the land can be brought to the middle, so that nothing stays below a card or at the edge
        const w = 1060 + 128 * this.grown, h = 560 + 64 * this.grown, a = this.#aside(this.room.whole)
        this.middle = { x: limit(this.middle.x, Math.min(0, a.x) - w, Math.max(0, a.x) + w), y: limit(this.middle.y, 500 + Math.min(0, a.y) - h, 500 + Math.max(0, a.y) + h) }
    }
    fit(): void { this.hasOwnView = false; this.zoom = this.fitZoom(); const a = this.#aside(this.room.whole); this.middle = { x: a.x, y: 500 + a.y }; this.settle() }
    /** From the middle of the free part to the middle of the window, in the scene. */
    #aside(s: Sides): Point { return { x: (s.right - s.left) / 2 / this.zoom, y: (s.bottom - s.top) / 2 / this.zoom } }
    resize(width: number, height: number): void { this.width = width; this.height = height; if (this.hasOwnView) this.settle(); else this.fit() }
    zoomBy(f: number, at: Point = { x: this.width / 2, y: this.height / 2 }): void {
        this.hasOwnView = true
        const before = this.scene(at)
        this.zoom = limit(this.zoom * f, this.leastZoom, Camera.most)
        const after = this.scene(at)
        this.middle = { x: this.middle.x + before.x - after.x, y: this.middle.y + before.y - after.y }
        this.settle()
    }
    pan(dx: number, dy: number): void { this.hasOwnView = true; this.middle = { x: this.middle.x - dx / this.zoom, y: this.middle.y - dy / this.zoom }; this.settle() }
    /** Brings a place of the land to the middle. */
    look(x: number, y: number): void { this.hasOwnView = true; this.middle = this.turn.screen(x, y); this.settle() }
    /** The same place stays in the middle. */
    turnTo(turn: Turn): void {
        const [x, y] = this.land(this.middle)
        this.turn = turn
        if (this.hasOwnView) { this.middle = turn.screen(x, y); this.settle() }
    }
    /** Moves just enough that a square can be seen, or a building of `size` squares, in the free part. */
    reveal(s: { x: number; y: number }, size = 1): void {
        const p = this.turn.screen(s.x + size / 2, s.y + size / 2), r = this.room.one, a = this.#aside(r), air = 74 + 16 * size
        const w = Math.max(0, (this.width - r.left - r.right) / 2 / this.zoom - air), h = Math.max(0, (this.height - r.top - r.bottom) / 2 / this.zoom - air)
        const to = { x: limit(this.middle.x, p.x + a.x - w, p.x + a.x + w), y: limit(this.middle.y, p.y + a.y - h, p.y + a.y + h) }
        if (to.x === this.middle.x && to.y === this.middle.y) return
        this.hasOwnView = true; this.middle = to
        this.settle()
    }
    /** What can be seen, in the scene. */
    get sight(): { x: number; y: number; width: number; height: number } { const width = this.width / this.zoom, height = this.height / this.zoom; return { x: this.middle.x - width / 2, y: this.middle.y - height / 2, width, height } }
    scene(p: Point): Point { return { x: this.middle.x + (p.x - this.width / 2) / this.zoom, y: this.middle.y + (p.y - this.height / 2) / this.zoom } }
    /** The place of the land at a place of the window, in squares. */
    ground(p: Point): [number, number] { return this.land(this.scene(p)) }
    /** Where a place of the land is in the window. */
    view(x: number, y: number, z = 0): Point { const p = this.turn.screen(x, y, z); return { x: this.width / 2 + (p.x - this.middle.x) * this.zoom, y: this.height / 2 + (p.y - this.middle.y) * this.zoom } }
    /** How far into the strip along the edge, from -1 to 1 each way. */
    edge(p: Point): Point {
        const wide = 42, part = (v: number, all: number) => v < wide ? Math.max(-1, (v - wide) / wide) : v > all - wide ? Math.min(1, (v - all + wide) / wide) : 0
        return { x: part(p.x, this.width), y: part(p.y, this.height) }
    }
    private land(p: Point): [number, number] { const g = Iso.ground(p); return this.turn.back.point(g.x, g.y) }
}

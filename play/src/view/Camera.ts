// The camera of `FieldView` in `Field.swift`, without any drawing. Places of the window are in points from its upper left; y goes down everywhere.
import { Iso, Turn, type Point } from './View.ts'

const limit = (v: number, low: number, high: number): number => Math.min(Math.max(v, low), high)
const steps = [0.7, 1, 1.4, 2, 2.8, 4, 6]

export class Camera {
    static readonly most = 2.6
    width = 0
    height = 0
    zoom = 1
    /** The place of the scene in the middle of the window. */
    middle: Point = { x: 0, y: 500 }
    turn = new Turn()
    grown = 0
    /** The whole field of a battle, or a village without the meadow round it. */
    isWide = true
    /** The player moved it, so a new size of the window does not bring the whole field back. */
    hasOwnView = false

    fitZoom(isWide = this.isWide, grown = this.grown): number {
        const w = 256 * grown, h = 128 * grown
        return Math.max(0.2, isWide ? Math.min(this.width / (2120 + w), this.height / (1130 + h)) : Math.min(this.width / (1780 + w), this.height / (980 + h)))
    }
    /** Far enough out to see the country round the village. */
    get leastZoom(): number { return this.fitZoom() * 0.4 }
    /** The step of sharpness that is enough for this size. */
    static sharpness(zoom: number, resolution: number): number { return steps.find(s => s >= zoom * resolution * 0.98) ?? 6 }

    settle(): void {
        this.zoom = limit(this.zoom, this.leastZoom, Camera.most)
        // Every corner of the land can be brought to the middle, so that nothing stays below a card or at the edge
        const w = 1060 + 128 * this.grown, h = 560 + 64 * this.grown
        this.middle = { x: limit(this.middle.x, -w, w), y: limit(this.middle.y, 500 - h, 500 + h) }
    }
    fit(): void { this.hasOwnView = false; this.zoom = this.fitZoom(); this.middle = { x: 0, y: 500 }; this.settle() }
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
    /** Moves just enough that a square can be seen. */
    reveal(s: { x: number; y: number }): void {
        const p = this.turn.screen(s.x + 0.5, s.y + 0.5), w = this.width / 2 / this.zoom - 90, h = this.height / 2 / this.zoom - 90
        if (w <= 0 || h <= 0) return
        this.middle = { x: limit(this.middle.x, p.x - w, p.x + w), y: limit(this.middle.y, p.y - h, p.y + h) }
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

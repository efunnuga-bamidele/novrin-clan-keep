// The field as the model wishes it: village, crowd and battle together. `FieldScene` and `FieldView` were that on the Mac.
import type { Battle, Event } from '../core/Battle.ts'
import { Action } from '../view/Action.ts'
import { Crowd } from '../view/Crowd.ts'
import type { Room } from '../view/Camera.ts'
import { fieldLook, type FieldLook as Shown } from '../view/Field.ts'
import { FieldView as View, type FieldKey } from '../view/FieldView.ts'
import { Pictures } from '../view/Stage.ts'
import type { Point } from '../view/View.ts'
import type { Spot } from '../core/Base.ts'
import type { Land } from '../core/Campaign.ts'
import { Fight } from './Fight.ts'
import type { Field, FieldLook, FieldPlace, FieldView, Fights, Key, Press, Sight } from './Ports.ts'

export const fights: Fights = { live: (...a) => Fight.live(...a), replayed: (...a) => Fight.again(...a) }

export function keyOf(k: FieldKey): Key {
    if (typeof k === 'string') return { is: k }
    if ('arrow' in k) return { is: 'arrow', x: k.arrow[0], y: k.arrow[1] }
    return 'tab' in k ? { is: 'tab', by: k.tab } : { is: 'number', n: k.number }
}
export function shownOf(l: FieldLook): Shown {
    const p = l.picked
    return fieldLook({ ...l, picked: !p ? null : p.is === 'building' ? { building: p.id } : { wall: p.at }, ghost: l.ghost ? { ...l.ghost, id: l.ghost.id ?? null } : null, cursor: l.cursor ?? null })
}

/** The battle's part of the field. */
class Scene implements Field {
    onFrame: ((seconds: number) => void) | undefined
    onDressed: (() => void) | undefined
    readonly pictures: Pictures
    readonly crowd: Crowd
    readonly action: Action
    readonly #view: View
    #battle: Battle | null = null
    #hasBorder = false
    #missing = 0
    constructor(view: View) {
        this.#view = view
        const f = view.field
        this.pictures = new Pictures(f.art)
        this.crowd = new Crowd(f.action, n => f.art.has(n), this.pictures)
        this.action = new Action({ action: f.action, crowd: f.action, art: f.art, get look() { return f.look }, onFrame: w => f.onFrame(w), setPiece: (id, as) => f.setPiece(id, as), hidePiece: id => f.hidePiece(id) }, this.pictures, () => this.isCalm(), this.crowd)
        f.onFrame(s => this.#frame(s))
        // A turn may be shown later than it was asked for
        f.onTurned = () => { this.crowd.turn = f.look.turn; this.onDressed?.() }
    }
    get isFighting(): boolean { return this.action.isFighting }
    /** Pictures of the battle are still on their way, and it may be standing still. */
    get isAwaiting(): boolean { return this.isFighting && this.pictures.missing > 0 }
    #frame(seconds: number): void {
        this.onFrame?.(seconds)
        if (!this.isFighting) { if (this.#view.isAlive) this.crowd.move(seconds); return }
        const n = this.pictures.missing
        if (n !== this.#missing) { this.#missing = n; this.onDressed?.(); this.#view.wake() }
    }
    begin(b: Battle, isFoe: boolean): void {
        this.#battle = b; this.#hasBorder = false
        this.#view.field.setBattle(true)
        this.#view.field.holdAlso('action', this.action.names(b, isFoe))
        this.action.begin(b, isFoe)
        this.#missing = -1
        this.#view.wake()
    }
    end(): void {
        if (!this.#battle) return
        this.#battle = null
        this.action.end(this.#view.isAlive)
        this.#view.field.holdAlso('action', [])
        this.#view.field.setBattle(false)
    }
    draw(b: Battle, before: readonly number[], part: number): void { this.action.draw(b, before, part); this.#view.wake() }
    happen(events: readonly Event[], b: Battle): void { this.action.happen(events, b) }
    showBorder(on: boolean): void {
        const b = this.#battle
        if (!b || on === this.#hasBorder) return
        this.#hasBorder = on
        this.#view.field.setBattle(true, on ? { landing: b.landing, grid: b.grid } : null)
    }
    isCalm(): boolean { return this.#view.isCalm() }
}

export class Stagehand implements FieldView {
    readonly view: View
    readonly field: Scene
    onPress: ((x: number, y: number) => Press) | undefined
    onDrag: ((x: number, y: number) => void) | undefined
    onRelease: ((x: number, y: number, isClick: boolean) => void) | undefined
    onDrop: (() => void) | undefined
    onHover: ((x: number, y: number) => void) | undefined
    onKey: ((k: Key) => boolean) | undefined
    onCalm: (() => void) | undefined
    onTurn: ((d: number) => void) | undefined
    onSight: ((s: Sight) => void) | undefined
    onPlace: ((id: string) => void) | undefined
    takesRows: () => boolean = () => false
    places: () => FieldPlace[] = () => []
    title: () => string = () => 'Field'
    readonly #host: HTMLElement
    #isWide = false
    constructor(view: View, host: HTMLElement) {
        this.view = view; this.#host = host; this.field = new Scene(view)
        view.onPress = (x, y) => this.onPress?.(x, y) ?? 'pan'
        view.onDrag = (x, y) => this.onDrag?.(x, y)
        view.onRelease = (x, y, isTap) => this.onRelease?.(x, y, isTap)
        view.onDrop = () => this.onDrop?.()
        view.onHover = (x, y) => this.onHover?.(x, y)
        view.onKey = k => this.onKey?.(keyOf(k)) ?? false
        view.onTurn = n => this.onTurn?.(n)
        view.onSight = s => this.onSight?.(s)
        view.onPlace = id => this.onPlace?.(id)
        view.takesRows = () => this.takesRows()
        view.places = () => this.places()
        view.title = () => this.title()
        matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', () => this.onCalm?.())
    }
    get isWide(): boolean { return this.#isWide }
    set isWide(v: boolean) { this.#isWide = v; this.view.isWide = v }
    get isBusy(): boolean { return this.view.isBusy }
    set isBusy(v: boolean) { this.view.isBusy = v }
    get isAlive(): boolean { return this.view.isAlive }
    set isAlive(v: boolean) { if (v === this.view.isAlive) return; this.view.isAlive = v; this.#people(); if (!this.field.isFighting) this.field.crowd.hide(!v) }
    show(l: FieldLook): void {
        this.view.show(shownOf(l))
        const { crowd, pictures } = this.field
        crowd.turn = this.view.field.look.turn
        if (this.field.isFighting || l.isFoe) return
        crowd.show(l.base, l.people, l.busy, pictures.dress(l.land, !l.isLight))
    }
    /** Their sheets stay open only while somebody is to be seen. */
    #people(): void { const { art } = this.view.field; this.view.field.holdAlso('crowd', this.isAlive ? Crowd.names(n => art.has(n)) : []) }
    fit(): void { this.view.fit() }
    zoom(by: number, at?: Point): void { this.view.zoom(by, at) }
    look(x: number, y: number): void { this.view.lookAt(x, y) }
    reveal(s: Spot, size = 1): void { this.view.reveal(s, size) }
    give(room: Room, isQuiet = false): void { this.view.give(room, isQuiet) }
    viewPoint(x: number, y: number, z = 0): Point { return this.view.camera.view(x, y, z) }
    drawAhead(land: Land): void { this.view.drawAhead(land) }
    /** Once a second: a battle that stands still is drawn again when its pictures come. */
    check(): void { if (this.field.isAwaiting) this.view.wake() }
    /** The view rests by itself. */
    rest(): void {}
    takeKeys(): void { this.#host.querySelector('canvas')?.focus({ preventScroll: true }) }
}

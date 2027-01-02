import type { Base, Spot } from "../core/Base.ts"
import type { Battle, Event, Outcome, Refusal, Replay, What } from "../core/Battle.ts"
import type { Land } from "../core/Campaign.ts"
import type { Report, Target } from "../core/Realm.ts"
import type { Army, Help, Kind, Troop } from "../core/Rules.ts"
import type { Entry, Settings } from "../core/Settings.ts"
import type { Sound } from "../core/Sounds.ts"
import type { Room } from "../view/Camera.ts"
import type { Point, Turn } from "../view/View.ts"

// What the model needs of the field, the battle and the sounds, with the names of the Swift members.

export type Page = "village" | "trade" | "country" | "raids" | "battles" | "learn" | "festivals" | "settings"

export type Ghost = { kind: Kind, level: number, at: Spot, isGood: boolean, id: number | undefined }
export type Pick = { is: "building", id: number } | { is: "wall", at: Spot }
/** Everything the field shows. It belongs to the field: nobody changes it afterwards. `base` is the same object as long as nothing in it changed. */
export type FieldLook = {
    land: Land, isLight: boolean, isFoe: boolean, turn: Turn, base: Base
    /** How modern its roads are, 0 to 2. */
    roads: number
    people: number, busy: ReadonlySet<number>
    picked: Pick | undefined
    /** Shares of the work that is done, by building. */
    work: ReadonlyMap<number, number>
    hasGrid: boolean, showsReach: boolean
    ghost: Ghost | undefined, cursor: Spot | undefined
}
/** Something a screen reader can choose in the field. */
export type FieldPlace = { id: string, words: string, x: number, y: number, size: number }
export type Press = "pan" | "hold"
export type Key = { is: "arrow", x: number, y: number } | { is: "tab", by: number } | { is: "number", n: number } | { is: "enter" | "space" | "escape" | "delete" }
export type Sight = { x: number, y: number, width: number, height: number }

export interface Field {
    readonly isFighting: boolean
    begin(b: Battle, isFoe: boolean): void
    end(): void
    /** `before`: x and y of every fighter one step ago, one after another. */
    draw(b: Battle, before: readonly number[], part: number): void
    happen(events: readonly Event[], b: Battle): void
    showBorder(on: boolean): void
    isCalm(): boolean
    /** Seconds since the last one. */
    onFrame: ((seconds: number) => void) | undefined
    onDressed: (() => void) | undefined
}
export interface FieldView {
    readonly field: Field
    isWide: boolean
    isBusy: boolean
    isAlive: boolean
    show(look: FieldLook): void
    fit(): void
    zoom(by: number, at?: Point): void
    look(x: number, y: number): void
    reveal(s: Spot, size?: number): void
    /** The room between the bars and cards over the field; `isQuiet` leaves the view where it is. */
    give(room: Room, isQuiet?: boolean): void
    viewPoint(x: number, y: number, z?: number): Point
    drawAhead(land: Land): void
    check(): void
    rest(): void
    /** The keyboard goes to the field. */
    takeKeys(): void
    onPress: ((x: number, y: number) => Press) | undefined
    onDrag: ((x: number, y: number) => void) | undefined
    onRelease: ((x: number, y: number, isClick: boolean) => void) | undefined
    /** What was pressed turned out to be the first finger of two: nothing may be left of it. */
    onDrop?: (() => void) | undefined
    onHover: ((x: number, y: number) => void) | undefined
    onKey: ((k: Key) => boolean) | undefined
    onCalm: (() => void) | undefined
    onTurn: ((d: number) => void) | undefined
    onSight: ((s: Sight) => void) | undefined
    onPlace: ((id: string) => void) | undefined
    takesRows: () => boolean
    places: () => FieldPlace[]
    title: () => string
}

export type FightKind = { is: "raid", target: Target } | { is: "practice" | "defence" } | { is: "lesson", n: number } | { is: "replay", entry: Entry }
export type Choice = { is: "troop", troop: Troop } | { is: "help", help: Help }
export type Status = { readonly left: Army, readonly seconds: number, readonly outcome: Outcome, readonly isOver: boolean, readonly onField: number, readonly step: number }
export interface Fight {
    readonly kind: FightKind, readonly page: Page, readonly title: string
    readonly battle: Battle
    readonly before: readonly number[], readonly part: number
    readonly whole: Replay | null | undefined, readonly length: number
    /** Another object whenever something in it changed. */
    readonly status: Status
    readonly isLive: boolean, readonly isRunning: boolean, readonly isAtEnd: boolean
    choice: Choice | null | undefined
    isPaused: boolean
    speed: number
    isBegun: boolean
    report: Report | null | undefined
    isDone: boolean
    look(): void
    pass(seconds: number, happened: (events: readonly Event[], b: Battle) => void): void
    give(what: What, x?: number, y?: number): Refusal | undefined
    go(step: number): void
}
/** The two ways a `Fight` begins. */
export interface Fights {
    live(kind: FightKind, page: Page, title: string, battle: Battle): Fight
    /** Known orders: replays and raiders. */
    replayed(kind: FightKind, page: Page, title: string, replay: Replay, from?: number): Fight
}
/** `Player` in `Player.ts`. */
export interface Sounds { touched(): void; front(isInFront: boolean): void; prepare(s: Settings): Promise<void>; play(s: Sound, settings: Settings): void }

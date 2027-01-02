// `Fight.swift`: a battle on the screen: a raid, practice, raiders at home, a lesson, or one seen again.
import { Player, Replay, type Battle, type Event, type Outcome, type Refusal, type What } from '../core/Battle.ts'
import type { Report, Target } from '../core/Realm.ts'
import { Rules, Troop, type Army, type Help } from '../core/Rules.ts'

/** What is needed of `Chronicle.Entry` in `Settings.ts`. */
export interface Entry { readonly id: number; readonly target: Target; readonly replay: Replay; readonly outcome: Outcome }
export type FightKind = { is: 'raid'; target: Target } | { is: 'practice' } | { is: 'defence' } | { is: 'lesson'; n: number } | { is: 'replay'; entry: Entry }
export type Choice = { is: 'troop'; troop: Troop } | { is: 'help'; help: Help }
/** What the bar beside the field shows. It changes a few times a second, not with every frame. */
export interface Status { left: Army; seconds: number; outcome: Outcome; isOver: boolean; onField: number; step: number }

export class Fight {
    readonly kind: FightKind
    readonly page: string
    readonly title: string
    readonly whole: Replay | null
    /** Steps of the whole battle, for the line under a replay. */
    readonly length: number
    #battle: Battle
    /** Plays known orders: replays and raiders. */
    #player: Player | null = null
    /** Where the fighters stood one step ago, in squares: x and y of the first, of the second, … */
    readonly before: number[] = []
    /** How much of the next step has passed. */
    part = 0
    status: Status
    #print = ''
    choice: Choice | null = null
    isPaused = false
    speed = 1
    /** The first troop has landed. */
    isBegun = false
    report: Report | null = null
    /** The card at the end is shown. */
    isDone = false
    /** Called when `status` is another one. */
    changed: (() => void) | null = null

    private constructor(kind: FightKind, page: string, title: string, battle: Battle, whole: Replay | null, length: number) {
        this.kind = kind; this.page = page; this.title = title; this.#battle = battle; this.whole = whole; this.length = length
        this.status = this.#now(); this.#print = this.#mark(); this.#stand()
    }
    /** The player gives the orders. */
    static live(kind: FightKind, page: string, title: string, battle: Battle): Fight {
        const f = new Fight(kind, page, title, battle, null, Rules.longest), first = Troop.allCases.find(t => battle.left.get(t) > 0)
        f.isBegun = battle.step > 0 || battle.orders.length > 0
        f.choice = first ? { is: 'troop', troop: first } : null
        return f
    }
    static again(kind: FightKind, page: string, title: string, replay: Replay, from = 0): Fight {
        const end = new Player(replay), player = new Player(replay)
        end.go(Rules.longest); player.go(from)
        const f = new Fight(kind, page, title, player.battle, replay, Math.max(1, end.battle.step))
        f.#player = player; f.isBegun = true
        return f
    }
    get battle(): Battle { return this.#battle }
    get isLive(): boolean { return this.#player === null }
    get isAtEnd(): boolean { return this.#player?.isAtEnd ?? this.#battle.isOver }
    get isRunning(): boolean { return this.isBegun && !this.isPaused && !this.#battle.isOver && !this.isAtEnd && !this.isDone }

    #stand(): void {
        const all = this.#battle.fighters
        this.before.length = all.length * 2
        for (let n = 0; n < all.length; n++) { this.before[n * 2] = all[n]!.x / 1000; this.before[n * 2 + 1] = all[n]!.y / 1000 }
    }
    #onField(): number { let n = 0; for (const f of this.#battle.fighters) if (f.isUp) n++; return n }
    #mark(): string { const b = this.#battle, o = b.outcome; return `${Math.trunc(b.step / 10)} ${Math.ceil(b.secondsLeft)} ${b.isOver} ${this.#onField()} ${b.orders.length} ${o.share} ${o.stars} ${o.loot.stone} ${o.loot.honey}` }
    #now(): Status { const b = this.#battle; return { left: b.left.copy(), seconds: Math.ceil(b.secondsLeft), outcome: b.outcome.copy(), isOver: b.isOver, onField: this.#onField(), step: Math.trunc(b.step / 10) * 10 } }
    look(): void { const m = this.#mark(); if (m !== this.#print) { this.#print = m; this.status = this.#now(); this.changed?.() } }

    /** Lets time pass. Gives back what happened. */
    pass(seconds: number, happened: (events: readonly Event[], b: Battle) => void): void {
        if (!this.isRunning) return
        this.part += seconds * this.speed * Rules.second
        let most = 24
        while (this.part >= 1 && this.isRunning && most > 0) {
            this.part--; most--
            this.#stand()
            if (this.#player) this.#player.advance(); else this.#battle.advance()
            happened(this.#battle.events, this.#battle)
        }
        if (most === 0) this.part = Math.min(this.part, 1)
        if (!this.isRunning) this.part = 1
        this.look()
    }
    /** Undefined when it was done, otherwise why not. */
    give(what: What, x = 0, y = 0): Refusal | undefined {
        if (!this.isLive) return 'over'
        const r = this.#battle.give(what, x, y)
        if (!r) { this.isBegun = true; this.look() }
        return r
    }
    /** To another step of a replay. `Action.begin` has to follow when it goes back. */
    go(step: number): void {
        if (!this.whole) return
        if (step < this.#battle.step || !this.#player) this.#player = new Player(this.whole)
        this.#player.go(step)
        this.#battle = this.#player.battle
        this.#stand(); this.part = 0
        this.isDone = false
        this.look()
    }
}

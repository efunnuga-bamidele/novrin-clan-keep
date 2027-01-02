import { Outcome, Replay, purse, type ReplayJSON } from "./Battle.ts"
import { Target, type Report, type TargetJSON } from "./Realm.ts"
import { isIn, want } from "./World.ts"

export type Light = "system" | "light" | "dark"
export const Light = { allCases: ["system", "light", "dark"] as readonly Light[] }

export type SettingsJSON = { light: Light, hasSound: boolean, volume: number, hasTimes: boolean, hasRaiders: boolean, hasLife: boolean, showsReach: boolean, showsElder: boolean, hasSeenLesson: boolean, speed: number, turn?: number }
export class Settings {
    light: Light = "system"
    hasSound = true
    volume = 0.5
    /** Raising takes some seconds, or no time. */
    hasTimes = true
    /** Raiders come by themselves now and then. */
    hasRaiders = true
    /** People, animals and carts move in the village. */
    hasLife = true
    /** Circles that show how far defences reach, during a raid. */
    showsReach = false
    showsElder = true
    hasSeenLesson = false
    speed = 1
    /** Quarters by which the view is turned; undefined is not turned. */
    turn: number | undefined

    /** A setting that is missing or not known takes its usual value. */
    static from(json: unknown): Settings {
        if (!isObject(json)) throw new Error("No settings")
        const s = new Settings(), flags = ["hasSound", "hasTimes", "hasRaiders", "hasLife", "showsReach", "showsElder", "hasSeenLesson"] as const
        for (const k of flags) { const v = json[k]; if (typeof v === "boolean") s[k] = v }
        const light = Light.allCases.find(l => l === json.light), { volume, speed, turn } = json
        if (light) s.light = light
        if (typeof volume === "number" && Number.isFinite(volume)) s.volume = Math.min(1, Math.max(0, volume))
        if (speed === 2 || speed === 4) s.speed = speed
        if (turn === 1 || turn === 2 || turn === 3) s.turn = turn
        return s
    }
    toJSON(): SettingsJSON {
        const { light, hasSound, volume, hasTimes, hasRaiders, hasLife, showsReach, showsElder, hasSeenLesson, speed, turn } = this
        return { light, hasSound, volume, hasTimes, hasRaiders, hasLife, showsReach, showsElder, hasSeenLesson, speed, ...(turn === undefined ? {} : { turn }) }
    }
    copy(): Settings { return Object.assign(new Settings(), this) }
}
/** What a file holds may be anything. */
export const isObject = (x: unknown): x is Record<string, unknown> => typeof x === "object" && x !== null && !Array.isArray(x)

/** `Replay.from` takes the numbers of orders as they are; the Mac refuses a file in which one of them is not whole. */
export const isWhole = (r: Replay): boolean => Number.isSafeInteger(r.rules) && r.orders.every(o => Number.isSafeInteger(o.step) && Number.isSafeInteger(o.x) && Number.isSafeInteger(o.y))

type OutcomeJSON = { keep: boolean, defences: boolean, all: boolean, share: number, loot: { stone: number, honey: number }, steps: number }
function outcomeFrom(j: OutcomeJSON): Outcome {
    const o = new Outcome()
    o.keep = want.flag(j.keep); o.defences = want.flag(j.defences); o.all = want.flag(j.all)
    o.share = want.int(j.share); o.loot = purse(want.int(j.loot.stone), want.int(j.loot.honey)); o.steps = want.int(j.steps)
    return o
}

/** A battle that can be seen again. `date`: seconds since 1970. */
export type Entry = { readonly id: number, readonly target: Target, readonly replay: Replay, readonly outcome: Outcome, readonly date: number }
export type EntryJSON = { id: number, target: TargetJSON, replay: ReplayJSON, outcome: OutcomeJSON, date: number }
export type ChronicleJSON = { entries: EntryJSON[] }

/** The battles that can be seen again, the newest first. */
export class Chronicle {
    static readonly most = 20
    private list: readonly Entry[] = []
    get entries(): readonly Entry[] { return this.list }

    /** The entry is a copy: what happens to the report and the replay later does not reach it. */
    add(r: Report, replay: Replay, date: number): void {
        if (this.list.some(e => e.id === r.id && e.date === date)) return
        const kept = new Replay(replay.rules, replay.setup.copy(), [...replay.orders], replay.step)
        this.list = [{ id: r.id, target: { ...r.target }, replay: kept, outcome: r.outcome.copy(), date }, ...this.list].slice(0, Chronicle.most)
    }
    get isSound(): boolean { return this.list.length <= 100 && this.list.every(e => Target.isSound(e.target) && isWhole(e.replay) && e.replay.isSound && Number.isFinite(e.date) && isIn(e.outcome.share, 0, 100)) }

    static from(json: unknown): Chronicle {
        const c = new Chronicle()
        c.list = want.list((json as ChronicleJSON).entries).map(x => {
            const e = x as EntryJSON
            return { id: want.int(e.id), target: Target.from(e.target), replay: Replay.from(e.replay), outcome: outcomeFrom(e.outcome), date: want.number(e.date) }
        })
        return c
    }
    toJSON(): ChronicleJSON {
        return { entries: this.list.map(({ id, target, replay, outcome: o, date }) => ({ id, target: Target.json(target), replay: replay.toJSON(), outcome: { keep: o.keep, defences: o.defences, all: o.all, share: o.share, loot: { ...o.loot }, steps: o.steps }, date })) }
    }
    copy(): Chronicle { const c = new Chronicle(); c.list = this.list; return c }
}

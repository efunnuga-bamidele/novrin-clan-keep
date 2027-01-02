import { Base, Building, Spot, type BaseJSON } from "./Base.ts"
import { Battle, Replay, Setup, purse, type Outcome, type Purse, type ReplayJSON } from "./Battle.ts"
import { Campaign, Village } from "./Campaign.ts"
import { Captain, Force } from "./Captain.ts"
import { Site, Town, type Cost } from "./Country.ts"
import { Dice } from "./Dice.ts"
import { Endless } from "./Endless.ts"
import { groundPrice, laid, laidOn, topOf } from "./Ground.ts"
import { Age, Census, Duty, Law, type Cause, type Effect, type Need, type Work } from "./Living.ts"
import { Army, Help, Kind, Rules, Troop, div, price, type ArmyJSON, type Price } from "./Rules.ts"
import { Lane, Market, Route, Vehicle, leads } from "./Trade.ts"
import { Goods, Ground } from "./Traits.ts"
import { Life, Recipe, beat, isIn, most, want, type LifeJSON } from "./World.ts"

// What `World`, `Ground`, `Trade`, `Country` and `Living` add to a `Realm` on the Mac stands here too: a class cannot be continued in another file.

type Counted = "stone" | "honey" | "keep" | "yard" | "works" | "forge" | "coins"
type Plain = "stores" | "crews" | "smithy" | "top" | "place" | "room" | "unknown" | "count" | "busy" | "full" | "hut" | "last" | "work" | "home" | "ranks" | "land" | "army" | "school" | "forging" | "crewsAll" | "goodsRoom" | "water" | "shore" | "market" | "laws" | "routes" | "town"
/** Why something cannot be done. */
export type Refusal = { is: Counted, n: number } | { is: Plain } | { is: "build", kind: Kind, n: number } | { is: "goods", goods: Goods, n: number } | { is: "way", way: Lane }
const plainTexts: Record<Plain, string> = {
    goodsRoom: "Your stores cannot hold that much of these goods. Raise the Keep, or build a Warehouse.",
    water: "A Fishing Hut or a Harbour needs this water.",
    market: "This needs a Market.",
    laws: "The Town Hall cannot keep more laws than this. Raise it, or take one back.",
    routes: "All of its vehicles are on the way. Raise it, and it has more.",
    town: "Found this place first.",
    shore: "This stands beside water. Lay some water first.",
    stores: "Your stores cannot hold that much. Raise the Keep, or build more Stoneyards and Honey Cellars.",
    crews: "All crews are at work. You can hire another one.",
    crewsAll: "You have all the crews there are.",
    smithy: "The Smithy is at work on another troop.",
    top: "This is as good as it gets.",
    place: "There is no room here.",
    room: "There is no more room. Muster Greens hold troops, the Herb Hut holds helps.",
    unknown: "This cannot be done.",
    count: "One of these is enough.",
    busy: "Your troops are out on a raid.",
    full: "A village cannot hold more than this.",
    hut: "This needs a Herb Hut.",
    last: "The village cannot do without this one.",
    work: "It is being raised. Wait until that is done.",
    home: "Send some of your army home first. Without this there is no room for all of it.",
    ranks: "Your troops owe their ranks to the Smithy.",
    land: "All the land is yours already.",
    army: "An army cannot be larger than this.",
    school: "Some of your army comes from here. Send those troops home first.",
    forging: "The Smithy is at work. Wait until that is done.",
}
export const Refusal = {
    text(r: Refusal): string {
        switch (r.is) {
            case "stone": return `You need ${r.n} more stone. Quarries and raids bring it.`
            case "honey": return `You need ${r.n} more honey. Hives and raids bring it.`
            case "goods": return `You need ${r.n} more ${Goods.name(r.goods).toLowerCase()}. ${Recipe.from(r.goods)}`
            case "coins": return `You need ${r.n} more coins. The Market and trade bring them.`
            case "way": return Lane.missing(r.way)
            case "keep": return `This needs a Keep of level ${r.n}.`
            case "yard": return `This needs a Drill Yard of level ${r.n}.`
            case "works": return `This needs Iron Works of level ${r.n}.`
            case "forge": return `This needs a Smithy of level ${r.n}.`
            case "build": return `This needs ${"AEIOU".includes(Kind.name(r.kind)[0]) ? "an" : "a"} ${Kind.name(r.kind)} of level ${r.n}.`
            default: return plainTexts[r.is]
        }
    },
}
/** What every changing function of a `Realm` throws when it may not be done. Then nothing has changed. */
export class Refused extends Error {
    readonly why: Refusal
    constructor(why: Refusal) { super(Refusal.text(why)); this.why = why }
}
const no = (is: Plain): Refusal => ({ is }), refuse = (r: Refusal | undefined): void => { if (r) throw new Refused(r) }
const same = (a: unknown, b: unknown): boolean => JSON.stringify(a) === JSON.stringify(b)
const bits = (n: number): number => (n & 1) + (n >> 1 & 1) + (n >> 2 & 1)

/** Where a battle is fought. */
export type Target = { is: "village", n: number } | { is: "endless", number: number, strength: number } | { is: "home" }
export type TargetJSON = { village?: { _0: number }, endless?: { number: number, strength: number }, home?: object }
export const Target = {
    from(j: TargetJSON): Target {
        if (j.village) return { is: "village", n: want.int(j.village._0) }
        if (j.endless) return { is: "endless", number: want.int(j.endless.number), strength: want.int(j.endless.strength) }
        if (j.home) return { is: "home" }
        throw new Error("No such target")
    },
    json: (t: Target): TargetJSON => t.is === "village" ? { village: { _0: t.n } } : t.is === "endless" ? { endless: { number: t.number, strength: t.strength } } : { home: {} },
    isSound: (t: Target): boolean => t.is === "village" ? isIn(t.n, 1, Campaign.villages.length) : t.is === "endless" ? Endless.isNumber(t.number) && isIn(t.strength, 1, Rules.top) : true,
}
/** A battle that is going on. */
export type Raid = { readonly id: number, readonly target: Target, replay: Replay }
export type JobWhat = { is: "building", id: number } | { is: "troop", troop: Troop }
export type Job = { readonly what: JobWhat, left: number, readonly whole: number }
export const Job = { part: (j: Job): number => j.whole > 0 ? Math.min(1, Math.max(0, 1 - j.left / j.whole)) : 1 }
type JobJSON = { what: { building?: { _0: number }, troop?: { _0: Troop } }, left: number, whole: number }
const jobFrom = (j: JobJSON): Job => {
    const b = j.what.building, t = j.what.troop?._0
    if (!b && !Troop.allCases.includes(t!)) throw new Error("No such job")
    return { what: b ? { is: "building", id: want.int(b._0) } : { is: "troop", troop: t! }, left: want.number(j.left), whole: want.number(j.whole) }
}

export type Festival = { readonly week: number, readonly startingStars: number, readonly startingHolds: number, raids: number, claimed: Set<number> }
type FestivalJSON = { week: number, startingStars: number, startingHolds: number, raids: number, claimed: number[] }
export const Festival = {
    name: (f: Festival): string => ["Harvest Fair", "Lantern Week", "Highland Gathering", "Spring Revel"][f.week % 4],
    /** Until about the year 2084. A clock beyond that is wrong, and brings no festival. */
    lastWeek: 6000,
    goals: [3, 2, 1] as readonly number[],
    titles: ["Bring buildings down in raids", "Earn new stars", "Hold the Keep"] as readonly string[],
    rewards: [purse(120, 80), purse(180, 100), purse(220, 140)] as readonly Readonly<Purse>[],
}

/** What came of some time going by: what was made and came in, and an age that began. */
export class Passed { done: JobWhat[] = []; stone = 0; honey = 0; seconds = 0; goods: Partial<Record<Goods, number>> = {}; coins = 0; age: Age | undefined }
/** What a raid brought. For raiders at home `lost` is what they took. */
export class Report {
    id: number; target: Target; outcome: Outcome
    /** What found room, what did not, and gifts for new stars or for holding out. */
    won = purse(); left = purse(); gift = purse(); lost = purse()
    newStars = 0
    home = new Army()
    constructor(id: number, target: Target, outcome: Outcome) { this.id = id; this.target = target; this.outcome = outcome }
    get isDefence(): boolean { return this.target.is === "home" }
}
export type Advice = { is: "build", kind: Kind } | { is: "raise" | "raid", n: number } | { is: "land" | "walls" | "train" | "smith" | "wait" }
export type Hint = { what: Advice, text: string }

export type RealmJSON = {
    stone: number, honey: number, stonePart: number, honeyPart: number, base: BaseJSON, life?: LifeJSON, nextID: number, jobs: JobJSON[], hands?: { hired: number, works: number }, ranks: number[], army: ArmyJSON, last: ArmyJSON, stars: number[],
    raid?: { id: number, target: TargetJSON, replay: ReplayJSON }, battles: number, festival?: FestivalJSON, seen?: number, untilAttack: number, heat: number, held: number, fell: number
}

/**
 * Everything of the player that counts. All of it lies in one file, so nothing can be half done. Changes in place.
 * `whyNot…` says what forbids something, or undefined; the function that does it throws the same as `Refused`.
 */
export class Realm {
    static readonly mostCrews = 8
    static readonly mostAway = 8 * 3600
    static readonly wallPrice = Kind.price("wall", 1).stone
    static readonly most = most
    /** The most an army can be, however many greens and huts there are. */
    static readonly mostTroops = 400
    static readonly mostHelps = 40
    /** How strong raiders may become, in hundredths, when a village holds again and again. */
    static readonly mostHeat = 220
    /** Works it takes for each degree of skill, and what each degree takes off the time, in hundredths. */
    static readonly skills: readonly number[] = [0, 10, 30, 70, 150, 300]
    static readonly skillNames: readonly string[] = ["Learners", "Helpers", "Craftsmen", "Experts", "Masters", "Grand masters"]
    static readonly landPrices: readonly Price[] = [price(1200, 600), price(3000, 1500), price(6000, 3000), price(10_000, 5000)]

    stone = 320
    honey = 160
    private stonePart = 0
    private honeyPart = 0
    base: Base
    /** Goods and coins. Undefined in villages from before 1.0.0. */
    private life: Life | undefined
    private nextID = 100
    jobs: Job[] = []
    /** Crews that were hired, and buildings all crews have raised so far. Undefined in villages from before there was hiring. */
    private hands: { hired: number, works: number } | undefined
    ranks: number[] = Troop.allCases.map(() => 1)
    army = new Army()
    last = new Army()
    /** For each village of the campaign: 1 the Keep, 2 all defences, 4 everything. */
    stars: number[] = []
    raid: Raid | undefined
    /** Counts battles, so each has its own number. */
    battles = 0
    festival: Festival | undefined
    /** Seconds since 1970, when time was last added up. */
    private seen: number | undefined
    /** Seconds of play until raiders come, their strength in hundredths, and how often the village held and fell. */
    untilAttack = 600
    heat = 55
    held = 0
    fell = 0

    /** A new village. */
    constructor() {
        const b = (id: number, k: Kind, x: number, y: number) => new Building(id, k, 1, Spot.at(x, y))
        this.base = new Base([b(1, "keep", 14, 14), b(2, "quarry", 10, 12), b(3, "hive", 10, 17), b(4, "green", 20, 17), b(5, "drill", 20, 12)])
    }
    static from(j: RealmJSON): Realm {
        const r = new Realm(), i = want.int, d = want.number
        r.stone = i(j.stone); r.honey = i(j.honey); r.stonePart = d(j.stonePart); r.honeyPart = d(j.honeyPart); r.base = Base.from(j.base); r.nextID = i(j.nextID)
        r.life = j.life == null ? undefined : Life.from(j.life)
        r.jobs = j.jobs.map(jobFrom)
        r.hands = j.hands == null ? undefined : { hired: i(j.hands.hired), works: i(j.hands.works) }
        r.ranks = Troop.filled(want.ints(j.ranks), 1); r.army = Army.from(j.army); r.last = Army.from(j.last); r.stars = want.ints(j.stars)
        r.raid = j.raid == null ? undefined : { id: i(j.raid.id), target: Target.from(j.raid.target), replay: Replay.from(j.raid.replay) }
        const f = j.festival
        r.festival = f == null ? undefined : { week: i(f.week), startingStars: i(f.startingStars), startingHolds: i(f.startingHolds), raids: i(f.raids), claimed: new Set(want.ints(f.claimed)) }
        r.seen = j.seen == null ? undefined : d(j.seen)
        r.battles = i(j.battles); r.untilAttack = d(j.untilAttack); r.heat = i(j.heat); r.held = i(j.held); r.fell = i(j.fell)
        return r
    }
    toJSON(): RealmJSON {
        const j: RealmJSON = {
            stone: this.stone, honey: this.honey, stonePart: this.stonePart, honeyPart: this.honeyPart, base: this.base.toJSON(), nextID: this.nextID,
            jobs: this.jobs.map(x => ({ what: x.what.is === "building" ? { building: { _0: x.what.id } } : { troop: { _0: x.what.troop } }, left: x.left, whole: x.whole })),
            ranks: Troop.written(this.ranks, 1), army: this.army.toJSON(), last: this.last.toJSON(), stars: [...this.stars], battles: this.battles, untilAttack: this.untilAttack, heat: this.heat, held: this.held, fell: this.fell,
        }
        if (this.life) j.life = this.life.toJSON()
        if (this.hands) j.hands = { ...this.hands }
        if (this.raid) j.raid = { id: this.raid.id, target: Target.json(this.raid.target), replay: this.raid.replay.toJSON() }
        if (this.festival) j.festival = { ...this.festival, claimed: [...this.festival.claimed].sort((a, b) => a - b) }
        if (this.seen !== undefined) j.seen = this.seen
        return j
    }
    copy(): Realm { return Realm.from(this.toJSON()) }
    /** Seconds since 1970. */
    get playedLast(): number { return this.seen ?? 0 }

    // MARK: Festival

    /** Weeks start on Monday in UTC. Progress starts when this version first opens the week. */
    syncFestival(time: number): boolean {
        if (!Number.isFinite(time) || time < 0 || time >= 4_000_000_000) return false
        const week = div(Math.trunc(time / 86400) + 3, 7), f = this.festival
        if (week > Festival.lastWeek) return false
        // A clock set back by up to a week does not take a festival away, and none can be had twice by it. One further back was wrong before
        if (f && isIn(f.week, week, week + 1)) return false
        this.festival = { week, startingStars: this.allStars, startingHolds: this.held, raids: 0, claimed: new Set() }
        return true
    }
    festivalProgress(index: number): number {
        const f = this.festival
        if (!f || Festival.goals[index] === undefined) return 0
        return Math.min(Festival.goals[index], [f.raids, Math.max(0, this.allStars - f.startingStars), Math.max(0, this.held - f.startingHolds)][index])
    }
    claimFestival(index: number): boolean {
        const f = this.festival
        if (!f || Festival.goals[index] === undefined || f.claimed.has(index) || this.festivalProgress(index) < Festival.goals[index]) return false
        this.giveBack(Festival.rewards[index])
        f.claimed.add(index)
        return true
    }

    // MARK: Looking

    private sum(of: (b: Building) => number): number { return this.base.buildings.reduce((n, b) => n + of(b), 0) }
    /** Of the Keep. */
    get level(): number { return this.base.keepLevel }
    /** The highest of this kind, or 0. */
    levelOf(k: Kind): number { return this.base.buildings.reduce((n, b) => b.kind === k ? Math.max(n, b.level) : n, 0) }
    get stoneRoom(): number { return this.sum(b => b.kind === "keep" || b.kind === "stoneyard" ? Kind.holds(b.kind, b.level) : 0) }
    get honeyRoom(): number { return this.sum(b => b.kind === "keep" || b.kind === "cellar" ? Kind.holds(b.kind, b.level) : 0) }
    /** A minute. */
    get stoneFlow(): number { return this.sum(b => b.kind === "quarry" ? Kind.brings(b.level) : 0) }
    get honeyFlow(): number { return this.sum(b => b.kind === "hive" ? Kind.brings(b.level) : 0) }
    get troopRoom(): number { return Math.min(Realm.mostTroops, this.allRoom("green")) }
    get helpRoom(): number { return Math.min(Realm.mostHelps, this.allRoom("hut")) }
    private allRoom(k: "green" | "hut", without?: number): number { return this.sum(b => b.kind !== k || b.id === without ? 0 : k === "green" ? Kind.room(b.level) : Kind.helpRoom(b.level)) }
    knows(t: Troop): boolean { return this.levelOf(Troop.school(t)) >= Troop.yard(t) }
    /** What is missing for a troop nobody can train yet. */
    static missing(t: Troop): Refusal { const k = Troop.school(t), n = Troop.yard(t); return k === "drill" ? { is: "yard", n } : k === "works" ? { is: "works", n } : { is: "build", kind: k, n } }
    get topRank(): number { return this.levelOf("smithy") + 1 }
    job(id: number): Job | undefined { return this.jobs.find(j => j.what.is === "building" && j.what.id === id) }
    get troopJob(): { troop: Troop, job: Job } | undefined { for (const job of this.jobs) if (job.what.is === "troop") return { troop: job.what.troop, job }; return undefined }
    get crews(): number { return 2 + (this.hands?.hired ?? 0) }
    /** In a village from before there was hiring, what stands there tells it. */
    get worksDone(): number { return this.hands?.works ?? this.sum(b => b.level - 1) }
    get skill(): number { return Math.max(0, Realm.skills.findLastIndex(n => this.worksDone >= n)) }
    time(seconds: number): number { return div(seconds * (100 - 8 * this.skill) * (100 - this.lawful("haste")), 10_000) }
    /** What the next crew costs: 400 honey and 200 stone, and twice as much each time. */
    get crewPrice(): Price | undefined { const n = this.crews; return n < Realm.mostCrews ? price(200 * 2 ** (n - 2), 400 * 2 ** (n - 2)) : undefined }
    get whyNotHire(): Refusal | undefined { const p = this.crewPrice; return p ? this.whyNotPay(p) : no("crewsAll") }
    hire(): void {
        refuse(this.whyNotHire)
        this.pay(this.crewPrice!)
        this.hands = { hired: (this.hands?.hired ?? 0) + 1, works: this.worksDone }
    }
    get crewsFree(): number { return this.crews - this.jobs.filter(j => j.what.is === "building").length }
    starCount(village: number): number { return bits(this.stars[village - 1] ?? 0) }
    get allStars(): number { return this.stars.reduce((n, s) => n + bits(s), 0) }
    /** The first is always open, each other one when the one before has a star. */
    isOpen(village: number): boolean { return village === 1 || (Campaign.villages[village - 1] !== undefined && this.starCount(village - 1) > 0) }
    get nextVillage(): number | undefined { return Campaign.villages.find(v => this.starCount(v.id) === 0)?.id }

    // MARK: Stores

    have(g: Goods): number { return this.life?.get(g) ?? 0 }
    get coins(): number { return this.life?.coins ?? 0 }
    /** How much of each kind of goods finds room: the Keep holds enough for every plain price of its level, a Warehouse more. */
    get goodsRoom(): number { return this.sum(b => Kind.holdsGoods(b.kind, b.level)) }
    private change(work: (l: Life) => void): void {
        const l = this.life ?? new Life()
        work(l)
        this.life = l.isEmpty ? undefined : l
    }
    whyNotPay(p: Price): Refusal | undefined {
        if ((this.stone < p.stone && p.stone > this.stoneRoom) || (this.honey < p.honey && p.honey > this.honeyRoom)) return no("stores")
        const room = this.goodsRoom, short = Goods.allCases.filter(g => p.goods[g] !== undefined && this.have(g) < p.goods[g]!)
        if (short.some(g => p.goods[g]! > room)) return no("goodsRoom")
        if (this.stone < p.stone) return { is: "stone", n: p.stone - this.stone }
        if (this.honey < p.honey) return { is: "honey", n: p.honey - this.honey }
        return short.length > 0 ? { is: "goods", goods: short[0], n: p.goods[short[0]]! - this.have(short[0]) } : undefined
    }
    private pay(p: Price): void {
        refuse(this.whyNotPay(p))
        this.stone -= p.stone; this.honey -= p.honey
        const goods = Object.entries(p.goods) as [Goods, number][]
        if (goods.length > 0) this.change(l => { for (const [g, n] of goods) l.add(g, -n) })
    }
    /** What was paid comes back whole, also when the stores are full. */
    private giveBack(p: { readonly stone?: number, readonly honey?: number, readonly goods?: Price["goods"] }): void {
        this.stone = Math.min(most, this.stone + (p.stone ?? 0)); this.honey = Math.min(most, this.honey + (p.honey ?? 0))
        const goods = Object.entries(p.goods ?? {}) as [Goods, number][]
        if (goods.length > 0) this.change(l => { for (const [g, n] of goods) l.set(g, Math.min(most, l.get(g) + n)) })
    }
    /** What is won fills the stores and no more. Gives back what found room. */
    private store(p: Purse): Purse {
        const s = Math.min(p.stone, Math.max(0, this.stoneRoom - this.stone)), h = Math.min(p.honey, Math.max(0, this.honeyRoom - this.honey))
        this.stone += s; this.honey += h
        return purse(s, h)
    }

    // MARK: Building

    whyNotBuild(k: Kind): Refusal | undefined {
        if (Kind.isSingle(k) && this.base.count(k) > 0) return no("count")
        if (Kind.isWall(k) ? this.base.walls.size >= Base.mostWalls : this.base.buildings.length >= Base.mostBuildings) return no("full")
        if ((k === "green" && this.troopRoom === Realm.mostTroops) || (k === "hut" && this.helpRoom === Realm.mostHelps)) return no("army")
        if (Kind.needsWater(k) && ![...this.base.ground.values()].some(Ground.isWater)) return no("shore")
        return this.whyNotPay(this.price(k))
    }
    /** How many more there would be than the Keep provides for, with a new one. Walls cost the same always. */
    extra(k: Kind): number { return Kind.isWall(k) ? 0 : Math.max(0, this.base.count(k) + 1 - (Kind.trait(k)?.plenty ?? Kind.count(k, this.level))) }
    /** What a new one costs now: for each one beyond what the Keep provides for, half the plain price more. */
    price(k: Kind): Price {
        const p = Kind.price(k, 1), part = 100 + 50 * this.extra(k), goods: Price["goods"] = {}
        for (const [g, n] of Object.entries(p.goods) as [Goods, number][]) goods[g] = div(n * part, 100)
        return price(div(p.stone * part, 100), div(p.honey * part, 100), p.time, goods)
    }
    /** A new building stands at once. Gives back its id, 0 for a wall. */
    build(k: Kind, at: Spot): number {
        refuse(this.whyNotBuild(k))
        const b = this.base, s = Spot.key(at)
        // A wall that stands becomes a fence, and its stone comes back
        if (k === "fence" && b.walls.has(s) && !b.live.has(s)) { this.pay(this.price(k)); b.live.add(s); this.giveBack(Kind.price("wall", 1)); return 0 }
        if (!b.fits(k, at)) refuse(no(Kind.needsWater(k) && !b.isByWater(k, at) ? "shore" : "place"))
        this.pay(this.price(k))
        if (Kind.isWall(k)) { b.walls.add(s); if (k === "fence") b.live.add(s); return 0 }
        b.buildings.push(new Building(++this.nextID, k, 1, at))
        return this.nextID
    }
    /** For pictures and tests: changes the land without paying. */
    paint(change: (b: Base) => void): void { change(this.base) }

    // MARK: Selling

    /** Half of the plain price of all its levels, goods too. Less than what was paid, so that buying and selling brings nothing. */
    static worth(b: Building): Price {
        const all = price()
        for (let n = 1; n <= Math.max(1, b.level); n++) {
            const p = Kind.price(b.kind, n)
            all.stone += p.stone; all.honey += p.honey
            for (const [g, m] of Object.entries(p.goods) as [Goods, number][]) all.goods[g] = (all.goods[g] ?? 0) + m
        }
        const goods = Object.entries(all.goods).map(([g, n]) => [g, div(n, 2)] as const).filter(x => x[1] > 0)
        return price(div(all.stone, 2), div(all.honey, 2), 0, Object.fromEntries(goods))
    }
    whyNotSell(id: number): Refusal | undefined {
        const b = this.base.building(id)
        if (!b) return no("unknown")
        const k = b.kind
        if (k === "keep" || ((k === "quarry" || k === "hive" || k === "green" || k === "drill") && this.base.count(k) === 1)) return no("last")
        if (this.raid) return no("busy")
        if (this.job(id)) return no("work")
        if ((k === "green" && this.army.room > this.allRoom("green", id)) || (k === "hut" && this.army.helpRoom > this.allRoom("hut", id))) return no("home")
        if (k === "smithy") return this.troopJob ? no("forging") : this.ranks.some(r => r > 1) ? no("ranks") : undefined
        // Another one of the same kind may be as good a school
        const other = this.base.buildings.reduce((n, x) => x.kind === k && x.id !== id ? Math.max(n, x.level) : n, 0), isLost = (t: Troop) => Troop.school(t) === k && Troop.yard(t) > other
        const forged = this.troopJob?.troop
        if (forged && isLost(forged)) return no("forging")
        return Troop.allCases.some(t => isLost(t) && this.army.get(t) > 0) ? no("school") : undefined
    }
    sell(id: number): Price {
        refuse(this.whyNotSell(id))
        const worth = Realm.worth(this.base.building(id)!)
        this.base.buildings = this.base.buildings.filter(b => b.id !== id)
        this.giveBack(worth)
        this.tidy()
        return worth
    }

    // MARK: More land

    /** What the next strip of land costs. Undefined when there is no more. */
    get landPrice(): Price | undefined { return Realm.landPrices[this.base.grown] }
    get whyNotEnlarge(): Refusal | undefined { const p = this.landPrice; return p ? this.whyNotPay(p) : no("land") }
    /** Two more squares on every side. Everything stays where it is. */
    enlarge(): void { refuse(this.whyNotEnlarge); this.pay(this.landPrice!); this.base.grown += 1 }

    // MARK: Raising

    whyNotRaise(id: number): Refusal | undefined {
        const b = this.base.building(id)
        if (!b || this.job(id)) return no("unknown")
        if (b.level >= Kind.top(b.kind, Rules.top)) return no("top")
        if (b.kind !== "keep" && b.level >= Kind.top(b.kind, this.level)) {
            let n = this.level
            while (n < Rules.top && Kind.top(b.kind, n) <= b.level) n++
            return { is: "keep", n }
        }
        return this.whyNotPay(Kind.price(b.kind, b.level + 1)) ?? (this.crewsFree > 0 ? undefined : no("crews"))
    }
    /** The building goes on working while it is raised. */
    raise(id: number): void {
        refuse(this.whyNotRaise(id))
        const b = this.base.building(id)!, p = Kind.price(b.kind, b.level + 1)
        this.pay(p)
        this.jobs.push({ what: { is: "building", id }, left: this.time(p.time), whole: this.time(p.time) })
    }
    get wallPrice(): Price { return Kind.wallSteps[Math.min(this.base.wallLevel, Rules.top - 1)] }
    get whyNotRaiseWalls(): Refusal | undefined {
        const n = this.base.wallLevel
        return n >= Rules.top ? no("top") : n >= this.level ? { is: "keep", n: n + 1 } : this.whyNotPay(this.wallPrice)
    }
    /** All of them at once. */
    raiseWalls(): void { refuse(this.whyNotRaiseWalls); this.pay(this.wallPrice); this.base.wallLevel += 1 }
    move(id: number, to: Spot): void {
        const b = this.base.building(id)
        if (!b) throw new Refused(no("unknown"))
        if (!this.base.fits(b.kind, to, id)) refuse(no("place"))
        b.at = to
    }
    /** A piece of wall or fence is taken away for its full price. */
    removeWall(s: Spot): void { const k = Spot.key(s); if (this.base.walls.delete(k)) this.giveBack(Kind.price(this.base.live.delete(k) ? "fence" : "wall", 1)) }
    /** Takes over a planned village: the same buildings at other places, and no more walls than there are. */
    take(plan: Base): void {
        // Only places are taken over. A building may have been raised since the plan was begun
        const old = this.base
        if (!plan.isSound || plan.grown !== old.grown || plan.buildings.length !== old.buildings.length || !old.buildings.every(b => plan.building(b.id)?.kind === b.kind) || plan.walls.size > old.walls.size || plan.live.size > old.live.size) refuse(no("unknown"))
        // Water and roads may have been laid since, and stay as they are
        const now = old.copy()
        for (const b of now.buildings) b.at = plan.building(b.id)!.at
        now.walls = new Set(plan.walls); now.live = new Set(plan.live)
        if (!now.isSound || !now.isWatered) refuse(no("place"))
        this.giveBack({ stone: (old.walls.size - now.walls.size) * Realm.wallPrice, honey: (old.live.size - now.live.size) * Kind.price("fence", 1).honey })
        this.base = now
    }

    // MARK: Water, roads and rails

    whyNotLay(g: Ground, s: Spot): Refusal | undefined {
        if (!laid.includes(g)) return no("unknown")
        if (!this.base.isLand(s) || this.base.walls.has(Spot.key(s)) || this.base.buildingAt(s) || !laidOn(g, this.base.groundAt(s))) return no("place")
        return this.whyNotPay(groundPrice(g))
    }
    /** One square. A road or rails on water become a bridge, and so does water led under them. */
    lay(g: Ground, s: Spot): void { refuse(this.whyNotLay(g, s)); this.pay(groundPrice(g)); this.base.ground.set(Spot.key(s), laidOn(g, this.base.groundAt(s))!) }
    whyNotClear(s: Spot): Refusal | undefined {
        const g = topOf(this.base, s)
        if (!g) return no("unknown")
        if (g !== "water") return undefined
        const dry = this.base.copy()
        dry.ground.delete(Spot.key(s))
        return dry.isWatered ? undefined : no("water")
    }
    /** Takes up what `topOf` tells, for its full price. */
    clear(s: Spot): void {
        refuse(this.whyNotClear(s))
        const g = topOf(this.base, s)!, k = Spot.key(s)
        if (this.base.ground.get(k) === g) this.base.ground.delete(k); else this.base.ground.set(k, "water")
        this.giveBack(groundPrice(g))
    }

    // MARK: Troops

    whyNotTrain(x: Troop | Help): Refusal | undefined {
        if (this.raid) return no("busy")
        const isHelp = Help.allCases.includes(x as Help), cost = isHelp ? Help.price(x as Help) : Troop.price(x as Troop)
        if (isHelp) {
            if (this.helpRoom === 0) return no("hut")
            if (this.army.helpRoom >= this.helpRoom) return no(this.helpRoom === Realm.mostHelps ? "army" : "room")
        } else {
            if (!this.knows(x as Troop)) return Realm.missing(x as Troop)
            if (this.army.room + Troop.room(x as Troop) > this.troopRoom) return no(this.troopRoom === Realm.mostTroops ? "army" : "room")
        }
        return this.honey < cost ? { is: "honey", n: cost - this.honey } : undefined
    }
    private static cost(x: Troop | Help): number { return Help.allCases.includes(x as Help) ? Help.price(x as Help) : Troop.price(x as Troop) }
    train(x: Troop | Help): void { refuse(this.whyNotTrain(x)); this.honey -= Realm.cost(x); this.army.add(x, 1) }
    dismiss(x: Troop | Help): void { if (!this.raid && this.army.get(x) > 0) { this.army.add(x, -1); this.giveBack({ honey: Realm.cost(x) }) } }
    /** Trains what is missing of the army of the last raid, as far as room and honey allow. Gives back how many came. */
    trainAgain(): number {
        let came = 0
        for (const x of [...Troop.allCases, ...Help.allCases]) while (this.army.get(x) < this.last.get(x) && !this.whyNotTrain(x)) { this.train(x); came++ }
        return came
    }
    whyNotRaiseTroop(t: Troop): Refusal | undefined {
        if (!this.knows(t)) return Realm.missing(t)
        const r = this.ranks[Troop.number(t)]
        if (r >= Rules.top) return no("top")
        if (this.levelOf("smithy") === 0 || r >= this.topRank) return { is: "forge", n: r }
        return this.troopJob ? no("smithy") : this.whyNotPay(Troop.rankPrice(r + 1))
    }
    raiseTroop(t: Troop): void {
        refuse(this.whyNotRaiseTroop(t))
        const p = Troop.rankPrice(this.ranks[Troop.number(t)] + 1)
        this.pay(p)
        this.jobs.push({ what: { is: "troop", troop: t }, left: p.time, whole: p.time })
    }

    // MARK: Time

    /** Adds up what happened since the last time. A clock that was set back changes nothing, one that was set forward brings at most eight hours. */
    pass(now: number): Passed {
        const out = new Passed(), seen = this.seen
        if (!Number.isFinite(now)) return out
        this.seen = now
        if (seen === undefined || now <= seen) return out
        const t = Math.min(now - seen, Realm.mostAway)
        out.seconds = t
        /** What comes in, what is left over, in that order. */
        const bring = (flow: number, part: number, have: number, room: number, t: number): [number, number] => {
            if (have >= room) return [0, 0]
            const all = part + flow * t / 60, whole = Math.min(Math.trunc(all), room - have)
            return [whole, have + whole >= room ? 0 : all - Math.trunc(all)]
        }
        // From one finished job to the next: what is raised on the way brings and holds more from then on
        let rest = t
        while (rest > 0) {
            const step = Math.min(rest, ...this.jobs.map(j => j.left).filter(n => n > 0))
            const [s, sp] = bring(this.stoneFlow, this.stonePart, this.stone, this.stoneRoom, step), [h, hp] = bring(this.honeyFlow, this.honeyPart, this.honey, this.honeyRoom, step)
            this.stone += s; this.stonePart = sp; out.stone += s
            this.honey += h; this.honeyPart = hp; out.honey += h
            this.live(step, out)
            for (const j of this.jobs) j.left -= step
            out.done.push(...this.finish(j => j.left <= 0))
            rest -= step
        }
        return out
    }
    /** Without waiting. */
    finishJobs(): JobWhat[] { return this.finish(() => true) }
    private finish(isDone: (j: Job) => boolean): JobWhat[] {
        const done = this.jobs.filter(isDone).map(j => j.what)
        this.jobs = this.jobs.filter(j => !isDone(j))
        for (const d of done) {
            if (d.is === "troop") { this.ranks[Troop.number(d.troop)] += 1; continue }
            const b = this.base.building(d.id)
            if (b) { this.hands = { hired: this.hands?.hired ?? 0, works: Math.min(most, this.worksDone + 1) }; b.level += 1 }
        }
        return done
    }

    // MARK: Raids

    /** For reading only: the villages of the campaign, and the own one, are not copied. */
    baseOf(t: Target): Base | undefined { return !Target.isSound(t) ? undefined : t.is === "village" ? Campaign.villages[t.n - 1].base : t.is === "endless" ? Endless.base(t.number, t.strength) : this.base }
    static loot(t: Target): Purse { return t.is === "village" ? Target.isSound(t) ? Campaign.villages[t.n - 1].loot : purse() : t.is === "endless" ? Village.loot(t.strength) : purse() }
    /** A battle with the army as it stands. Against the own village it is practice. */
    setup(t: Target): Setup | undefined {
        const b = this.baseOf(t)
        return b && new Setup(b.copy(), this.army.copy(), [...this.ranks], Math.max(1, this.levelOf("hut")), Realm.loot(t))
    }
    /** The first troop has landed: now the army is away. From here on the raid is saved. */
    begin(t: Target, battle: Battle): boolean {
        // A rank may have risen while the player was looking round, but the army must be the one that is here
        const s = battle.setup
        if (this.raid || t.is === "home" || this.army.isEmpty || !same(s.army, this.army) || s.might !== 100 || !same(s.base, this.baseOf(t))) return false
        this.battles = Math.min(most, this.battles + 1)
        this.last = this.army
        this.army = new Army()
        this.raid = { id: this.battles, target: t, replay: Replay.of(battle) }
        return true
    }
    note(battle: Battle): void { const r = this.raid; if (r && r.target.is !== "home" && same(r.replay.setup, battle.setup)) r.replay = Replay.of(battle) }
    /** How far the player has watched raiders at home. */
    noteStep(step: number): void { if (this.raid?.target.is === "home") this.raid.replay.step = Math.min(Math.max(0, step), Rules.longest) }
    /** Ends the raid that is going on: loot, stars and troops come home in one step. Nothing happens a second time. */
    settle(battle: Battle): Report | undefined {
        const r = this.raid
        if (!r || r.target.is === "home" || !battle.isOver || !same(battle.setup, r.replay.setup)) return undefined
        this.raid = undefined
        const o = battle.outcome, report = new Report(r.id, r.target, o)
        // Landing one troop and calling it home at once is no raid
        if (o.share > 0 && this.festival) this.festival.raids = Math.min(Festival.goals[0], this.festival.raids + 1)
        report.home = battle.home
        this.army = this.army.plus(battle.home)
        report.won = this.store(o.loot)
        report.left = purse(o.loot.stone - report.won.stone, o.loot.honey - report.won.honey)
        if (r.target.is === "village") {
            const n = r.target.n, now = (o.keep ? 1 : 0) | (o.defences ? 2 : 0) | (o.all ? 4 : 0), g = Campaign.villages[n - 1].gift
            while (this.stars.length < n) this.stars.push(0)
            report.newStars = bits(now & ~this.stars[n - 1])
            this.stars[n - 1] |= now
            report.gift = purse(g.stone * report.newStars, g.honey * report.newStars)
            this.giveBack(report.gift)
        }
        return report
    }
    /** A raid that was fought by other rules cannot go on. All its troops come home. */
    callBackOldRaid(): boolean {
        const r = this.raid
        if (!r || r.replay.isCurrent) return false
        if (r.target.is !== "home") this.army = this.army.plus(r.replay.setup.army)
        this.raid = undefined
        return true
    }

    // MARK: Raiders at home

    /** Time in which the player really plays. True when raiders should come now. */
    play(seconds: number): boolean {
        if (!Number.isFinite(seconds) || seconds <= 0 || this.level < 2) return false
        this.untilAttack = Math.max(0, this.untilAttack - Math.min(seconds, 60))
        return this.untilAttack === 0
    }
    /** `start`: any number of chance. */
    sendRaidersAway(start: bigint | number): void { this.untilAttack = 480 + new Dice(start).below(300) }
    /** The whole attack is worked out here; the player watches it. */
    static attack(base: Base, stone: number, honey: number, heat: number, start: bigint | number): Battle {
        const d = new Dice(start), f = Force.keep(base.keepLevel, true), mix = d.below(f.mixes.length)
        const s = new Setup(base.copy(), f.army(mix), f.ranks, f.helpLevel, purse(Math.min(div(stone, 10), 1_000_000), Math.min(div(honey, 10), 1_000_000)), heat)
        return Captain.fight(s, { side: d.below(16), width: 3 + d.below(4) })
    }
    beginAttack(start: bigint | number): Replay | undefined {
        if (this.raid) return undefined
        const b = Realm.attack(this.base, this.stone, this.honey, this.heat, start)
        this.sendRaidersAway(BigInt(start) + 1n)
        this.battles = Math.min(most, this.battles + 1)
        // Orders of the whole attack; the step only says how far it was watched
        const saved = Replay.of(b)
        saved.step = 0
        this.raid = { id: this.battles, target: { is: "home" }, replay: saved }
        return Replay.of(b)
    }
    /** The whole attack that is going on, from its start. */
    get attack(): Replay | undefined { const r = this.raid; return r?.target.is === "home" ? new Replay(r.replay.rules, r.replay.setup, r.replay.orders, Rules.longest) : undefined }
    settleAttack(): Report | undefined {
        const r = this.raid, whole = this.attack
        if (!r || !whole || !whole.isCurrent) return undefined
        this.raid = undefined
        const o = whole.battle(Rules.longest).outcome, report = new Report(r.id, r.target, o)
        if (o.keep) {
            this.fell = Math.min(most, this.fell + 1)
            this.heat = Math.max(25, this.heat - 12)
            const saved = 100 - 8 * this.levelOf("firehouse")
            report.lost = purse(Math.min(this.stone, div(o.loot.stone * saved, 100)), Math.min(this.honey, div(o.loot.honey * saved, 100)))
            this.stone -= report.lost.stone
            this.honey -= report.lost.honey
        } else {
            this.held = Math.min(most, this.held + 1)
            this.heat = Math.min(Realm.mostHeat, this.heat + 6)
            const l = Village.loot(this.level)
            report.gift = purse(div(l.stone, 4), div(l.honey, 4))
            this.giveBack(report.gift)
        }
        return report
    }

    // MARK: People

    get homes(): number { return this.sum(b => Duty.homes(b.kind, b.level)) }
    get people(): number { return Math.min(this.homes, Duty.homes("keep", 1) + (this.life?.people ?? 0)) }
    get age(): Age { return this.life?.age ?? "fortress" }
    get laws(): ReadonlySet<Law> { return this.life?.laws ?? new Set() }
    get isFed(): boolean { return this.life?.isFed ?? false }
    private lawful(what: keyof Effect): number { let n = 0; for (const l of this.life?.laws ?? []) n += Law.effect(l, what); return n }
    /** What joy is made of. All of it together is 100 without laws. */
    get joyCauses(): Cause[] { return this.joys(new Census(this.base)) }
    private joys(c: Census): Cause[] {
        const n = Math.max(1, this.people), kinds = Goods.allCases.filter(g => Goods.isFood(g) && this.have(g) > 0).length
        const cause = (name: string, has: number, most: number, help: string): Cause => ({ name, has, most, help }), part = (have: number, most: number) => Math.min(most, div(have * most, n))
        return [cause("Food for all", this.isFed ? 20 : 0, 20, "Build Fields, a Mill and a Bakery, or an Orchard."), cause("Different kinds of food", Math.min(24, kinds * 4), 24, "Six kinds of food are best: bread, fruit, eggs, milk, meat and fish."),
            cause("Fresh water", part(c.wells, 12), 12, "Build more Wells, or raise them."), cause("Green places", part(c.parks, 12), 12, "Build more Parks, or raise them."),
            cause("Health", part(c.hospitals, 12), 12, "Build a Hospital, or raise it."), cause("Learning", part(c.schools, 10), 10, "Build a School, or raise it."),
            cause("New clothes", this.have("cloth") > 0 ? 5 : 0, 5, "Keep some cloth in store. The Weaver makes it."), cause("Pride", Math.min(5, c.monument), 5, "Build a Monument, and raise it.")]
    }
    /** From 0 to 100. */
    get joy(): number { return this.joyOf(new Census(this.base)) }
    private joyOf(c: Census): number { return Math.min(100, Math.max(0, this.joys(c).reduce((n, x) => n + x.has, this.lawful("joy")))) }
    get workPlaces(): number { return new Census(this.base).places }
    /** Made, and used well. */
    get power(): { made: number, used: number } { const c = new Census(this.base); return { made: this.made(c), used: c.draws } }
    private made(c: Census): number { return c.clean + (this.have("coal") > 0 ? c.steam : 0) }
    private powered(c: Census): number { return c.draws === 0 ? 0 : Math.min(100, div(this.made(c) * 100, c.draws)) }
    /** How fast everybody works, in hundredths: half of it even without anybody, up to more than twice as fast. */
    get pace(): number { return this.paceOf(new Census(this.base)) }
    private schooling(c: Census): number { return Math.min(10, div(c.schools * 10, Math.max(1, this.people))) }
    private paceOf(c: Census): number {
        const staff = c.places === 0 ? 100 : 50 + div(50 * Math.min(this.people, c.places), c.places)
        return div(staff * (100 + div(this.joyOf(c), 2) + this.schooling(c) + div(this.powered(c), 4) + (this.have("tools") > 0 ? 10 : 0) + this.lawful("work")), 100)
    }
    /** What the pace is made of, for the window. */
    get paceCauses(): Cause[] {
        const c = new Census(this.base)
        return [{ name: "Hands at work", has: c.places === 0 ? 50 : div(50 * Math.min(this.people, c.places), c.places), most: 50, help: "There is more work than people. Build Houses, or raise them." }, { name: "Joy", has: div(this.joyOf(c), 2), most: 50, help: "Glad people work better." },
            { name: "Power", has: div(this.powered(c), 4), most: 25, help: "Build Wind Turbines, Solar Fields or a Power Station." }, { name: "Schooling", has: this.schooling(c), most: 10, help: "Build a School, or raise it." },
            { name: "Tools", has: this.have("tools") > 0 ? 10 : 0, most: 10, help: "Keep some tools in store. The Toolmaker makes them." }]
    }
    /** What all buildings together could make of it in a minute now. */
    flow(g: Goods): number { const c = new Census(this.base); return div(c.makes[Goods.number(g)] * this.paceOf(c), 100) }
    /** Meals all people eat in a minute, in tenths. */
    get hungerTenths(): number { return div(this.people * 6 * (100 + this.lawful("hunger")), 1000) }
    /** What a building does just now. */
    work(b: Building): Work {
        const k = b.kind, r = Recipe.of(k), way = Lane.of(k)
        if (r) {
            const g = r.uses.find(g => this.have(g) === 0)
            if (g) return { is: "lacks", goods: g }
            if (this.have(r.makes) >= this.goodsRoom) return { is: "full", goods: r.makes }
            return { is: "makes", goods: r.makes, n: Math.max(1, div(div(Duty.makes(b.level) * (k === "mill" && this.base.isByWater(k, b.at) ? 3 : 2), 2) * this.pace, 100)) }
        }
        if (k === "powerhouse" && this.have("coal") === 0) return { is: "noCoal" }
        if (Duty.power(k, 1) > 0) return { is: "power", n: Duty.power(k, b.level) }
        if (Duty.serves(k, 1) > 0) return { is: "serves", n: Duty.serves(k, b.level) }
        if (k === "house") return { is: "homes", n: Duty.homes(k, b.level) }
        return way === undefined ? { is: "none" } : leads(this.base, b, way) ? { is: "ready" } : { is: "cut", way }
    }
    needs(a: Age): Need[] {
        const one = (text: string, ...k: Kind[]): Need => ({ text, has: k.some(x => this.base.count(x) > 0) ? 1 : 0, of: 1 }), people = (of: number): Need => ({ text: "People", has: this.people, of })
        switch (a) {
            case "fortress": return []
            case "village": return [people(20), { text: "Food for all", has: this.isFed ? 1 : 0, of: 1 }]
            case "town": return [people(80), one("A Market", "market"), { text: "Squares of road", has: [...this.base.ground.values()].filter(Ground.isRoad).length, of: 20 }]
            case "city": return [people(250), one("A Hospital", "hospital"), one("Power", "turbine", "solar", "powerhouse"), one("A Town Hall", "townhall")]
            case "country": return [{ text: "Settlements that are joined", has: this.towns.filter(t => t.way !== undefined).length, of: 3 }]
        }
    }
    private grow(out: Passed): void {
        for (let a = Age.next(this.age); a && this.needs(a).every(n => n.has >= n.of); a = Age.next(a)) {
            const age = a
            this.change(l => { l.age = age; l.coins = Math.min(most, l.coins + Age.gift(age)) })
            out.age = a; out.coins += Age.gift(a)
        }
    }
    get lawRoom(): number { const n = this.levelOf("townhall"); return n === 0 ? 0 : 1 + div(n, 2) }
    toggle(l: Law): void {
        if (this.laws.has(l)) { this.change(x => { x.laws.delete(l) }); return }
        if (this.laws.size >= this.lawRoom) refuse(no("laws"))
        this.change(x => { x.laws.add(l) })
    }
    /** For pictures and tests. */
    grant(coins = 0, stone = 0, honey = 0): void { this.change(l => { l.coins += coins }); this.giveBack({ stone, honey }) }
    /** How modern the roads are: earth, cobbles, asphalt. */
    get roads(): number { return Math.min(2, Math.max(0, Age.number(this.age) - 1)) }

    /** After something was sold: nobody lives, drives or rules where nothing stands. */
    private tidy(): void {
        if (!this.life) return
        const room = this.lawRoom, people = Math.max(0, this.homes - Duty.homes("keep", 1)), ids = new Set(this.base.buildings.map(b => b.id))
        this.change(l => {
            l.people = Math.min(l.people, people)
            // What is on the way comes back unsold
            for (const r of l.routes) if (!ids.has(r.from)) l.set(r.gives, Math.min(most, l.get(r.gives) + r.load))
            l.routes = l.routes.filter(r => ids.has(r.from))
            for (const x of [...l.laws].sort((a, b) => Law.number(b) - Law.number(a))) if (l.laws.size > room) l.laws.delete(x)
        })
    }
    /** Life goes on in steps of ten seconds, so that it comes out the same however often it is looked at. */
    private live(seconds: number, out: Passed): void {
        if (!this.life && !this.base.buildings.some(b => Kind.isWorld(b.kind))) return
        const all = (this.life?.rest ?? 0) + seconds, beats = Math.trunc(all / beat)
        // At most the last number before ten
        this.change(l => { l.rest = Math.max(0, Math.min(beat - 2 ** -49, all - beats * beat)) })
        if (beats <= 0) return
        const c = new Census(this.base)
        // Roads do not change on the way, so they are followed once
        const open = new Set<number>()
        if (this.routes.length > 0 || this.towns.some(t => t.way !== undefined)) for (const b of this.base.buildings) { const w = Lane.of(b.kind); if (w && leads(this.base, b, w)) open.add(b.id) }
        for (let n = 0; n < beats; n++) this.beat(c, open, out)
        this.grow(out)
    }
    private beat(c: Census, open: ReadonlySet<number>, out: Passed): void {
        const pace = this.paceOf(c), n = this.people, joy = this.joyOf(c), l = this.life ?? new Life(), came = (g: Goods, k: number) => { out.goods[g] = (out.goods[g] ?? 0) + k }
        // Meals, from what there is most of
        const eaten = l.hunger + div(n * (100 + this.lawful("hunger")), 10), foods = Goods.allCases.filter(Goods.isFood), hadAny = foods.some(g => l.get(g) > 0)
        let meals = div(eaten, 1000)
        l.hunger = eaten % 1000
        while (meals > 0) {
            const g = foods.reduce((a, b) => l.get(b) > l.get(a) ? b : a)
            if (l.get(g) <= 0) break
            l.add(g, -1); meals--
        }
        l.isFed = hadAny && meals === 0
        if (c.steam > 0 && l.get("coal") > 0) { const rest = Math.max(0, l.get("coal") * 1000 + l.part("coal") - c.steam * 6); l.set("coal", div(rest, 1000)); l.setPart("coal", rest % 1000) }
        for (const r of Recipe.all) {
            const g = r.makes, makes = c.makes[Goods.number(g)]
            if (makes <= 0) continue
            const all = l.part(g) + div(makes * pace * 10, 6), whole = div(all, 1000), made = Math.min(whole, r.uses.length === 0 ? most : Math.min(...r.uses.map(u => l.get(u))), Math.max(0, c.room - l.get(g)))
            l.setPart(g, made < whole ? 0 : all % 1000)
            for (const u of r.uses) l.add(u, -made)
            if (made > 0) { l.add(g, made); came(g, made) }
        }
        // Halfway they come by themselves, and beyond it where there is food
        const top = l.isFed ? c.homes : div(c.homes + 1, 2)
        if (n < top) l.people += Math.min(top - n, div(Math.max(1, div((top - n) * (100 + joy), 6000)) * (100 + this.lawful("guests")), 100))
        if (c.market > 0) {
            const all = l.pennies + div(n * (50 + joy) * (4 + c.market) * (100 + this.lawful("coins")), 1000), coins = div(all, 1000)
            l.pennies = all % 1000; l.coins = Math.min(most, l.coins + coins); out.coins += coins
        }
        for (const g of Goods.allCases) if (l.mood(g) !== 0) l.setMood(g, l.mood(g) - Math.sign(l.mood(g)))
        this.drive(l, c, open, out, came)
        this.life = l.isEmpty ? undefined : l
    }
    /** Coins the Market earns in a minute by itself. */
    get coinFlow(): number { const c = new Census(this.base); return c.market === 0 ? 0 : div(div(this.people * (50 + this.joyOf(c)) * (4 + c.market) * (100 + this.lawful("coins")), 1000) * 6, 1000) }

    // MARK: The Market

    /** Coins for that many of them at the Market now. */
    pays(g: Goods, n: number): number { return div(Goods.value(g) * n * (100 + this.mood(g)), 100) }
    asks(g: Goods, n: number): number { return div(Goods.value(g) * n * (100 + this.mood(g)) * 3 + 199, 200) }
    /** More or less than usual, in hundredths. */
    mood(g: Goods): number { return this.life?.mood(g) ?? 0 }
    whyNotSellGoods(g: Goods, n: number): Refusal | undefined { return this.levelOf("market") === 0 ? no("market") : n <= 0 ? no("unknown") : this.have(g) < n ? { is: "goods", goods: g, n: n - this.have(g) } : undefined }
    whyNotBuyGoods(g: Goods, n: number): Refusal | undefined {
        if (this.levelOf("market") === 0) return no("market")
        if (n <= 0 || n > most / 1000) return no("unknown")
        if (this.have(g) + n > this.goodsRoom) return no("goodsRoom")
        return this.whyNotCoins(this.asks(g, n))
    }
    /** The more is sold, the less is paid for the next, until some time has gone by. */
    sellGoods(g: Goods, n: number): void {
        refuse(this.whyNotSellGoods(g, n))
        const all = this.pays(g, n)
        this.change(l => { l.add(g, -n); l.coins = Math.min(most, l.coins + all); l.setMood(g, Math.max(-Market.mood, l.mood(g) - Math.max(1, div(n, 5)))) })
    }
    buyGoods(g: Goods, n: number): void {
        refuse(this.whyNotBuyGoods(g, n))
        const all = this.asks(g, n)
        this.change(l => { l.add(g, n); l.coins -= all; l.setMood(g, Math.min(Market.mood, l.mood(g) + Math.max(1, div(n, 5)))) })
    }
    private whyNotCoins(n: number): Refusal | undefined { return this.coins < n ? { is: "coins", n: n - this.coins } : undefined }
    private whyNotCost(c: Cost): Refusal | undefined { return this.whyNotPay(c.price) ?? this.whyNotCoins(c.coins) }
    private payCost(c: Cost): void { refuse(this.whyNotCost(c)); this.pay(c.price); this.change(l => { l.coins -= c.coins }) }

    // MARK: Routes

    get routes(): readonly Route[] { return this.life?.routes ?? [] }
    vehicle(id: number): Vehicle | undefined { const b = this.base.building(id); return b && Vehicle.of(b.kind, b.level) }
    /** How many vehicles a building has. */
    vehicles(id: number): number { const b = this.base.building(id); return b && Lane.of(b.kind) ? 1 + div(b.level, 2) : 0 }
    /** `wants` undefined: coins. */
    whyNotSend(from: number, village: number, gives: Goods, wants: Goods | undefined): Refusal | undefined {
        const b = this.base.building(from), w = b && Lane.of(b.kind)
        if (!b || !w || this.starCount(village) === 0 || gives === wants) return no("unknown")
        if (!leads(this.base, b, w)) return { is: "way", way: w }
        return this.routes.filter(r => r.from === from).length < this.vehicles(from) ? undefined : no("routes")
    }
    send(from: number, village: number, gives: Goods, wants: Goods | undefined): number {
        refuse(this.whyNotSend(from, village, gives, wants))
        const id = (this.life?.lastRoute ?? 0) + 1
        this.change(l => { l.lastRoute = id; l.routes.push({ id, from, village, gives, wants, left: 0, whole: 0, load: 0 }) })
        return id
    }
    /** What is on the way comes back unsold. */
    stop(route: number): void {
        const r = this.routes.find(r => r.id === route)
        if (r) this.change(l => { l.routes = l.routes.filter(x => x.id !== route); l.set(r.gives, Math.min(most, l.get(r.gives) + r.load)) })
    }
    /** Seconds there and back. */
    journey(from: number, village: number): number {
        const v = this.vehicle(from)
        if (!v) return 0
        const stable = v === "cart" || v === "wagon" ? 100 - 5 * this.levelOf("stable") : 100
        return Math.max(10, div(div(div((120 + 10 * village) * 100, Vehicle.speed(v)) * stable, 100), 10) * 10)
    }
    /** What a full load of it brings there: so many of what is wanted, or coins. */
    gain(gives: Goods, load: number, village: number, wants: Goods | undefined): number {
        const v = Campaign.villages[village - 1]
        if (!v) return 0
        const coins = div(Goods.value(gives) * load * v.pays(gives), 100)
        return wants ? div(coins * 100, Goods.value(wants) * v.asks(wants)) : coins
    }
    /** Nobody leaves for what has no room at home. A load that is larger than the whole store goes when the store is half empty. */
    private hasRoom(r: Route, v: Vehicle, have: number, room: number): boolean { const free = room - have; return !r.wants || free >= this.gain(r.gives, Vehicle.cargo(v), r.village, r.wants) || free * 2 >= Math.max(1, room) }
    /** It stands at home because what it would bring has no room. */
    isFull(r: Route): boolean { const v = this.vehicle(r.from); return v !== undefined && r.left === 0 && this.have(r.gives) >= Vehicle.cargo(v) && !this.hasRoom(r, v, r.wants ? this.have(r.wants) : 0, this.goodsRoom) }
    private drive(l: Life, c: Census, open: ReadonlySet<number>, out: Passed, came: (g: Goods, n: number) => void): void {
        for (const r of l.routes) {
            if (r.left > 0 && --r.left === 0) {
                let coins = this.gain(r.gives, r.load, r.village, r.wants)
                if (r.wants) {
                    const n = Math.min(coins, Math.max(0, c.room - l.get(r.wants)))
                    l.add(r.wants, n); came(r.wants, n)
                    // What finds no room any more is sold on the way
                    coins = (coins - n) * Goods.value(r.wants)
                }
                l.coins = Math.min(most, l.coins + coins); out.coins += coins
                r.load = 0; r.whole = 0
            }
            // A full load or nothing, so that no train carries a single egg
            const v = r.left === 0 && open.has(r.from) ? this.vehicle(r.from) : undefined
            if (v && l.get(r.gives) >= Vehicle.cargo(v) && this.hasRoom(r, v, r.wants ? l.get(r.wants) : 0, c.room)) {
                l.add(r.gives, -Vehicle.cargo(v))
                r.load = Vehicle.cargo(v); r.whole = div(this.journey(r.from, r.village), beat); r.left = r.whole
            }
        }
        if (!l.towns.some(t => t.way)) return
        const lanes = new Set(this.base.buildings.filter(b => open.has(b.id)).map(b => Lane.of(b.kind)))
        for (const t of l.towns) if (t.way && lanes.has(t.way)) for (const g of Site.makes(t.site)) {
            const all = l.part(g) + div(Duty.makes(t.level) * Lane.share(t.way) * 10, 6), n = Math.min(div(all, 1000), Math.max(0, c.room - l.get(g)))
            l.setPart(g, all % 1000)
            if (n > 0) { l.add(g, n); came(g, n) }
        }
    }

    // MARK: Settlements

    get towns(): readonly Town[] { return this.life?.towns ?? [] }
    town(s: Site): Town | undefined { return this.towns.find(t => t.site === s) }
    /** Everybody in the whole country. */
    get allPeople(): number { return this.towns.reduce((n, t) => n + Town.people(t), this.people) }
    whyNotFound(s: Site): Refusal | undefined { return this.town(s) ? no("count") : this.whyNotCost(Site.price(s, 1)) }
    found(s: Site): void { refuse(this.whyNotFound(s)); this.payCost(Site.price(s, 1)); this.change(l => { l.towns.push({ site: s, level: 1, way: undefined }) }) }
    whyNotRaiseTown(s: Site): Refusal | undefined { const t = this.town(s); return !t ? no("town") : t.level >= Rules.top ? no("top") : this.whyNotCost(Site.price(s, t.level + 1)) }
    raiseTown(s: Site): void { refuse(this.whyNotRaiseTown(s)); this.payCost(Site.price(s, this.town(s)!.level + 1)); this.town(s)!.level += 1 }
    private hasWay(w: Lane): boolean { return this.base.buildings.some(b => b.kind === Lane.kind(w) && leads(this.base, b, w)) }
    whyNotJoin(s: Site, w: Lane): Refusal | undefined { const t = this.town(s); return !t ? no("town") : t.way === w ? no("count") : !this.hasWay(w) ? { is: "way", way: w } : this.whyNotCost(Site.wayPrice(s, w)) }
    /** What it makes comes home only while a way leads there, and the building at its end stands. */
    isJoined(t: Town): boolean { return t.way !== undefined && this.hasWay(t.way) }
    /** A new way takes the place of the old one. */
    join(s: Site, w: Lane): void { refuse(this.whyNotJoin(s, w)); this.payCost(Site.wayPrice(s, w)); this.town(s)!.way = w }

    // MARK: Is it possible?

    /** Ask this of every village that was read from a file. */
    get isSound(): boolean {
        const count = (n: number) => isIn(n, 0, most), time = (t: number) => isIn(t, 0, 1e6), part = (n: number) => isIn(n, 0, 1), f = this.festival, b = this.base
        if (f && !(isIn(f.week, 0, Festival.lastWeek) && count(f.startingStars) && count(f.startingHolds) && isIn(f.raids, 0, Festival.goals[0]) && [...f.claimed].every(n => Festival.goals[n] !== undefined))) return false
        if (!b.isSound || !b.isLevel(this.level) || !Kind.allCases.every(k => !Kind.isSingle(k) || b.count(k) <= 1) || !(["quarry", "hive", "green", "drill"] as Kind[]).every(k => b.count(k) > 0) || !count(this.stone) || !count(this.honey)
            || !part(this.stonePart) || !part(this.honeyPart) || this.nextID < Math.max(0, ...b.buildings.map(x => x.id)) || this.nextID >= most
            || this.ranks.length !== Troop.allCases.length || !this.ranks.every(r => isIn(r, 1, this.topRank)) || !this.army.isSound || !this.last.isSound || this.army.room > this.troopRoom || this.army.helpRoom > this.helpRoom
            || this.stars.length > Campaign.villages.length || !this.stars.every(s => isIn(s, 0, 7)) || !count(this.battles) || !time(this.untilAttack) || !isIn(this.heat, 25, Realm.mostHeat) || !count(this.held) || !count(this.fell) || !Number.isFinite(this.seen ?? 0) || this.life?.isSound === false) return false
        // Troops that nobody can train yet
        if (!Troop.allCases.every(t => this.army.get(t) === 0 || this.knows(t))) return false
        const busy = new Set<number>()
        let troops = 0
        for (const j of this.jobs) {
            if (!time(j.whole) || !Number.isFinite(j.left) || j.left > j.whole) return false
            if (j.what.is === "building") {
                const x = b.building(j.what.id)
                if (!x || busy.has(x.id) || x.level >= (x.kind === "keep" ? Rules.top : Kind.top(x.kind, this.level))) return false
                busy.add(x.id)
            } else { troops++; if (!this.knows(j.what.troop) || this.ranks[Troop.number(j.what.troop)] >= this.topRank) return false }
        }
        if (!isIn(this.hands?.hired ?? 0, 0, Realm.mostCrews - 2) || !count(this.worksDone) || busy.size > this.crews || troops > 1) return false
        const l = this.life
        if (l && !(l.people <= Math.max(0, this.homes - Duty.homes("keep", 1)) && l.laws.size <= this.lawRoom && l.routes.every(r => { const x = b.building(r.from); return x !== undefined && Lane.of(x.kind) !== undefined })
            // No more on the way than its buildings have vehicles: a file from elsewhere could hold any number
            && l.routes.length <= b.buildings.reduce((n, x) => n + this.vehicles(x.id), 0))) return false
        const r = this.raid
        if (!r) return true
        const away = r.replay.setup.army
        return Target.isSound(r.target) && isIn(r.replay.step, 0, Rules.longest) && (this.attack ?? r.replay).isSound && (r.target.is === "home" || (away.room + this.army.room <= this.troopRoom && away.helpRoom + this.army.helpRoom <= this.helpRoom))
    }

    // MARK: The Elder

    /** One sensible next step. */
    get advice(): Hint {
        const b = this.base, name = (k: Kind) => Kind.name(k), has = (k: Kind) => b.places(k).length > 0
        // Only what the Keep provides for: whoever wants more knows why
        const can = (k: Kind) => this.extra(k) === 0 && !this.whyNotBuild(k), hint = (what: Advice, text: string): Hint => ({ what, text })
        if (b.count("nest") === 0) {
            if (!has("nest")) return this.whyNotEnlarge ? hint({ is: "wait" }, "There is no room for an Arrow Nest. Sell something, or save for more land.") : hint({ is: "land" }, "There is no room for an Arrow Nest. Buy more land.")
            return can("nest") ? hint({ is: "build", kind: "nest" }, "Build an Arrow Nest, so that the village can defend itself.") : hint({ is: "wait" }, `Save ${Kind.price("nest", 1).stone} stone for an Arrow Nest.`)
        }
        if (!this.army.canFight && this.honey >= Troop.price("spear")) return hint({ is: "train" }, "Train some troops at the Muster Green. A raid brings more than any quarry.")
        for (const k of ["stoneyard", "cellar", "smithy", "hut", "green", "works", "thrower", "quarry", "hive", "nest", "gunpost", "bramble", "sunglass", "kite", "rockets", "shock"] as Kind[]) if (can(k)) {
            if (has(k)) return hint({ is: "build", kind: k }, `Time for a new ${name(k)}. ${Kind.about(k)}`)
            if (!this.whyNotEnlarge) return hint({ is: "land" }, `There is no room for a new ${name(k)}. Buy more land.`)
        }
        if (b.walls.size + 8 <= Kind.count("wall", this.level) && this.stone >= 40 && has("wall")) return hint({ is: "build", kind: "wall" }, "Set some walls. They keep walkers under your nests for longer.")
        const world = this.level >= 2 ? this.worldAdvice : undefined
        if (world) return world
        // The Drill Yard and greens first, then what is lowest; the Keep when most is done
        const raisable = b.buildings.filter(x => x.kind !== "keep" && !this.whyNotRaise(x.id)), waiting = b.buildings.filter(x => x.kind !== "keep" && x.level < Kind.top(x.kind, this.level) && !this.job(x.id))
        const up = (x: Building) => hint({ is: "raise", n: x.id }, `Raise the ${name(x.kind)} to level ${x.level + 1}.`), first = raisable.find(x => x.kind === "drill" || x.kind === "works") ?? raisable.find(x => x.kind === "green")
        if (first) return up(first)
        if (!this.whyNotRaiseWalls && b.walls.size > 10) return hint({ is: "walls" }, `Raise your walls to level ${b.wallLevel + 1}.`)
        const t = Troop.allCases.find(t => !this.whyNotRaiseTroop(t) && this.army.get(t) > 0), keep = b.buildings.find(x => x.kind === "keep")
        if (t) return hint({ is: "smith" }, `The Smithy can make your ${Troop.name(t)} better.`)
        if (waiting.length * 2 <= b.buildings.length && keep && !this.whyNotRaise(keep.id)) return hint({ is: "raise", n: keep.id }, `Raise the Keep to level ${keep.level + 1}. Everything else may then be raised higher, too.`)
        const order = (x: Building, y: Building) => x.level - y.level || Number(Kind.isDefence(y.kind)) - Number(Kind.isDefence(x.kind)) || x.id - y.id
        if (raisable.length > 0) return up(raisable.reduce((a, x) => order(x, a) < 0 ? x : a))
        const n = this.nextVillage
        if (n && this.army.canFight) return hint({ is: "raid", n }, `Raid ${Campaign.villages[n - 1].name}. ${Campaign.villages[n - 1].word}`)
        if (this.army.canFight) return hint({ is: "raid", n: 0 }, "Raid a village without end. The loot builds the rest.")
        return hint({ is: "wait" }, "Quarries and hives are at work. Have a look round.")
    }
    /** What the village beyond the fortress needs next. Undefined when nothing of it can be paid for just now. */
    private get worldAdvice(): Hint | undefined {
        const b = this.base, can = (k: Kind) => this.extra(k) === 0 && !this.whyNotBuild(k) && b.places(k).length > 0
        const first = (...list: [Kind, string][]): Hint | undefined => { for (const [kind, text] of list) if (b.count(kind) === 0 && can(kind)) return { what: { is: "build", kind }, text }; return undefined }
        const start = first(["woodcutter", "Build a Woodcutter. Wood is the beginning of everything beyond the fortress."], ["house", "Build a House. Where people live, work is done."], ["farm", "Lay out a Field. People come where there is food."],
            ["orchard", "Plant an Orchard. Fruit can be eaten at once."], ["claypit", "Dig a Clay Pit, for the bricks of a town."])
        if (start) return start
        if (this.workPlaces > this.people && can("house")) return { what: { is: "build", kind: "house" }, text: "There is more work than people. Build another House." }
        return first(["mill", "Build a Mill, and then a Bakery: grain alone cannot be eaten."], ["bakery", "Build a Bakery, so that there is bread."], ["well", "Build a Well. Fresh water makes people glad."], ["brickworks", "Build a Brickworks. A town is made of bricks."],
            ["market", "Build a Market. People buy there what is left over, and pay with coins."],
            ...Goods.allCases.filter(g => this.have(g) === 0).map((g): [Kind, string] => [Recipe.making(g).kind, `You have no ${Goods.name(g).toLowerCase()} yet. ${Recipe.from(g)}`]),
            ["depot", "Build a Depot, and lay a road from it to the edge of the land. Then carts can trade."], ["park", "Lay out a Park. Everybody likes one."], ["school", "Build a School. Who learned something works better."],
            ["hospital", "Build a Hospital. A city needs one."], ["turbine", "Build a Wind Turbine. With power, everything goes faster."], ["townhall", "Build a Town Hall, and give your country its laws."])
    }
}

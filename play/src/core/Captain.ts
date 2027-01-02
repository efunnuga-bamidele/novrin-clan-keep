import type { Base } from "./Base.ts"
import { Battle, Setup, type Fighter, type Piece } from "./Battle.ts"
import { Army, Kind, Troop, div, type Help } from "./Rules.ts"

type Mix = readonly (readonly [Troop, number])[]
/** What a Keep of some level can bring to a raid when everything is built and raised as far as it goes. */
export class Force {
    room: number
    yard: number
    works: number
    rank: number
    helps: number
    helpLevel: number
    /** Raiders who come to a village have everything; what a Keep alone provides for is less. */
    isModern = false
    constructor(f: { room: number, yard: number, works?: number, rank: number, helps: number, helpLevel: number }) { this.room = f.room; this.yard = f.yard; this.works = f.works ?? 0; this.rank = f.rank; this.helps = f.helps; this.helpLevel = f.helpLevel }
    static keep(level: number, isModern = false): Force {
        const helpLevel = Kind.top("hut", level)
        const f = new Force({ room: Kind.count("green", level) * Kind.room(level), yard: Kind.top("drill", level), works: level >= Kind.first("works") ? Kind.top("works", level) : 0, rank: level, helps: level >= Kind.first("hut") ? Kind.helpRoom(helpLevel) : 0, helpLevel })
        f.isModern = isModern
        return f
    }
    /** The Keep has no say in an Air Base, a Hospital and a Toolmaker, so what they bring is not counted on, but raiders may have it. */
    knows(t: Troop): boolean {
        switch (Troop.school(t)) {
            case "drill": return Troop.yard(t) <= this.yard
            case "works": return Troop.yard(t) <= this.works
            default: return this.isModern && this.rank >= (t === "engineer" ? 4 : t === "medic" ? 5 : t === "copter" ? 6 : 7)
        }
    }
    get ranks(): number[] { return Troop.allCases.map(() => this.rank) }

    /** Shares of the room, in hundredths. Troops that are not there yet are replaced by simpler ones. */
    static readonly mixes: readonly Mix[] = [
    [["bull", 35], ["spear", 18], ["slinger", 25], ["ram", 10], ["herb", 12]],
    [["bull", 45], ["storm", 30], ["ram", 10], ["herb", 15]],
    [["owl", 100]],
    [["spear", 45], ["slinger", 35], ["ram", 20]],
    [["bull", 40], ["slinger", 45], ["herb", 15]],
    [["owl", 55], ["bull", 30], ["slinger", 15]],
    [["bull", 30], ["spear", 30], ["magpie", 15], ["ram", 12], ["storm", 13]],
    [["gunner", 35], ["bull", 35], ["ram", 10], ["storm", 10], ["herb", 10]],
    [["robot", 50], ["gunner", 28], ["ram", 8], ["herb", 14]],
    [["drone", 60], ["robot", 40]],
    [["tank", 30], ["robot", 35], ["storm", 20], ["herb", 15]],
    ]
    /** What raiders bring besides. */
    static readonly modernMixes: readonly Mix[] = [
    [["copter", 55], ["jet", 45]],
    [["robot", 40], ["gunner", 35], ["medic", 15], ["engineer", 10]],
    [["tank", 45], ["jet", 30], ["medic", 15], ["engineer", 10]],
    [["bull", 45], ["storm", 28], ["medic", 15], ["engineer", 12]],
    ]
    get mixes(): readonly Mix[] { return this.isModern ? [...Force.mixes, ...Force.modernMixes] : Force.mixes }
    private known(t: Troop): Troop {
        if (this.knows(t)) return t
        switch (t) {
            case "robot": return this.known("bull")
            case "drone": return this.known("owl")
            case "tank": return this.known("robot")
            case "copter": case "jet": return this.known("drone")
            case "medic": return this.known("herb")
            case "engineer": return this.known("ram")
            case "bull": case "ram": case "owl": return "spear"
            default: return "slinger"
        }
    }
    army(mix: number, wanted: readonly Help[] = ["balm", "roots", "ward"]): Army {
        const a = new Army(), all = this.mixes
        for (const [t, share] of all[mix % all.length]) { const k = this.known(t); a.add(k, div(div(this.room * share, 100), Troop.room(k))) }
        // What is left over
        for (const t of ["ram", "slinger"] as const) if (this.knows(t)) while (a.room + Troop.room(t) <= this.room) { a.add(t, 1); if (t === "ram") break }
        for (let n = 0; n < this.helps; n++) a.add(wanted[n % wanted.length], 1)
        return a
    }
}

/** `side`: one of sixteen directions; `width`: how broad the front is, in squares. */
export type Plan = { side: number, width: number }
export type Place = { x: number, y: number }
/** Sixteen directions, in thousandths. */
const directions: readonly (readonly [number, number])[] = [[1000, 0], [924, 383], [707, 707], [383, 924], [0, 1000], [-383, 924], [-707, 707], [-924, 383], [-1000, 0], [-924, -383], [-707, -707], [-383, -924], [0, -1000], [383, -924], [707, -707], [924, -383]]
const isNear = (f: Fighter, g: Fighter, r: number): boolean => (f.x - g.x) * (f.x - g.x) + (f.y - g.y) * (f.y - g.y) <= r * r

/** The automatic player. It sees what a player sees, and gives only orders a player could give. */
export class Captain {
    private waiting: { step: number, troop: Troop, place: Place }[] = []
    private sent = 0
    private nextLook = 60

    constructor(plan: Plan, army: Army, battle: Battle) {
        const w = Math.max(1, plan.width), half = Math.max(1, div(w, 2))
        const row = (t: Troop, count: number, from: number, every: number, width: number, side = plan.side) => {
            for (let n = 0; n < count; n++) {
                // From the middle outwards and back
                const across = count < 2 ? 0 : div(n * 2 * width * 1000, count - 1) - width * 1000, p = Captain.edge(battle, side, across)
                if (p) this.waiting.push({ step: from + n * every, troop: t, place: p })
            }
        }
        const n = (t: Troop) => army.get(t), scouts = Math.min(n("spear"), Math.max(2, div(n("spear"), 4))), isBehind = n("robot") + n("bull") + n("tank") > 0
        row("robot", n("robot"), 0, 5, w)
        row("tank", n("tank"), 0, 8, w)
        row("bull", n("bull"), 0, 4, w)
        row("spear", scouts, 6, 3, w)
        row("ram", div(n("ram") + 1, 2), 36, 10, half)
        row("herb", n("herb"), 44, 6, half)
        row("spear", n("spear") - scouts, 64, 2, w)
        row("slinger", n("slinger"), 80, 2, w)
        row("gunner", n("gunner"), 80, 3, w)
        row("storm", n("storm"), 90, 6, w)
        row("owl", n("owl"), n("bull") > 0 ? 160 : 0, 3, w)
        row("drone", n("drone"), n("robot") + n("bull") > 0 ? 160 : 0, 2, w)
        row("jet", n("jet"), isBehind ? 140 : 0, 4, w)
        row("copter", n("copter"), isBehind ? 160 : 0, 3, w)
        row("engineer", n("engineer"), 30, 5, half)
        row("medic", n("medic"), 50, 6, half)
        row("ram", div(n("ram"), 2), 150, 14, half)
        row("magpie", n("magpie"), 260, 2, w, (plan.side + 8) % 16)
        // Equals stay in the order of the rows, as the Mac's sorting leaves them
        this.waiting.sort((a, b) => a.step - b.step || Troop.number(a.troop) - Troop.number(b.troop))
    }
    /** The landing place nearest to the village in a direction, some way to the side. */
    static edge(b: Battle, side: number, across: number): Place | undefined {
        const [dx, dy] = directions[((side % 16) + 16) % 16]
        let found: Place | undefined
        for (const shift of [0, 1, 2, 3, 4, 6, 8, 10]) {
            const a = across > 0 ? Math.max(0, across - shift * 1000) : Math.min(0, across + shift * 1000)
            for (let t = 23_000 + b.setup.base.grown * 3000; t > 0; t -= 250) {
                const x = 16_000 + div(dx * t - dy * a, 1000), y = 16_000 + div(dy * t + dx * a, 1000)
                if (b.grid.containsPlace(x, y)) { if (b.canLand(x, y)) found = { x, y }; else break }
            }
            if (found) return found
        }
        return undefined
    }

    /** Gives the orders for this moment. */
    lead(b: Battle): void {
        while (this.sent < this.waiting.length && this.waiting[this.sent].step <= b.step) { const w = this.waiting[this.sent++]; b.give({ is: "land", troop: w.troop }, w.place.x, w.place.y) }
        if (b.step < this.nextLook || b.left.helpRoom === 0) return
        this.nextLook = b.step + 10
        const all = b.fighters.filter(f => f.isUp), walkers = all.filter(f => !f.flies)
        const near = (f: Fighter, list: Fighter[], r: number) => { let n = 0; for (const g of list) if (isNear(f, g, r)) n++; return n }
        if (b.left.get("roots") > 0) {
            const f = walkers.find(f => !f.isMoving && near(f, walkers, 2500) >= Math.min(4, Math.max(1, div(walkers.length, 2))))
            // A wall right beside them, on the way to the middle
            let wall: Piece | undefined, best = Infinity
            if (f) for (const p of b.pieces) if (p.kind === "wall" && p.isUp && Math.abs(p.midX - f.x) + Math.abs(p.midY - f.y) < 3000) { const d = Math.abs(p.midX - 16_000) + Math.abs(p.midY - 16_000); if (d < best) { best = d; wall = p } }
            if (wall) { b.give({ is: "help", help: "roots" }, wall.midX, wall.midY); return }
        }
        if (b.left.get("balm") + b.left.get("ward") === 0 || all.length === 0) return
        let f = all[0], most = near(f, all, 2600)
        for (const g of all) { const n = near(g, all, 2600); if (n > most) { most = n; f = g } }
        if (most * 4 < all.length || b.circles.some(c => c.help !== "roots" && Math.abs(c.x - f.x) + Math.abs(c.y - f.y) < 3000)) return
        let now = 0, full = 0
        for (const g of all) if (isNear(f, g, 2600)) { now += g.health; full += g.most }
        if (b.left.get("ward") > 0 && now * 100 < full * 85) b.give({ is: "help", help: "ward" }, f.x, f.y)
        else if (b.left.get("balm") > 0 && now * 100 < full * 65) b.give({ is: "help", help: "balm" }, f.x, f.y)
    }

    /** A whole battle by the automatic player. */
    static fight(setup: Setup, plan: Plan): Battle {
        const b = new Battle(setup), c = new Captain(plan, setup.army, b)
        while (!b.isOver) { c.lead(b); if (!b.isOver) b.advance() }
        return b
    }
    /** Everything at once in one place, and then only looking on. */
    static drop(setup: Setup, x: number, y: number): Battle {
        const b = new Battle(setup)
        for (const t of Troop.allCases) for (let n = setup.army.get(t); n > 0; n--) b.give({ is: "land", troop: t }, x, y)
        while (!b.isOver) b.advance()
        return b
    }
    /** A landing place in one of sixteen directions, right before the village. */
    static spot(base: Base, side: number): Place | undefined { return Captain.edge(new Battle(new Setup(base, new Army(), Troop.allCases.map(() => 1), 1)), side, 0) }
}

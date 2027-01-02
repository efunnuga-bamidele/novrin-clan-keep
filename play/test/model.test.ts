import assert from "node:assert/strict"
import { afterEach, beforeEach, mock, test } from "node:test"
import { Spot } from "../src/core/Base.ts"
import { Battle, Player, type Event, type Outcome, type Replay } from "../src/core/Battle.ts"
import { Captain } from "../src/core/Captain.ts"
import { Realm } from "../src/core/Realm.ts"
import { Kind, Rules, Troop } from "../src/core/Rules.ts"
import { Saved } from "../src/core/Saved.ts"
import { Chronicle, Settings } from "../src/core/Settings.ts"
import type { Sound } from "../src/core/Sounds.ts"
import type { ImportedFile, Shell, ShellEvents } from "../src/shell.ts"
import { AppModel } from "../src/ui/AppModel.ts"
import type { Choice, FieldLook, FieldView, Fight, FightKind, Key, Page, Status } from "../src/ui/Ports.ts"
import { Iso } from "../src/view/View.ts"

// MARK: Stand-ins

class Battlefield implements Fight {
    kind: FightKind; page: Page; title: string; whole: Replay | undefined; length = Rules.longest; battle: Battle
    before = []; part = 0; status: Status; choice: Choice | undefined; isPaused = false; speed = 1; isBegun = false; report = undefined; isDone = false
    player: Player | undefined
    constructor(kind: FightKind, page: Page, title: string, battle: Battle, whole?: Replay, from = 0) {
        this.kind = kind; this.page = page; this.title = title; this.battle = battle; this.whole = whole
        if (whole) { const end = new Player(whole); end.go(Rules.longest); this.length = Math.max(1, end.battle.step); this.go(from); this.isBegun = true }
        else { this.isBegun = battle.step > 0 || battle.orders.length > 0; const troop = Troop.allCases.find(t => battle.left.get(t) > 0); this.choice = troop && { is: "troop", troop } }
        this.status = this.now()
    }
    get isLive() { return !this.player }
    get isAtEnd() { return this.player?.isAtEnd ?? this.battle.isOver }
    get isRunning() { return this.isBegun && !this.isPaused && !this.battle.isOver && !this.isAtEnd && !this.isDone }
    private now(): Status { const b = this.battle; return { left: b.left.copy(), seconds: Math.ceil(b.secondsLeft), outcome: b.outcome as Outcome, isOver: b.isOver, onField: 0, step: b.step } }
    look() { this.status = this.now() }
    pass(seconds: number, happened: (e: readonly Event[], b: Battle) => void) {
        for (let n = Math.round(seconds * Rules.second * this.speed); n > 0 && this.isRunning; n--) { if (this.player) this.player.advance(); else this.battle.advance(); happened(this.battle.events, this.battle) }
        this.look()
    }
    give(...o: Parameters<Battle["give"]>) { if (!this.isLive) return "over" as const; const r = this.battle.give(...o); if (!r) this.isBegun = true; return r }
    go(step: number) { this.player = new Player(this.whole!); this.player.go(step); this.battle = this.player.battle; this.isDone = false; this.look() }
}
const fights = { live: (k: FightKind, p: Page, t: string, b: Battle) => new Battlefield(k, p, t, b), replayed: (k: FightKind, p: Page, t: string, r: Replay, from = 0) => new Battlefield(k, p, t, new Battle(r.setup), r, from) }

/** A device: its files outlive the app. */
class Place {
    files = new Map<string, string>()
    cannotWrite = false
    cannotRead = ""
    dialog: ImportedFile | null = null
    exports: string[] = []
    time = 1_800_000_000
    beat = 0
    kind: Shell["kind"] = "desktop"
    async model(change?: (r: Realm) => void) {
        const place = this, on: ShellEvents = {}, asked: Sound[] = [], fronts: boolean[] = [], looks: FieldLook[] = [], calls: string[] = []
        const shell: Shell & { inFront: boolean } = {
            kind: this.kind, version: "1", insets: { top: 0, right: 0, bottom: 0, left: 0 }, inFront: false, on,
            read: async n => { if (n === place.cannotRead) throw new Error("EBUSY"); return place.files.get(n) ?? null },
            write: async (n, t) => { if (place.cannotWrite) throw new Error("The disk is full"); place.files.set(n, t) },
            list: async () => [...place.files.keys()],
            setAside: async n => { const t = place.files.get(n); if (t === undefined) return null; place.files.delete(n); place.files.set(`aside ${n}`, t); return `aside ${n}` },
            exportFile: async (_, t) => { place.exports.push(t); return true }, importFile: async () => place.dialog, isTest: false, remove: async () => {}, leaveFullScreen: async () => false,
        }
        let isFighting = false
        const note = (what: string) => () => { calls.push(what) }
        const field = {
            field: { get isFighting() { return isFighting }, begin: () => { isFighting = true }, end: () => { isFighting = false }, draw() {}, happen() {}, showBorder() {}, isCalm: () => false, onFrame: undefined, onDressed: undefined },
            isWide: false, isBusy: false, isAlive: false, show: (l: FieldLook) => { looks.push(l) }, fit: note("fit"), zoom() {}, look() {}, reveal: note("reveal"), give: () => {}, viewPoint: (x: number, y: number) => Iso.point(x, y), drawAhead: note("drawAhead"), check() {}, rest() {}, takeKeys() {},
            takesRows: () => false, places: () => [], title: () => "",
        } as unknown as FieldView
        const player = { touched() {}, front: (is: boolean) => { fronts.push(is) }, prepare: async () => {}, play: (s: Sound) => { asked.push(s) } }
        const m = await AppModel.open({ shell, field, fights, player, now: () => place.time, beat: () => place.beat += 100, start: () => 7n })
        if (change) { const r = new Realm(); change(r); m.setRealm(r) }
        return { m, shell, on, field, asked, fronts, looks, calls, get look() { return looks.at(-1)! }, key: (k: Key) => field.onKey!(k), run: (seconds: number) => { for (let n = 0; n < seconds * 10; n++) field.field.onFrame!(0.1) } }
    }
    saved() { return Realm.from(JSON.parse(this.files.get("village.json")!).content) }
}
type App = Awaited<ReturnType<Place["model"]>>
const rich = (r: Realm) => { r.base.buildings.find(b => b.kind === "keep")!.level = 4; r.stone = r.stoneRoom; r.honey = r.honeyRoom; r.battles = 1; r.build("nest", r.base.places("nest").at(-1)!) }
const armed = (r: Realm) => { rich(r); while (!r.whyNotTrain("spear")) r.train("spear") }
const settle = async () => { for (let n = 0; n < 12; n++) await new Promise(r => setImmediate(r)) }
const wait = async (ms: number) => { mock.timers.tick(ms); await settle() }
const middle = (s: Spot) => [s.x + 0.5, s.y + 0.5] as const
function click({ field }: App, s: Spot) { const p = middle(s); field.onPress!(...p); field.onRelease!(...p, true) }
/** To where a building's middle must be so that its corner lies on `s`. */
const over = (k: Kind, s: Spot) => [s.x + Kind.size(k) / 2, s.y + Kind.size(k) / 2] as const
function land(a: App, side = 4) { const p = Captain.spot(a.m.fight!.battle.setup.base, side)!; a.m.order(p.x / 1000, p.y / 1000) }

beforeEach(() => mock.timers.enable({ apis: ["setTimeout", "setInterval"] }))
afterEach(() => mock.timers.reset())

// MARK: The village

test("a card of the list that was open before marks nothing in a shorter one", async () => {
    const { m } = await new Place().model(rich)
    const sizes = AppModel.buildGroups.map(g => g.items.length), long = sizes.indexOf(Math.max(...sizes)), short = sizes.indexOf(Math.min(...sizes))
    m.panel = "build"; m.openTab(long); m.pointAt(sizes[long]! - 1, "build")
    assert.equal(m.rowIn("build"), sizes[long]! - 1)
    m.openTab(short); m.pointAt(sizes[long]! - 1, "build")
    assert.equal(m.rowIn("build"), undefined)
    m.pointAt(0, "build"); assert.equal(m.rowIn("build"), 0)
})
test("something is built by a click, stays once in the hand, and is on the disk within a second", async () => {
    const p = new Place(), a = await p.model(rich), { m } = a, n = m.realm.base.buildings.length, at = m.firstPlace("nest")!
    m.panel = "build"; m.choose("nest")
    assert.deepEqual([m.hand, m.panel, a.look.ghost?.isGood], [{ is: "placing", kind: "nest" }, undefined, true])
    const before = a.look.base, xy = over("nest", at)
    a.field.onPress!(...xy); a.field.onRelease!(...xy, true)
    assert.equal(m.realm.base.buildings.length, n + 1)
    assert.equal(before.buildings.length, n, "what the field was shown does not change behind its back")
    assert.deepEqual([m.hand, m.pickedBuilding?.kind, a.asked.at(-1)], [undefined, "nest", "build"])
    await wait(400)
    assert.equal(p.saved().base.buildings.length, n + 1)
})
test("what cannot be built is told and changes nothing", async () => {
    const { m, asked } = await new Place().model(r => { r.stone = 0; r.honey = 0 }), v = m.version
    m.choose("nest")
    assert.match(m.notice!, /more stone/); assert.equal(m.hand, undefined); assert.equal(asked.at(-1), "no"); assert.ok(m.version > v)
})
test("several are placed when asked", async () => {
    const a = await new Place().model(rich), { m } = a
    m.placesMany = true; m.choose("hive")
    const xy = over("hive", m.firstPlace("hive")!), n = m.realm.base.count("hive")
    a.field.onPress!(...xy); a.field.onRelease!(...xy, true)
    assert.equal(m.realm.base.count("hive"), n + 1)
    assert.equal(m.hand !== undefined, !m.realm.whyNotBuild("hive"))
})
test("a chosen building is dragged to another place", async () => {
    const a = await new Place().model(rich), { m } = a, b = m.realm.base.buildings.find(b => b.kind === "quarry")!, from = b.at, to = m.firstPlace("quarry", b.id)!
    click(a, from)
    assert.equal(m.pickedBuilding?.id, b.id)
    assert.equal(a.field.onPress!(...middle(from)), "hold")
    const goal = m.realm.base.places("quarry", b.id).find(s => Math.abs(s.x - from.x) + Math.abs(s.y - from.y) > 3) ?? to
    a.field.onDrag!(...over("quarry", goal)); assert.deepEqual(a.look.ghost?.at, goal)
    a.field.onRelease!(...over("quarry", goal), false)
    assert.deepEqual(m.realm.base.building(b.id)!.at, goal); assert.equal(m.hand, undefined)
})
test("walls and roads are drawn by dragging, a road without gaps", async () => {
    const a = await new Place().model(rich), { m } = a, free = new Set(m.realm.base.places("wall").map(Spot.key)), row = m.realm.base.places("wall").find(s => [0, 1, 2, 3, 4, 5].every(d => free.has(Spot.keyAt(s.x + d, s.y))))!
    const walls = m.realm.base.walls.size
    m.choose("wall")
    a.field.onPress!(...middle(row)); for (const d of [1, 2]) a.field.onDrag!(row.x + d + 0.5, row.y + 0.5); a.field.onRelease!(row.x + 2.5, row.y + 0.5, false)
    assert.equal(m.realm.base.walls.size, walls + 3); assert.ok(m.hand)
    m.letGo(); m.take({ is: "ground", ground: "road" })
    a.field.onPress!(row.x + 3.5, row.y + 0.5); a.field.onDrag!(row.x + 5.5, row.y + 0.5); a.field.onRelease!(row.x + 5.5, row.y + 0.5, false)
    assert.equal(m.realm.base.ground.size, 3)
    assert.ok(a.field.places().some(p => p.words.startsWith("Lay road")))
})
test("raising takes time, or none, and a clock that was set back hurts nothing", async () => {
    const p = new Place(), a = await p.model(rich), { m } = a, b = m.realm.base.buildings.find(b => b.kind === "quarry")!, level = b.level
    m.raise(b.id); assert.equal(m.realm.jobs.length, 1); assert.equal(a.look.work.get(b.id), 0)
    p.time -= 5000; m.tick(); assert.equal(m.realm.jobs.length, 1); assert.ok(m.realm.stone >= 0)
    p.time += 3600; m.tick()
    assert.equal(m.realm.base.building(b.id)!.level, level + 1); assert.match(m.notice!, /is now level/)
    m.raise(b.id); m.change(s => { s.hasTimes = false })
    assert.deepEqual([m.realm.jobs.length, m.realm.base.building(b.id)!.level], [0, level + 2])
})
test("selling is asked first", async () => {
    const { m } = await new Place().model(rich), b = m.realm.base.buildings.find(b => !m.realm.whyNotSell(b.id))!
    m.pick({ is: "building", id: b.id }); m.sellPicked()
    assert.deepEqual(m.question, { is: "sell", id: b.id }); assert.ok(m.realm.base.building(b.id))
    m.sell(b.id)
    assert.deepEqual([m.realm.base.building(b.id), m.picked, m.question], [undefined, undefined, undefined]); assert.match(m.notice!, /sold for/)
})
test("a plan has undo and redo, is asked about before it is dropped, and outlives the end of a raise", async () => {
    const p = new Place(), { m, field } = await p.model(rich), b = m.realm.base.buildings.find(b => b.kind === "quarry")!, from = b.at, level = b.level
    const move = () => { const to = m.plan!.base.places("quarry", b.id).at(-1)!; field.onPlace!(`building ${b.id}`); field.onPlace!(`put ${to.x} ${to.y}`); return to }
    m.tick(); m.raise(b.id); m.startPlan()
    const to = move()
    assert.deepEqual([m.plan!.base.building(b.id)!.at, m.realm.base.building(b.id)!.at], [to, from])
    m.planUndo(); assert.deepEqual(m.plan!.base.building(b.id)!.at, from)
    m.planRedo(); assert.deepEqual(m.plan!.base.building(b.id)!.at, to)
    m.endPlan(false); assert.deepEqual(m.question, { is: "dropPlan" }); m.question = undefined
    p.time += 3600; m.tick(); assert.equal(m.plan!.base.building(b.id)!.level, level + 1)
    m.endPlan(true)
    assert.deepEqual([m.plan, m.realm.base.building(b.id)!.at, m.realm.base.building(b.id)!.level], [undefined, to, level + 1])
})
test("troops are trained and dismissed, also by the keys of the list", async () => {
    const a = await new Place().model(rich), { m } = a
    m.panel = "army"; a.key({ is: "arrow", x: 1, y: 0 }); assert.equal(m.rowIn("army"), 0)
    a.key({ is: "enter" }); assert.equal(m.realm.army.count, 1)
    a.key({ is: "delete" }); assert.equal(m.realm.army.count, 0)
})
test("the village is led by keys", async () => {
    const a = await new Place().model(rich), { m } = a
    a.key({ is: "tab", by: 1 }); const b = m.realm.base.buildingAt(m.cursor!)!
    a.key({ is: "enter" }); assert.equal(m.pickedBuilding?.id, b.id)
    a.key({ is: "enter" }); assert.deepEqual(m.hand, { is: "moving", id: b.id })
    a.key({ is: "escape" }); assert.equal(m.hand, undefined); assert.ok(m.picked)
    a.key({ is: "escape" }); assert.equal(m.picked, undefined)
    assert.match(a.field.places()[0].words, /level \d, /); assert.match(a.field.title(), /Keep level 4/)
})
test("directions are told as they are seen", () => assert.deepEqual([[30, 2], [2, 2], [2, 30], [30, 30], [16, 16]].map(([x, y]) => AppModel.sideOf(x, y)), ["right", "top", "left", "bottom", "in the middle"]))
test("words fit the pointer and the device", async () => {
    const p = new Place(), { m } = await p.model(rich)
    m.choose("wall"); assert.equal(m.notice, "Click or draw to set walls. Esc ends it.")
    m.touched("touch"); m.choose("wall"); assert.equal(m.notice, "Tap or draw to set walls. “Done” ends it.")
    m.choose("nest"); assert.match(m.notice!, /^Tap where the .* shall stand\. Or choose “Put away”\.$/)
    p.kind = "android"
    const { m: n } = await p.model(rich); n.choose("wall"); assert.equal(n.notice, "Tap or draw to set walls. Back ends it.")
})

// MARK: Battles

test("a raid from the target to its result", async () => {
    const p = new Place(), a = await p.model(armed), { m } = a, army = m.realm.army.count
    m.scout({ is: "village", n: 1 })
    assert.deepEqual([m.page, m.isRaidOn, a.look.isFoe], ["raids", false, true])
    land(a); await settle()
    assert.ok(p.saved().raid, "noted on the disk as soon as the first has landed"); assert.equal(m.realm.army.count, 0)
    while (m.fight!.battle.left.count > 0) land(a)
    const before = m.version; a.run(2); assert.ok(m.version > before)
    a.run(160)
    const f = m.fight!, r = f.report!
    assert.ok(f.isDone && r.outcome.isWin && m.realm.starCount(1) === r.newStars)
    assert.ok(r.won.stone + r.left.stone === r.outcome.loot.stone && r.home.count <= army)
    assert.deepEqual([m.target, m.chronicle.entries.length, a.asked.at(-1)], [{ is: "village", n: 2 }, 1, "win"])
    const after = JSON.stringify(m.realm)
    m.watchAgain(); assert.equal(m.fight!.kind.is, "replay")
    a.run(5); a.key({ is: "arrow", x: 1, y: 0 }); m.seek(m.fight!.length)
    assert.ok(m.fight!.isDone); assert.deepEqual(m.fight!.battle.outcome, r.outcome); assert.equal(JSON.stringify(m.realm), after)
    m.close(); assert.equal(m.fight, undefined)
    await settle(); assert.equal((await p.model()).m.chronicle.entries.length, 1)
})
test("nobody is asked for a troop when all have landed, and what was told in a battle goes when it ends", async () => {
    const a = await new Place().model(armed), { m } = a
    m.scout({ is: "village", n: 1 }); m.fight!.choice = undefined; m.order(2, 2); assert.match(m.notice!, /Choose a troop/)
    while (m.fight!.battle.left.count > 0) { if (!m.fight!.choice) m.chooseFighter({ is: "troop", troop: Troop.allCases.find(t => m.fight!.battle.left.get(t) > 0)! }); land(a) }
    m.fight!.choice = undefined; m.order(2, 2); assert.doesNotMatch(m.notice!, /Choose/)
    while (!m.fight!.isDone) { m.say("Something"); a.run(1) }
    assert.equal(m.notice, undefined)
})
test("a raid ends the same when the app is ended by force again and again", async () => {
    const p = new Place(); let a = await p.model(armed)
    a.m.scout({ is: "village", n: 1 }); while (a.m.fight!.battle.left.count > 0) land(a)
    const whole = a.m.fight!.battle.copy(); while (!whole.isOver) whole.advance()
    for (let n = 0; n < 30 && a.m.realm.raid; n++) {
        a.run(6); await wait(500)
        a = await p.model()
        if (!a.m.realm.raid) break
        assert.ok(a.m.fight!.isPaused && a.m.page === "raids" && a.m.realm.army.count === 0)
        assert.ok(a.m.fight!.battle.step > 0)
        a.m.pause()
    }
    assert.deepEqual([a.m.realm.raid, a.m.realm.battles, a.m.chronicle.entries.length], [undefined, 2, 1])
    assert.deepEqual(a.m.chronicle.entries[0].outcome, whole.outcome)
})
test("the battle waits for the answer whether to call home", async () => {
    const a = await new Place().model(armed), { m } = a
    m.scout({ is: "village", n: 1 }); land(a); m.callHome()
    const step = m.fight!.battle.step; a.run(2)
    assert.deepEqual([m.question, m.fight!.battle.step, m.canPause], [{ is: "callHome" }, step, false])
    m.callHome(true); assert.ok(m.fight!.isDone && !m.isRaidOn)
})
test("raiders wait until a list is closed, and the attack outlives the app", async () => {
    const p = new Place(); let a = await p.model(armed); const { m } = a
    m.panel = "army"; for (let n = 0; n < 900; n++) m.tick(); assert.ok(!m.areRaidersNear)
    m.panel = undefined; m.tick(); assert.ok(m.areRaidersNear)
    m.panel = "build"; assert.ok(!m.areRaidersNear); m.panel = undefined; m.tick(); assert.ok(m.areRaidersNear)
    m.meetRaiders(); assert.equal(m.fight!.kind.is, "defence"); a.run(3)
    const step = m.fight!.battle.step; void m.leave(false); await settle()
    a = await p.model(); assert.deepEqual([a.m.fight!.battle.step, a.m.fight!.isPaused, a.m.page], [step, true, "village"])
    a.m.pause(); a.run(200)
    assert.ok(a.m.fight!.isDone && a.m.fight!.report!.isDefence && a.m.chronicle.entries.length === 1 && !a.m.isRaidOn)
})
test("the first lesson welcomes, and is not offered again", async () => {
    const p = new Place(), { m } = await p.model(); assert.ok(m.showsWelcome)
    m.startLesson(1); assert.deepEqual([m.page, m.fight!.kind, m.showsWelcome], ["learn", { is: "lesson", n: 1 }, false])
    m.page = "village"; assert.equal(m.fight, undefined); await settle()
    assert.ok(!(await p.model()).m.showsWelcome)
})

// MARK: The device

test("back closes one thing after the other and then leaves", async () => {
    const a = await new Place().model(armed), { m, on } = a, b = m.realm.base.buildings.find(b => !m.realm.whyNotSell(b.id))!
    m.panel = "build"; assert.ok(on.back!()); assert.equal(m.panel, undefined)
    m.pick({ is: "building", id: b.id }); m.startMoving(b.id); m.askSell(b.id)
    on.back!(); assert.ok(!m.question && m.hand); on.back!(); assert.ok(!m.hand && m.picked); on.back!(); assert.ok(!m.picked)
    m.startPlan(); on.back!(); assert.equal(m.plan, undefined)
    m.scout({ is: "village", n: 1 }); land(a)
    assert.ok(on.back!()); assert.ok(m.fight!.isPaused && m.page === "raids")
    assert.ok(on.back!()); assert.ok((m.page as Page) === "village" && m.fight && m.isRaidOn)
    assert.equal(on.back!(), false)
})
test("the places behind More close first, by Escape, by back and by going somewhere", async () => {
    const { m } = await new Place().model(rich)
    m.panel = "build"; m.showsMore = true; m.letGo(); assert.ok(!m.showsMore); assert.equal(m.panel, "build")
    m.showsMore = true; assert.ok(m.back()); assert.ok(!m.showsMore); assert.equal(m.panel, "build")
    m.showsMore = true; m.page = "learn"; assert.ok(!m.showsMore)
})
test("in the background everything is saved at once, the battle waits, and nothing is heard", async () => {
    const p = new Place(), a = await p.model(armed), { m, on, shell, fronts } = a
    shell.inFront = true; on.front!(true); assert.ok(m.isWatched)
    m.scout({ is: "village", n: 1 }); land(a); a.run(1); const step = m.fight!.battle.step
    on.paused!(); await settle()
    assert.deepEqual([m.fight!.isPaused, m.isWatched, fronts.at(-1), p.saved().raid!.replay.step], [true, false, false, step])
    p.time += 600; const stone = m.realm.stone; m.realm.stone = 0; on.resumed!()
    assert.ok(m.isWatched && m.realm.stone > 0 && stone >= 0 && fronts.at(-1))
    await on.closing!(); assert.ok(!m.isWatched)
})
test("a disk that is full is told once, and the next step tries again", async () => {
    const p = new Place(), { m } = await p.model(armed)
    p.cannotWrite = true; m.dismiss("spear"); await wait(400); m.dismiss("spear"); await wait(400)
    assert.equal(m.troubles.filter(t => t.startsWith("Your village cannot be saved")).length, 1)
    p.cannotWrite = false; await m.leave(); assert.equal(p.saved().army.count, m.realm.army.count)
    m.closeTrouble(); assert.equal(m.troubles.length, 0)
})
test("a damaged file is told and kept", async () => {
    const p = new Place(); p.files.set("village.json", "{"); const { m } = await p.model()
    assert.match(m.troubles[0], /^The file with your village is damaged\./); assert.ok([...p.files.values()].includes("{"))
})
test("what was played while the village could not be read is offered at the next start, and both are kept", async () => {
    for (const answer of ["newer", "this"]) {
        const p = new Place(), first = await p.model(r => { r.battles = 3 }); await first.m.leave()
        p.cannotRead = "village.json"; p.time += 60
        const second = await p.model(r => { r.battles = 9 }); await second.m.leave()
        assert.ok(p.files.has("village v1.json"))
        p.cannotRead = ""; p.time += 60
        // Closed without an answer: the next start asks again
        const before = [...p.files], third = await p.model(); assert.equal(third.m.question?.is, "newer"); await third.m.leave(); assert.deepEqual([...p.files], before)
        const { m } = await p.model(); assert.equal(m.question?.is, "newer"); assert.equal(m.realm.battles, 3)
        if (answer === "newer") await m.takeImported(); else m.letGo()
        await m.leave()
        assert.equal(p.saved().battles, answer === "newer" ? 9 : 3)
        const kept = [...p.files].filter(([n]) => n !== "village.json" && n.startsWith(answer === "newer" ? "village before import" : "aside village v1")).map(([, t]) => JSON.parse(t).content.battles)
        assert.deepEqual(kept, [answer === "newer" ? 3 : 9])
        assert.ok(!p.files.has("village v1.json")); assert.equal((await p.model()).m.question, undefined)
    }
})
test("a village is carried to another device, after a question", async () => {
    const p = new Place(), q = new Place(), { m } = await p.model(armed)
    await m.exportVillage(); assert.equal(p.exports.length, 1)
    const { m: n } = await q.model(r => { r.battles = 3 }); await n.leave()
    q.dialog = { name: "village.json", text: p.exports[0] }; await n.importVillage()
    assert.equal(n.question?.is, "import"); assert.equal(n.realm.battles, 3)
    n.letGo(); await n.takeImported(); assert.equal(n.realm.battles, 3, "no is no")
    await n.importVillage(); await n.takeImported(); await wait(400)
    assert.deepEqual([n.realm.level, n.realm.army.count, q.saved().level], [4, m.realm.army.count, 4])
    assert.ok([...q.files].some(([name, t]) => name !== "village.json" && t.includes('"battles":3')), "the old village is kept")
    q.dialog = { name: "x.json", text: "no" }; await n.importVillage(); assert.match(n.notice!, /holds no village/); assert.equal(n.realm.level, 4)
})
test("an import that cannot be written leaves the old village", async () => {
    const q = new Place(), { m } = await q.model(r => { r.battles = 3 }), other = new Realm(); rich(other)
    q.dialog = { name: "v", text: new Saved({ read: async () => undefined, write: async () => {}, list: async () => [], setAside: async () => {} }, () => 0).exported(other, new Chronicle(), new Settings()) }
    await m.importVillage(); q.cannotWrite = true; await m.takeImported()
    assert.match(m.notice!, /stays as it was/); assert.equal(m.realm.battles, 3); assert.ok(!m.isCarrying)
})
test("the same sound comes at most once in 0.07 seconds, and listeners hear of a change once a frame", async () => {
    const p = new Place(), { m, asked } = await p.model(rich); let heard = 0; const end = m.listen(() => { heard += 1 })
    p.beat = 1000; m.sound("tap"); p.beat -= 60; m.sound("tap"); p.beat += 20; m.sound("tap"); assert.equal(asked.length, 2)
    m.hidesWelcome = true; m.turnView(1); assert.equal(heard, 0); mock.timers.tick(20); assert.equal(heard, 1); assert.equal(m.turn.n, 1)
    end(); m.faceNorth(); mock.timers.tick(20); assert.equal(heard, 1)
})

test("what the first of two fingers began leaves nothing, and a finger that stays or leaves does it", async () => {
    const { m, field } = await new Place().model(rich), at = m.realm.base.places("wall").at(-1)!, walls = () => m.realm.base.walls.size, n = walls()
    m.touched("touch"); m.choose("wall")
    field.onPress!(...middle(at)); assert.equal(walls(), n, "a second finger may still come")
    field.onDrop?.(); await wait(1000); assert.equal(walls(), n, "the field was only zoomed")
    field.onPress!(...middle(at)); await wait(200); assert.equal(walls(), n + 1, "the finger stays")
    field.onRelease!(...middle(at), true); assert.equal(walls(), n + 1)
})
test("back closes the welcome, and sends raiders away who wait at the border", async () => {
    const { m } = await new Place().model()
    assert.ok(m.showsWelcome); assert.ok(m.back()); assert.ok(!m.showsWelcome)
    m.callRaiders(); assert.ok(m.back()); assert.ok(!m.areRaidersNear && !m.fight)
    assert.equal(m.back(), false)
})

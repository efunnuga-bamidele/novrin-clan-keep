import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { test } from "node:test"
import { Replay } from "../src/core/Battle.ts"
import { filesOf, type Files } from "../src/core/Files.ts"
import { Lesson } from "../src/core/Lesson.ts"
import { Realm, Report } from "../src/core/Realm.ts"
import { Desk, Scribe } from "../src/core/Scribe.ts"
import { NotCarried, Saved } from "../src/core/Saved.ts"
import { Chronicle, Settings } from "../src/core/Settings.ts"
import { Shelf } from "../src/core/Shelf.ts"

// Written by the Mac's own code: lessons, settings read and written, a list of battles, a village
const book = JSON.parse(readFileSync(new URL("golden/saved.json", import.meta.url), "utf8"))
const plain = (x: unknown) => JSON.parse(JSON.stringify(x))
const tick = () => new Promise(r => setImmediate(r))

/** A folder in memory that can fail. */
class Folder implements Files {
    files = new Map<string, string>()
    log: string[] = []
    cannotRead = new Set<string>()
    cannotWrite = new Set<string>()
    cannotRename = false
    private kept = 0
    async read(name: string) { await tick(); if (this.cannotRead.has(name)) throw new Error("No permission"); return this.files.get(name) }
    async write(name: string, text: string) { await tick(); this.log.push(name); if (this.cannotWrite.has(name)) throw new Error("The disk is full"); this.files.set(name, text) }
    async list() { await tick(); return [...this.files.keys()] }
    async setAside(name: string) { await tick(); if (this.cannotRename) throw new Error("No"); this.files.set(`village-aside-${++this.kept}.json`, this.files.get(name)!); this.files.delete(name) }
    get names() { return [...this.files.keys()].sort() }
}
let clock = 1_800_000_000
const form = { from: Realm.from, isSound: (r: Realm) => r.isSound }
const shelf = (f: Files) => new Shelf(f, "village", form, () => clock, 3)
const village = (n: number) => { const r = new Realm(); for (let i = 0; i < n; i++) r.train("spear"); return r }
const whole = (r: Realm) => JSON.stringify({ version: 1, content: r })
const loaded = async (f: Files) => { const g = await shelf(f).load(); return { value: g.value && plain(g.value), troubles: g.troubles } }

test("lessons are those of the Mac", () => assert.deepEqual(plain(Lesson.all), book.lessons))
test("settings are read and written as on the Mac", () => {
    for (const s of book.settings) assert.deepEqual(plain(Settings.from(JSON.parse(s.in))), s.out, s.in)
    assert.throws(() => Settings.from([]))
})
test("the list of battles is that of the Mac", () => {
    const c = Chronicle.from(book.chronicle)
    assert.ok(c.isSound)
    assert.deepEqual(plain(c), book.chronicle)
    const e = c.entries[0], again = new Chronicle(), replay = Replay.from(book.chronicle.entries[0].replay)
    for (let n = 0; n < 25; n++) again.add(new Report(n, e.target, e.outcome), replay, 5)
    again.add(new Report(24, e.target, e.outcome), replay, 5)
    replay.setup.base.buildings = []; replay.step = 0
    assert.deepEqual(again.entries.map(x => x.id), Array.from({ length: 20 }, (_, n) => 24 - n))
    assert.ok(again.isSound && again.entries[0].replay.step > 0)
})

test("missing, saved and read again", async () => {
    const f = new Folder(), s = shelf(f)
    assert.deepEqual(await s.load(), { troubles: [] })
    await s.save(Realm.from(book.village))
    assert.deepEqual(JSON.parse(f.files.get("village.json")!), { version: 1, content: book.village })
    assert.deepEqual(await loaded(f), { value: book.village, troubles: [] })
})
test("a damaged, half written or impossible village is kept, and an older copy is taken", async () => {
    const good = whole(village(1))
    for (const bad of ["", "nonsense", "null", good.slice(0, good.length / 2), good.replace('"heat":55', '"heat":-5'), good.replace('"heat":55', '"heat":"55"'), good.replace('"version":1', '"version":0'), good.replace('"version":1', '"version":"2"')]) {
        const f = new Folder()
        f.files.set("village.json", bad)
        assert.deepEqual(await loaded(f), { value: undefined, troubles: [{ is: "damaged", kept: "village-aside-1.json" }] })
        assert.equal(f.files.get("village-aside-1.json"), bad)
        f.files.set("village.json", bad).set("village older 1.json", "broken").set("village older 2.json", good)
        const s = shelf(f), got = await s.load()
        assert.deepEqual(got.troubles, [{ is: "damaged", kept: "village-aside-2.json", older: "village older 2.json" }])
        assert.deepEqual([plain(got.value), s.file], [plain(village(1)), "village.json"])
    }
    const gone = new Folder()
    gone.files.set("village older 1.json", good)
    assert.deepEqual((await loaded(gone)).troubles, [{ is: "damaged", kept: "", older: "village older 1.json" }])
})
test("a newer village is not touched", async () => {
    const f = new Folder(), newer = '{"version":2,"content":{"gold":7}}'
    f.files.set("village.json", newer)
    const s = shelf(f)
    assert.deepEqual(await s.load(), { value: undefined, troubles: [{ is: "newer" }] })
    await s.save(village(1))
    assert.deepEqual(f.names, ["village v1.json", "village.json"])
    assert.equal(f.files.get("village.json"), newer)
    assert.deepEqual(await loaded(f), { value: plain(village(1)), troubles: [{ is: "newer" }] })
    f.files.set("village v1.json", "nonsense").set("village older 1.json", whole(village(2)))
    assert.deepEqual(await loaded(f), { value: plain(village(2)), troubles: [{ is: "newer" }, { is: "damaged", kept: "village-aside-1.json", older: "village older 1.json" }] })
    assert.deepEqual((await loaded(f)).troubles, [{ is: "newer" }, { is: "older", name: "village older 1.json" }])
    f.files.delete("village.json"); f.files.set("village v1.json", whole(village(1)))
    assert.deepEqual((await loaded(f)).value, plain(village(1)))
})
test("what cannot be read or renamed is not overwritten", async () => {
    const f = new Folder()
    f.files.set("village.json", whole(village(1))); f.cannotRead.add("village.json")
    const s = shelf(f)
    assert.deepEqual((await s.load()).troubles, [{ is: "unreadable", why: "No permission" }])
    assert.equal(s.file, "village v1.json")
    f.cannotRead.add("village v1.json")
    const t = shelf(f)
    await t.load()
    await assert.rejects(t.save(village(2)), /no place/)
    const g = new Folder()
    g.files.set("village.json", "nonsense"); g.cannotRename = true
    const u = shelf(g)
    assert.deepEqual((await u.load()).troubles, [{ is: "unreadable", why: "It is damaged and cannot be renamed." }])
    await u.save(village(1))
    assert.equal(g.files.get("village.json"), "nonsense")
})
test("copies move after ten minutes, also over starts of the app", async () => {
    const f = new Folder(), troops = (name: string) => JSON.parse(f.files.get(name)!).content.army.troops[0]
    const spears = JSON.parse(whole(village(1))).content.army.troops[0]
    const start = async (n: number) => { const s = shelf(f); await s.load(); await s.save(village(n)) }
    await start(0); await start(1); await start(2)
    assert.deepEqual(f.names, ["village older 1.json", "village.json"])
    for (const n of [3, 4, 5]) { clock += 601; await start(n) }
    assert.deepEqual(f.names, ["village older 1.json", "village older 2.json", "village older 3.json", "village.json"])
    assert.deepEqual(["village.json", "village older 1.json", "village older 2.json", "village older 3.json"].map(troops), [5, 4, 3, 2].map(n => n * spears))
    f.files.set("village.json", "broken")
    assert.deepEqual((await loaded(f)).value, plain(village(4)))
    // A copy that fails does not stop the village, and none is lost
    clock += 601; f.cannotWrite.add("village older 2.json")
    const before = f.files.get("village older 2.json")
    await start(1)
    assert.deepEqual([troops("village.json"), f.files.get("village older 2.json")], [spears, before])
})

test("writes follow one another, and only the newest waiting state is written", async () => {
    const f = new Folder(), desk = new Desk(), a = shelf(f), b = new Shelf(f, "settings", Settings, () => clock)
    await a.load(); await b.load()
    const v = new Scribe(a, desk), s = new Scribe(b, desk), told: unknown[] = [], r = village(1)
    v.onWritten = e => told.push(e)
    v.save(r); await tick()
    // The first is being written; of these only the last is, as it was when it was given
    r.train("spear"); v.save(r); s.save(new Settings()); r.train("spear"); v.save(r)
    const then = plain(r)
    r.train("spear")
    await desk.finish()
    assert.deepEqual(f.log, ["village.json", "village.json", "settings.json"])
    assert.deepEqual(JSON.parse(f.files.get("village.json")!).content, then)
    assert.deepEqual(told, [undefined, undefined])
})
test("a failed write is told and tried once more", async () => {
    const f = new Folder(), desk = new Desk(), a = shelf(f), v = new Scribe(a, desk), told: (string | undefined)[] = []
    await a.load()
    v.onWritten = e => { told.push(e?.message); if (told.length === 1) f.cannotWrite.clear() }
    f.cannotWrite.add("village.json")
    v.save(village(1)); await desk.finish()
    assert.deepEqual([told, f.names], [["The disk is full", undefined], ["village.json"]])
    told.length = 0; told.push("x"); f.cannotWrite.add("village.json")
    v.save(village(2)); await desk.finish()
    assert.deepEqual(told, ["x", "The disk is full", "The disk is full"])
    assert.deepEqual(JSON.parse(f.files.get("village.json")!).content, plain(village(1)))
})
test("the shell's answers fit", async () => {
    const f = filesOf({ read: async () => null, write: async () => {}, list: async () => ["a"], setAside: async () => "b" })
    assert.deepEqual([await f.read("a"), await f.list(), await f.setAside("a")], [undefined, ["a"], undefined])
})

const fault = (text: string) => { try { Saved.carried(text) } catch (e) { assert.ok(e instanceof NotCarried, String(e)); return e.is } return "taken" }
const full = () => { const s = new Settings(); s.speed = 4; return new Saved(new Folder(), () => clock).exported(Realm.from(book.village), Chronicle.from(book.chronicle), s) }

test("a village goes out and comes in", async () => {
    const f = new Folder(), saved = new Saved(f, () => clock)
    await saved.load()
    saved.village.save(village(1)); saved.settings.save(new Settings()); saved.replays.save(new Chronicle())
    const c = Saved.carried(full()), done = saved.replace(c)
    // The old one is still played, and saved, until the new one is there
    saved.village.save(village(2))
    await done; await saved.finish()
    assert.deepEqual(f.names, ["replays before import 1.json", "replays.json", "settings.json", "village before import 1.json", "village.json"])
    assert.deepEqual(JSON.parse(f.files.get("village before import 1.json")!).content, plain(village(2)))
    const now = await new Saved(f, () => clock).load()
    assert.deepEqual([now.village.troubles, now.replays.troubles, now.settings.troubles], [[], [], []])
    assert.equal(saved.exported(now.village.value!, now.replays.value!, now.settings.value!), full())
    // The Mac's own file by itself: the rest stays
    await saved.replace(Saved.carried(whole(village(1)))); await saved.finish()
    assert.ok(f.names.includes("village before import 2.json"))
    assert.deepEqual(JSON.parse(f.files.get("village.json")!).content, plain(village(1)))
    assert.deepEqual(JSON.parse(f.files.get("replays.json")!).content, book.chronicle)
})
test("the old village, saved while the new one is being written, does not come back", async () => {
    const f = new Folder(), saved = new Saved(f, () => clock), write = f.write.bind(f)
    await saved.load()
    saved.village.save(village(1)); await saved.finish()
    f.write = (name, text) => { if (text === whole(Realm.from(book.village))) saved.village.save(village(3)); return write(name, text) }
    await saved.replace(Saved.carried(full())); await saved.finish()
    assert.deepEqual(JSON.parse(f.files.get("village.json")!).content, book.village)
})
test("an import that fails leaves the old village", async () => {
    for (const bad of ["village.json", "village before import 1.json"]) {
        const f = new Folder(), saved = new Saved(f, () => clock)
        await saved.load()
        saved.village.save(village(1)); await saved.finish()
        f.cannotWrite.add(bad)
        await assert.rejects(saved.replace(Saved.carried(full())), /full/)
        await saved.finish()
        assert.deepEqual(JSON.parse(f.files.get("village.json")!).content, plain(village(1)))
        assert.ok(!f.names.includes("replays.json"))
    }
})
test("broken and hostile files are refused", () => {
    assert.equal(fault(full()), "taken")
    const change = (to: (j: any) => void) => { const j = JSON.parse(full()); to(j); return JSON.stringify(j) }
    const v = (j: any) => j.files["village.json"], r = (j: any) => j.files["replays.json"]
    assert.equal(fault(" ".repeat(Saved.most) + full()), "large")
    assert.equal(fault(change(j => { j.carry = 2 })), "newer")
    assert.equal(fault(change(j => { v(j).version = 2 })), "newer")
    assert.equal(fault(change(j => { r(j).version = 2 })), "newer")
    for (const text of ["", "[]", "null", "7", "{}", '{"files":null}', full().slice(0, -9), "[".repeat(1e6), full().replace('"stone":', '"stone":NaN,"x":'), full().replace('"heat":55', '"heat":1e999')]) assert.equal(fault(text), "damaged", text.slice(0, 40))
    // A name with power over objects is a name like any other, and holds no village
    assert.equal(fault(`{"__proto__":${whole(village(1))}}`), "damaged")
    assert.equal(fault(full().replace('"village.json":', '"__proto__":')), "damaged")
    assert.equal(fault(`{"__proto__":{"isSound":true,"polluted":1},${full().slice(1)}`), "taken")
    assert.equal(({} as any).polluted, undefined)
    const wrong: ((j: any) => void)[] = [
        j => { j.app = "Other" }, j => { j.carry = "1" }, j => { j.files = [] }, j => { delete j.files["village.json"] }, j => { j.files["settings.json"].content = [] },
        j => { v(j).content = null }, j => { v(j).content.stone = "320" }, j => { v(j).content.stone = -1 }, j => { v(j).content.stone = 1.5 }, j => { v(j).content.seen = "now" }, j => { v(j).content.base.buildings = {} }, j => { v(j).content.base.buildings[0].kind = "__proto__" },
        j => { v(j).content.base.buildings[0].at.x = 1e9 }, j => { v(j).content.base.walls = [-1] }, j => { v(j).content.ranks = "111" }, j => { v(j).content.army.troops = Array(1e5).fill(1) }, j => { v(j).content.jobs = [{ what: {}, left: 1, whole: 1 }] },
        j => { r(j).content = {} }, j => { r(j).content.entries[0].outcome.keep = 1 }, j => { r(j).content.entries[0].replay.orders[0].x = "5" }, j => { r(j).content.entries[0].replay.orders[0].step = 0.5 }, j => { r(j).content.entries[0].target = {} },
        j => { r(j).content.entries[0].date = null }, j => { r(j).content.entries = Array(101).fill(r(j).content.entries[0]) },
        j => { v(j).content.raid = { id: 1, target: { village: { _0: 1 } }, replay: { ...r(j).content.entries[0].replay, orders: [{ step: 0, what: { home: {} }, x: "0", y: 0 }] } } },
    ]
    wrong.forEach((w, n) => assert.equal(fault(change(w)), "damaged", `${n}: ${w}`))
})

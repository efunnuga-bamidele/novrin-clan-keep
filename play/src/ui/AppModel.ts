import { Base, Spot, type Building, type SpotKey } from "../core/Base.ts"
import { Battle, Replay, purse, type Event, type Purse } from "../core/Battle.ts"
import { Campaign, Land } from "../core/Campaign.ts"
import { Captain } from "../core/Captain.ts"
import { Site } from "../core/Country.ts"
import { filesOf } from "../core/Files.ts"
import { Lesson } from "../core/Lesson.ts"
import { Age, type Law } from "../core/Living.ts"
import { Job, Realm, Refusal, Refused, type Advice, type JobWhat, type Target } from "../core/Realm.ts"
import { Help, Kind, Rules, Troop } from "../core/Rules.ts"
import { NotCarried, Saved, type Carried } from "../core/Saved.ts"
import { Chronicle, Settings, type Entry } from "../core/Settings.ts"
import type { Trouble } from "../core/Shelf.ts"
import type { Sound } from "../core/Sounds.ts"
import { Lane, type Route } from "../core/Trade.ts"
import { Ground, type Goods } from "../core/Traits.ts"
import type { Shell } from "../shell.ts"
import { Iso, Turn } from "../view/View.ts"
import { BuildItem, buildGroups, Slots, TroopRows } from "./Lists.ts"
import { Observed, watch } from "./observe.ts"
import type { Choice, FieldLook, FieldPlace, FieldView, Fight, Fights, Ghost, Key, Page, Pick, Press, Sight, Sounds } from "./Ports.ts"

export type Panel = "build" | "army" | "smithy" | "life"
export type Hand = { is: "placing", kind: Kind } | { is: "moving", id: number } | { is: "laying", ground: Ground | undefined }
/** Asked before something is given up. */
export type Question = { is: "callHome" | "dropPlan" | "land" | "hire" } | { is: "sell", id: number } | { is: "import" | "newer", text: string }
/** In the order of the sidebar. */
export const menu: readonly { name: string, page: Page, key: string }[] = [
    { name: "Village", page: "village", key: "1" }, { name: "Trade", page: "trade", key: "2" }, { name: "Country", page: "country", key: "3" }, { name: "Raids", page: "raids", key: "4" },
    { name: "Battles", page: "battles", key: "5" }, { name: "How to Play", page: "learn", key: "6" }, { name: "Festival", page: "festivals", key: "7" }, { name: "Settings", page: "settings", key: "," },
]

const number = (n: number): string => n.toLocaleString("en-US")
const sameSpot = (a: Spot | undefined, b: Spot | undefined): boolean => a?.x === b?.x && a?.y === b?.y
const sameKeys = (a: ReadonlySet<SpotKey>, b: ReadonlySet<SpotKey>): boolean => { if (a.size !== b.size) return false; for (const k of a) if (!b.has(k)) return false; return true }
export function sameBase(a: Base, b: Base): boolean {
    if (a === b) return true
    if (a.wallLevel !== b.wallLevel || a.grown !== b.grown || a.buildings.length !== b.buildings.length || a.ground.size !== b.ground.size) return false
    if (!a.buildings.every((x, n) => { const y = b.buildings[n]; return x.id === y.id && x.kind === y.kind && x.level === y.level && sameSpot(x.at, y.at) })) return false
    for (const [k, g] of a.ground) if (b.ground.get(k) !== g) return false
    return sameKeys(a.walls, b.walls) && sameKeys(a.live, b.live)
}

export class Plan {
    base: Base; undo: Base[] = []; redo: Base[] = []; isWalls = false
    readonly start: Base
    constructor(b: Base) { this.base = b.copy(); this.start = b.copy() }
    /** What was raised in the meantime is raised in the plan, too. */
    follow(now: Base): void {
        for (const b of [this.base, this.start, ...this.undo, ...this.redo]) { b.wallLevel = now.wallLevel; for (const x of b.buildings) x.level = now.building(x.id)?.level ?? x.level }
    }
    get inHand(): number { return this.start.walls.size - this.base.walls.size }
    /** How many of them are electric. */
    get liveInHand(): number { return this.start.live.size - this.base.live.size }
    change(work: (b: Base) => void): void { const b = this.base.copy(); work(b); if (sameBase(b, this.base)) return; this.undo.push(this.base); this.redo = []; this.base = b }
}

/** Everything around the model. Tests put their own in its place. */
export type Parts = {
    shell: Shell, field: FieldView, fights: Fights, player: Sounds
    /** Seconds since 1970. */
    now?: () => number
    /** Milliseconds that only go on. */
    beat?: () => number
    /** Chance for raiders and endless villages. */
    start?: () => bigint
}
type Loaded = Awaited<ReturnType<Saved["load"]>>

/** Everything the page shows and every step that can be taken in it. Pages read it, and change only `page`, `panel`, `target`, `question`, `site`, `placesMany`, `hidesWelcome`, and the settings with `change`. */
export class AppModel extends Observed {
    #page: Page = "village"
    #panel: Panel | undefined
    #target: Target = { is: "village", n: 1 }
    #settings: Settings
    #isSystemLight = true
    #isWatched = false
    realm: Realm
    chronicle: Chronicle
    /** The marked card of the open list: whichever moved last, the keys or the pointer. */
    row: number | undefined = undefined
    buildTab = 0
    picked: Pick | undefined = undefined
    hand: Hand | undefined = undefined
    plan: Plan | undefined = undefined
    fight: Fight | undefined = undefined
    /** Raiders stand at the border and wait for an answer. Whoever opens a list or chooses a building instead is asked again afterwards. */
    areRaidersNear = false
    notice: string | undefined = undefined
    /** For a live region: what a screen reader says now. `n` counts, so that the same words are said again. */
    spoken = { n: 0, text: "" }
    troubles: readonly string[] = []
    hidesWelcome = false
    /** The places that a small window keeps behind "More" are shown. */
    showsMore = false
    /** Name and level under the mouse. */
    hover: string | undefined = undefined
    /** What the page shows of the field, in the scene, for the map. */
    sight: Sight = { x: 0, y: 0, width: 0, height: 0 }
    /** A building stays in the hand after it was placed. */
    placesMany = false
    question: Question | undefined = undefined
    /** The place the Country page shows first. */
    site: Site | undefined = undefined
    /** The last pointer was a finger or a pen. */
    isTouch: boolean
    /** A dialog for a file is open, or a village is being replaced. */
    isCarrying = false

    readonly shell: Shell
    readonly field: FieldView
    readonly player: Sounds
    /** Shift is held down. The page tells it. */
    isShift = false
    cursor: Spot | undefined
    private readonly fights: Fights
    private readonly saved: Saved
    private readonly now: () => number
    private readonly beat: () => number
    private readonly start: () => bigint
    private clock: ReturnType<typeof setInterval> | undefined
    private saving: ReturnType<typeof setTimeout> | undefined
    private noticeEnd: ReturnType<typeof setTimeout> | undefined
    private readonly cannotSave = new Set<string>()
    private isUnsaved = false
    private isChronicleUnsaved = false
    /** The last square that was drawn. */
    private drawn: Spot | undefined
    private spot: Spot | undefined
    private isDragging = false
    private isHauling = false
    private isLaying = false
    private isTaking = false
    private pointer: { x: number, y: number } | undefined
    private isHolding = false
    /** What a finger began, and may still turn out to be the first of two. */
    private begun: (() => void) | undefined
    private begunSoon: ReturnType<typeof setTimeout> | undefined
    private sinceLanding = 0
    private sinceNote = 0
    private readonly heard = new Map<Sound, number>()
    private shownFight: Fight | undefined
    private shownBase = new Base()
    private isAway = false
    private carried: Carried | undefined

    /** Loads what was saved, and begins. */
    static async open(parts: Parts): Promise<AppModel> {
        const now = parts.now ?? (() => Date.now() / 1000), saved = new Saved(filesOf(parts.shell), now)
        return new AppModel(parts, now, saved, await saved.load())
    }
    private constructor(parts: Parts, now: () => number, saved: Saved, { village: v, replays: c, settings: s }: Loaded) {
        super()
        this.shell = parts.shell; this.field = parts.field; this.fights = parts.fights; this.player = parts.player; this.now = now; this.saved = saved
        this.beat = parts.beat ?? (() => performance.now())
        this.start = parts.start ?? (() => crypto.getRandomValues(new BigUint64Array(1))[0])
        this.isTouch = parts.shell.kind === "android"
        this.realm = v.value ?? new Realm(); this.chronicle = c.value ?? new Chronicle(); this.#settings = s.value ?? new Settings()
        this.troubles = [
            ...v.troubles.map(t => AppModel.troubleWords(t, "village", !v.value)), ...c.troubles.map(t => AppModel.troubleWords(t, "list of battles", !c.value)), ...s.troubles.map(t => AppModel.troubleWords(t, "settings", !s.value)),
        ]
        watch(this, ["realm", "chronicle", "row", "buildTab", "picked", "hand", "plan", "fight", "areRaidersNear", "notice", "spoken", "troubles", "hidesWelcome", "showsMore", "hover", "sight", "placesMany", "question", "site", "isTouch", "isCarrying"])
        this.wire()
        this.enter()
        if (v.newer) {
            this.carried = { realm: v.newer }
            this.question = { is: "newer", text: `At an earlier start the file with your village could not be read, and you played on in a second one. That newer village has a Keep of level ${v.newer.level} and ${v.newer.allStars} stars. The one that is open now has a Keep of level ${this.realm.level} and ${this.realm.allStars} stars. Whichever you choose, the other is kept in a file of its own.` }
        }
        this.isWatched = this.shell.inFront
        this.refresh()
    }
    /** A village that was just loaded or carried here. */
    private enter(): void {
        if (this.realm.callBackOldRaid()) { this.addTrouble("Your last raid was fought by other rules than this version has. It was called off, and all its troops came home."); this.isUnsaved = true }
        this.target = { is: "village", n: this.realm.nextVillage ?? 30 }
        this.passTime()
        this.resume()
    }
    private static troubleWords(t: Trouble, what: string, isNew: boolean): string {
        switch (t.is) {
            case "damaged": {
                const file = t.kept === "" ? `The file with your ${what} was gone.` : `The file with your ${what} is damaged. It is kept as “${t.kept}”.`
                return file + (t.older !== undefined ? ` The app goes on from “${t.older}”, so your last steps may be missing.` : isNew ? " The app begins a new one." : "")
            }
            case "newer": return `Your ${what} was saved by a newer version of this app. That file stays untouched; this version keeps its own beside it.`
            case "unreadable": return `The file with your ${what} cannot be read, and was not touched. ${t.why}${isNew ? " The app begins a new one beside it." : ""}`
            case "older": return `The app goes on from “${t.name}”, so your last steps may be missing.`
        }
    }

    // MARK: Fields that do something when they change

    get page(): Page { return this.#page }
    set page(p: Page) { if (p === this.#page) return; this.#page = p; this.pageChanged() }
    get panel(): Panel | undefined { return this.#panel }
    set panel(p: Panel | undefined) {
        const old = this.#panel
        this.#panel = p
        if (p) { this.picked = undefined; this.hand = undefined; this.question = undefined; this.hidesWelcome = true; this.areRaidersNear = false }
        if (p !== old) this.row = undefined
        this.refresh()
    }
    /** The village the raid page shows. */
    get target(): Target { return this.#target }
    set target(t: Target) { this.#target = t; if (this.page === "raids") this.field.drawAhead(AppModel.landOf(t)); this.changed() }
    get settings(): Readonly<Settings> { return this.#settings }
    /** The only way to change settings: `model.change(s => { s.volume = 0.3 })`. */
    change(work: (s: Settings) => void): void {
        const old = this.#settings, s = old.copy()
        work(s)
        if (JSON.stringify(s) === JSON.stringify(old)) return
        this.#settings = s
        this.settingsChanged(old)
        this.changed()
    }
    get isSystemLight(): boolean { return this.#isSystemLight }
    set isSystemLight(is: boolean) { if (is === this.#isSystemLight) return; this.#isSystemLight = is; this.refresh() }
    get isWatched(): boolean { return this.#isWatched }
    set isWatched(is: boolean) { if (is === this.#isWatched) return; this.#isWatched = is; this.runClock(); this.refresh() }

    // MARK: Looking

    get isLight(): boolean { return this.settings.light === "system" ? this.isSystemLight : this.settings.light === "light" }
    /** The battle of this page, if there is one. */
    get shownBattle(): Fight | undefined { return this.fight?.page === this.page ? this.fight : undefined }
    /** A raid that counts is not over yet. */
    get isRaidOn(): boolean { return this.realm.raid !== undefined }
    get showsWelcome(): boolean { return !this.settings.hasSeenLesson && !this.hidesWelcome && this.realm.battles === 0 && !this.fight }
    get pickedBuilding(): Building | undefined { return this.picked?.is === "building" ? this.realm.base.building(this.picked.id) : undefined }
    private get isVillageShown(): boolean { return this.page === "village" && !this.shownBattle }

    /** How the field is turned, in the village and in battles. */
    get turn(): Turn { return new Turn(this.settings.turn ?? 0) }
    /** 1 is a quarter clockwise. */
    turnView(d: number): void { const n = this.turn.adding(d).n; this.change(s => { s.turn = n === 0 ? undefined : n }) }
    faceNorth(): void { this.change(s => { s.turn = undefined }) }
    /** Every change of what the field shows comes through here. */
    refresh(): void {
        const f = this.shownBattle, { realm, plan, field } = this
        const l: FieldLook = { land: "vale", isLight: this.isLight, isFoe: false, turn: this.turn, base: this.shownBase, roads: 0, people: 0, busy: new Set(), picked: undefined, work: new Map(), hasGrid: false, showsReach: false, ghost: undefined, cursor: undefined }
        const baseOf = (b: Base): Base => sameBase(b, this.shownBase) ? this.shownBase : this.shownBase = b.copy()
        field.isWide = f !== undefined
        if (f) {
            const k = f.kind
            l.land = k.is === "raid" ? AppModel.landOf(k.target) : k.is === "lesson" ? "shore" : k.is === "replay" ? AppModel.landOf(k.entry.target) : "vale"
            l.base = baseOf(f.battle.setup.base)
            l.isFoe = k.is === "raid" || k.is === "lesson" || (k.is === "replay" && k.entry.target.is !== "home")
            l.showsReach = this.settings.showsReach || (f.isLive && !f.isBegun)
            l.cursor = f.isLive ? this.cursor : undefined
            if (this.shownFight !== f) field.field.end()
            field.show(l)
            if (this.shownFight !== f || !field.field.isFighting) { field.field.begin(f.battle, k.is === "defence" || (k.is === "replay" && k.entry.target.is === "home")); this.shownFight = f }
            field.field.showBorder(f.isLive && !f.isDone)
            field.field.draw(f.battle, f.before, f.part)
        } else {
            if (this.shownFight) { field.field.end(); this.shownFight = undefined }
            l.base = baseOf(plan?.base ?? realm.base)
            l.picked = plan ? undefined : this.picked
            if (!plan) l.work = new Map(realm.jobs.flatMap(j => j.what.is === "building" ? [[j.what.id, Job.part(j)] as const] : []))
            l.hasGrid = plan !== undefined || this.hand !== undefined
            l.showsReach = plan !== undefined && this.settings.showsReach
            l.cursor = this.cursor
            l.ghost = this.ghost
            l.roads = realm.roads; l.people = realm.people
            l.busy = new Set(realm.base.buildings.filter(b => { const w = Lane.of(b.kind); return w !== undefined && (realm.routes.some(r => r.from === b.id) || realm.towns.some(t => t.way === w)) }).map(b => b.id))
            field.show(l)
        }
        field.isBusy = f?.isRunning === true
        field.isAlive = this.isVillageShown && this.isWatched && !this.panel && !plan && this.settings.hasLife && !field.field.isCalm()
        this.changed()
    }
    private get ghost(): Ghost | undefined {
        const s = this.spot, h = this.hand, base = this.plan?.base ?? this.realm.base
        if (!s || !h || h.is === "laying") return undefined
        if (h.is === "placing") return { kind: h.kind, level: Kind.isWall(h.kind) ? this.realm.base.wallLevel : 1, at: s, isGood: this.canStand(h.kind, s) && !this.realm.whyNotBuild(h.kind), id: undefined }
        const b = base.building(h.id)
        return b && { kind: b.kind, level: b.level, at: s, isGood: base.fits(b.kind, s, h.id), id: h.id }
    }
    /** An electric fence may also take the place of a wall. */
    private canStand(k: Kind, s: Spot): boolean { const b = this.realm.base, n = Spot.key(s); return b.fits(k, s) || (k === "fence" && b.walls.has(n) && !b.live.has(n)) }
    private get wallInHand(): Kind | undefined { return this.hand?.is === "placing" && Kind.isWall(this.hand.kind) ? this.hand.kind : undefined }

    // MARK: Words and sounds

    /** Words written for a mouse and a keyboard, as they are right for the pointer and the device in use. */
    worded(text: string): string {
        if (this.isTouch) text = text.replace(/hold the button down/g, "hold your finger down").replace(/\bClick/g, "Tap").replace(/\bclick/g, "tap")
        if (this.shell.kind === "android") return text.replace(/\bEsc\b/g, "Back")
        // A touch screen without a back gesture: the buttons of the bar below
        return this.isTouch ? text.replace("Esc ends it.", "“Done” ends it.").replace(/Esc (?:puts it away|leaves it)\./, "Or choose “Put away”.") : text
    }
    /** Every press of a pointer on the page, with its `pointerType`, and every key, without. Browsers allow sounds only after it. */
    touched(pointer?: string): void { this.player.touched(); if (pointer !== undefined) this.isTouch = pointer !== "mouse" }
    say(given: string, sound?: Sound): void {
        const text = this.worded(given)
        if (sound) this.sound(sound)
        this.notice = text
        this.announce(text)
        clearTimeout(this.noticeEnd)
        this.noticeEnd = setTimeout(() => { this.notice = undefined }, 4500)
    }
    closeNotice(): void { clearTimeout(this.noticeEnd); this.notice = undefined }
    announce(text: string): void { this.spoken = { n: this.spoken.n + 1, text } }
    /** The same sound at most a few times a second. */
    sound(s: Sound): void {
        const t = this.beat() / 1000
        if (t - (this.heard.get(s) ?? -1) <= 0.07) return
        this.heard.set(s, t)
        this.player.play(s, this.#settings)
    }
    closeTrouble(): void { this.troubles = this.troubles.slice(1) }
    private settingsChanged(old: Settings): void {
        const s = this.#settings
        this.saved.settings.save(s)
        if (!s.hasTimes && old.hasTimes && this.realm.jobs.length > 0) { this.done(this.realm.finishJobs()); this.saveSoon() }
        if (s.light !== old.light || s.showsReach !== old.showsReach || s.turn !== old.turn || s.hasLife !== old.hasLife) this.refresh()
    }

    // MARK: Saving

    private cannot(what: string, e: Error): void { if (!this.cannotSave.has(what)) { this.cannotSave.add(what); this.addTrouble(`Your ${what} cannot be saved. You can go on playing, but new steps may be lost. ${e.message}`) } }
    /** Many quick steps are saved together a moment later. */
    private saveSoon(): void {
        this.isUnsaved = true
        this.changed()
        this.saving ??= setTimeout(() => this.save(), 400)
    }
    save(): void {
        clearTimeout(this.saving); this.saving = undefined
        // Until the player has chosen between two villages both files stay as they are, and the next start asks again
        if (this.isUnsaved && this.question?.is !== "newer") { this.isUnsaved = false; this.saved.village.save(this.realm) }
        if (this.isChronicleUnsaved) { this.isChronicleUnsaved = false; this.saved.replays.save(this.chronicle) }
    }
    /** What could not be written is tried again with the next step. */
    private listenToSaving(): void {
        const { village, replays, settings } = this.saved
        village.onWritten = e => { if (e) { this.isUnsaved = true; this.cannot("village", e) } else this.cannotSave.delete("village") }
        replays.onWritten = e => { if (e) { this.isChronicleUnsaved = true; this.cannot("battles", e) } else this.cannotSave.delete("battles") }
        settings.onWritten = e => { if (e) this.cannot("settings", e); else this.cannotSave.delete("settings") }
    }
    /** Waits until everything is on the disk. */
    finishSaving(): Promise<void> { return this.saved.finish() }
    /** The app is left, closed, or ends. `isLast`: nothing may come after it, so the promise waits for the disk. What counts is given to the shell before the first wait. */
    async leave(isLast = true): Promise<void> {
        this.isHolding = false; this.isLaying = false; this.isDragging = false; this.isHauling = false
        const f = this.fight
        if (f?.isRunning) { f.isPaused = true; this.refresh() }
        this.noteRaid()
        this.passTime()
        this.isUnsaved = true
        this.save()
        if (!isLast) return
        await this.finishSaving()
        // What could not be written gets a second chance: there is no next step
        if (this.isUnsaved || this.isChronicleUnsaved) { this.save(); await this.finishSaving() }
    }
    private noteRaid(): void {
        const f = this.fight
        if (!f || !this.realm.raid) return
        if (f.kind.is === "raid" && f.isBegun) { this.realm.note(f.battle); this.isUnsaved = true }
        if (f.kind.is === "defence") { this.realm.noteStep(f.battle.step); this.isUnsaved = true }
    }

    // MARK: From one device to another

    async exportVillage(): Promise<void> {
        if (this.isCarrying) return
        this.isCarrying = true
        try {
            this.noteRaid()
            this.passTime()
            if (await this.shell.exportFile("Clan Keep Village.json", this.saved.exported(this.realm, this.chronicle, this.#settings))) this.say("Your village is in the file. You can import it on another device.", "done")
        } catch (e) { this.say(`The file could not be written. ${(e as Error).message}`, "no") } finally { this.isCarrying = false }
    }
    /** Lets the player choose a file, and asks before anything is replaced. */
    async importVillage(): Promise<void> {
        if (this.isCarrying) return
        this.isCarrying = true
        try {
            const file = await this.shell.importFile()
            if (!file) return
            const c = Saved.carried(file.text)
            this.carried = c
            this.question = { is: "import", text: `The village in “${file.name}” has a Keep of level ${c.realm.level} and ${c.realm.allStars} stars. It takes the place of your village here, which has a Keep of level ${this.realm.level} and ${this.realm.allStars} stars. Your village here is kept in a file of its own.` }
            this.announce(`Import this village? ${this.question.text}`)
        } catch (e) { this.say(e instanceof NotCarried ? e.message : `The file could not be read. ${(e as Error).message}`, "no") } finally { this.isCarrying = false }
    }
    /** The answer to the question is yes. */
    async takeImported(): Promise<void> {
        const c = this.carried
        if (!c || (this.question?.is !== "import" && this.question?.is !== "newer") || this.isCarrying) return
        this.question = undefined; this.carried = undefined
        this.isCarrying = true
        if (this.fight?.isRunning) this.fight.isPaused = true
        // What is here is kept as it is now
        this.noteRaid(); this.isUnsaved = true; this.save()
        try { await this.saved.replace(c) } catch (e) { this.say(`The village could not be imported, and yours stays as it was. ${(e as Error).message}`, "no"); return } finally { this.isCarrying = false }
        clearTimeout(this.saving); this.saving = undefined
        this.isUnsaved = false
        this.fight = undefined; this.plan = undefined; this.hand = undefined; this.spot = undefined; this.picked = undefined; this.cursor = undefined; this.question = undefined; this.areRaidersNear = false
        this.realm = c.realm
        if (c.chronicle) { this.chronicle = c.chronicle; this.isChronicleUnsaved = false }
        if (c.settings) this.#settings = c.settings
        this.page = "village"
        this.enter()
        this.refresh()
        if (!this.fight) { this.field.fit(); this.say("Your village is here.", "done") }
        this.saveSoon()
    }

    // MARK: Time

    private runClock(): void {
        clearInterval(this.clock); this.clock = undefined
        this.passTime()
        if (this.isWatched) this.clock = setInterval(() => this.tick(), 1000)
    }
    tick(): void {
        this.field.check()
        this.passTime()
        // Raiders come only while nothing else is going on
        if (!this.isVillageShown || this.fight || this.plan || this.hand || this.question || this.areRaidersNear || this.showsWelcome || !this.settings.hasRaiders || this.isRaidOn || this.isCarrying) return
        // Not in the middle of a list or a choice: the next Return would let them in
        if (this.realm.play(1) && !this.panel && !this.picked) { this.areRaidersNear = true; this.sound("horn"); this.announce("Raiders are at the border.") }
    }
    private passTime(): void {
        if (this.realm.syncFestival(this.now())) this.saveSoon()
        const p = this.realm.pass(this.now())
        if (p.done.length > 0) this.done(p.done)
        // What the quarries bring is worked out from the time anyway, so it need not be written every second
        if (p.stone + p.honey + p.coins > 0 || Object.keys(p.goods).length > 0) { this.isUnsaved = true; this.changed() }
        if (p.age) { this.say(`Your home is a ${Age.name(p.age)} now! ${number(Age.gift(p.age))} coins for everybody’s work.`, "done"); this.saveSoon(); this.refresh() }
        if (p.done.length > 0) this.saveSoon()
        if ((this.realm.jobs.length > 0 || p.done.length > 0) && this.isVillageShown) this.refresh()
    }
    claimFestival(index: number): void {
        if (this.realm.syncFestival(this.now())) this.saveSoon()
        if (!this.realm.claimFestival(index)) return
        this.saveSoon()
        this.say("Festival reward collected.", "done")
    }
    private done(what: readonly JobWhat[]): void {
        this.plan?.follow(this.realm.base)
        // One notice for all: a second one would take the place of the first
        const told = what.flatMap(w => {
            if (w.is === "troop") return [`${Troop.name(w.troop)}: now rank ${this.realm.ranks[Troop.number(w.troop)]}.`]
            const b = this.realm.base.building(w.id)
            return b ? [`${Kind.name(b.kind)} is now level ${b.level}.`] : []
        })
        if (told.length > 0) this.say(told.join("\n"), "done")
        this.refresh()
    }
    private pageChanged(): void {
        this.closeNotice()
        this.hover = undefined; this.question = undefined; this.showsMore = false; this.isHolding = false
        if (this.page !== "village") { this.hand = undefined; this.spot = undefined }
        this.cursor = undefined
        // A battle that nobody sees waits
        const f = this.fight
        if (f && f.page !== this.page) {
            if (f.isRunning) f.isPaused = true
            this.noteRaid()
            // Nothing is lost with these
            if (!this.isRaidOn) this.fight = undefined
            this.save()
        }
        this.refresh()
        this.field.fit()
        if (this.page === "raids" && !this.fight) this.field.drawAhead(AppModel.landOf(this.target))
    }

    // MARK: The village

    private attempt(sound: Sound, work: () => void): boolean {
        try { work() } catch (e) { if (!(e instanceof Refused)) throw e; this.say(Refusal.text(e.why), "no"); return false }
        this.sound(sound)
        this.saveSoon()
        this.refresh()
        return true
    }
    // MARK: Life, trade and the country

    toggle(l: Law): void { this.attempt("tap", () => this.realm.toggle(l)) }
    sellGoods(g: Goods, n: number): void { this.attempt("tap", () => this.realm.sellGoods(g, n)) }
    buyGoods(g: Goods, n: number): void { this.attempt("tap", () => this.realm.buyGoods(g, n)) }
    send(from: number, village: number, gives: Goods, wants?: Goods): void { this.attempt("done", () => { this.realm.send(from, village, gives, wants) }) }
    stop(r: Route): void { this.realm.stop(r.id); this.sound("tap"); this.saveSoon() }
    found(s: Site): void { if (this.attempt("build", () => this.realm.found(s))) this.say(`${Site.name(s)} is founded.`) }
    raiseTown(s: Site): void { this.attempt("build", () => this.realm.raiseTown(s)) }
    join(s: Site, w: Lane): void { if (this.attempt("build", () => this.realm.join(s, w))) this.say(`${Site.name(s)} is joined. What it makes comes home now.`) }

    choose(k: Kind): void {
        const r = this.realm.whyNotBuild(k)
        if (r) { this.say(Refusal.text(r), "no"); return }
        const first = this.firstPlace(k)
        if (!first) { this.say(this.realm.landPrice ? "There is no room left for this. Buy more land, or sell something first." : "There is no room left for this. Move or sell something first.", "no"); return }
        this.picked = undefined
        this.hand = { is: "placing", kind: k }
        this.panel = undefined
        this.spot = first
        this.cursor = first
        this.sound("tap")
        this.say(k === "wall" ? "Click or draw to set walls. Esc ends it." : Kind.isWall(k) ? "Click or draw, also over walls that stand. Esc ends it." : `Click where the ${Kind.name(k)} shall stand. Esc puts it away.`)
        this.refresh()
        this.takeKeys()
    }
    /** The free place nearest to the Keep. */
    firstPlace(k: Kind, without?: number): Spot | undefined { return this.freePlaces(k, without)[0] }
    private freePlaces(k: Kind, without?: number): Spot[] {
        const n = Kind.size(k), far = (s: Spot) => (s.x * 2 + n - 32) ** 2 + (s.y * 2 + n - 32) ** 2
        return (this.plan?.base ?? this.realm.base).places(k, without).sort((a, b) => far(a) - far(b) || Spot.key(a) - Spot.key(b))
    }
    private put(s: Spot): void {
        const h = this.hand
        if (!h || h.is === "laying") return
        if (h.is === "placing") {
            const k = h.kind
            if (!this.attempt("build", () => { this.realm.build(k, s) })) return
            // Walls go on, everything else once
            if (Kind.isWall(k) || (!Kind.isSingle(k) && (this.placesMany || this.isShift))) {
                this.refresh()
                const r = this.realm.whyNotBuild(k)
                if (r) { this.letGo(); this.say(Refusal.text(r)) } else if (!Kind.isWall(k) && !this.firstPlace(k)) { this.letGo(); this.say("There is no room left for another one.") }
            } else { this.hand = undefined; this.spot = undefined; this.cursor = undefined; const b = this.realm.base.buildingAt(s); if (b) this.picked = { is: "building", id: b.id }; this.refresh() }
            return
        }
        const id = h.id, plan = this.plan
        if (plan) {
            const k = plan.base.building(id)?.kind
            if (!k || !plan.base.fits(k, s, id)) { this.say(Refusal.text({ is: "place" }), "no"); return }
            plan.change(b => { b.building(id)!.at = s })
            this.sound("build")
        } else if (!this.attempt("build", () => this.realm.move(id, s))) return
        this.hand = undefined; this.spot = undefined
        this.refresh()
    }
    /** Takes a card of the build list in hand. */
    take(i: BuildItem): void {
        if (i.is === "kind") { this.choose(i.kind); return }
        const r = BuildItem.refusal(i, this.realm)
        if (r) { this.say(Refusal.text(r), "no"); return }
        this.panel = undefined; this.picked = undefined; this.spot = undefined; this.hand = { is: "laying", ground: i.ground }; this.sound("tap"); this.refresh(); this.takeKeys()
        this.say(i.ground ? "Click or draw where it shall lie. Esc ends it." : "Click or draw over what shall go. Esc ends it.")
    }
    /** Lays or takes up every square from the last one to this, so that a quick hand leaves no gaps. */
    private draw(g: Ground | undefined, s: Spot): void {
        let { x, y } = this.drawn ?? s, n = 0
        const way = [Spot.at(x, y)]
        while (x !== s.x || y !== s.y) { const dx = s.x - x, dy = s.y - y; if (Math.abs(dx) >= Math.abs(dy)) x += Math.sign(dx); else y += Math.sign(dy); way.push(Spot.at(x, y)) }
        this.drawn = s
        for (const w of way) {
            const now = this.realm.base.groundAt(w)
            if (!g ? !now : now === g || (g === "road" && now === "bridge") || (g === "rail" && now === "railBridge") || (g === "water" && (now === "bridge" || now === "railBridge"))) continue
            const r = g ? this.realm.whyNotLay(g, w) : this.realm.whyNotClear(w)
            if (r) { if (way.length === 1 || r.is !== "place") { this.say(Refusal.text(r), "no"); break } continue }
            if (g) this.realm.lay(g, w); else this.realm.clear(w)
            n += 1
        }
        if (n > 0) { this.sound(g ? "build" : "tap"); this.saveSoon() }
        this.refresh()
    }
    startMoving(id: number): void { this.hand = { is: "moving", id }; this.spot = this.realm.base.building(id)?.at; this.cursor = this.spot; this.sound("tap"); this.refresh(); this.say("Click where it shall stand. Esc leaves it."); this.takeKeys() }
    raise(id: number): void { if (this.attempt("build", () => this.realm.raise(id))) this.finishIfWithoutTimes() }
    private finishIfWithoutTimes(): void { if (!this.settings.hasTimes) { this.done(this.realm.finishJobs()); this.saveSoon() } }
    raiseWalls(): void { if (this.attempt("build", () => this.realm.raiseWalls())) this.say(`All walls are now level ${this.realm.base.wallLevel}.`, "done") }
    static purseWords(p: Purse): string { return [p.stone > 0 ? `${number(p.stone)} stone` : "", p.honey > 0 ? `${number(p.honey)} honey` : ""].filter(Boolean).join(" and ") }
    /** Nothing is sold by one click. */
    askSell(id: number): void {
        const r = this.realm.whyNotSell(id)
        if (r) this.say(Refusal.text(r), "no"); else { this.question = { is: "sell", id }; this.sound("tap") }
    }
    sell(id: number): void {
        this.question = undefined
        const b = this.realm.base.building(id)
        if (!b) return
        const words = `${Kind.name(b.kind)} sold for ${AppModel.purseWords(Realm.worth(b))}.`
        if (!this.attempt("tap", () => { this.realm.sell(id) })) return
        if (this.isPicked(id)) { this.picked = undefined; this.refresh() }
        this.say(words)
    }
    private isPicked(id: number): boolean { return this.picked?.is === "building" && this.picked.id === id }
    askLand(): void {
        if (this.plan || this.areRaidersNear) return
        this.panel = undefined; this.picked = undefined; this.hand = undefined; this.spot = undefined
        this.question = { is: "land" }
        this.sound("tap"); this.refresh()
    }
    askHire(): void {
        if (this.fight || this.plan || this.page !== "village" || this.areRaidersNear) return
        this.letGo()
        this.question = { is: "hire" }
        const r = this.realm.whyNotHire
        this.announce(`Building crews. ${r ? Refusal.text(r) : "You can hire another one."}`)
    }
    hire(): void { this.question = undefined; if (this.attempt("done", () => this.realm.hire())) this.say(`You now have ${this.realm.crews} building crews.`) }
    buyLand(): void {
        this.question = undefined
        if (this.attempt("done", () => this.realm.enlarge())) { const l = this.realm.base.land, n = l.high - l.low; this.say(`Your land is now ${n} by ${n} squares.`) }
    }
    takeWall(): void {
        if (this.picked?.is !== "wall") return
        this.realm.removeWall(this.picked.at)
        this.picked = undefined
        this.sound("tap"); this.saveSoon(); this.refresh()
    }
    pick(p: Pick | undefined): void {
        if (this.plan) return
        if (p) { this.panel = undefined; this.hand = undefined; this.spot = undefined; this.areRaidersNear = false }
        this.picked = p
        if (p) this.sound("tap")
        this.refresh()
    }
    /** Esc: one thing after the other. */
    letGo(): void {
        if (this.question) { this.question = undefined; return }
        if (this.showsMore) { this.showsMore = false; return }
        if (this.hand || this.isDragging) { this.hand = undefined; this.spot = undefined; this.isDragging = false; this.cursor = undefined } else if (this.picked) this.picked = undefined; else if (this.panel) this.panel = undefined; else if (this.notice !== undefined) this.closeNotice(); else this.cursor = undefined
        this.refresh()
    }
    /** Android's back button: one thing after the other. False: nothing is open any more, and the app may go to the background. */
    back(): boolean {
        if (this.question || this.showsMore || this.hand || this.picked || this.panel) { this.letGo(); return true }
        if (this.showsWelcome) { this.hidesWelcome = true; return true }
        if (this.areRaidersNear) { this.sendRaidersAway(); return true }
        if (this.plan) { this.endPlan(false); return true }
        const f = this.shownBattle
        if (f && (f.isDone || !f.isBegun || f.kind.is === "replay")) { this.close(); return true }
        if (f?.isRunning) { this.pause(); return true }
        if (this.page !== "village") { this.page = "village"; return true }
        return false
    }
    follow(a: Advice): void {
        switch (a.is) {
            case "build": this.choose(a.kind); break
            case "raise": { this.pick({ is: "building", id: a.n }); const b = this.realm.base.building(a.n); if (b) this.field.reveal(b.at); break }
            case "land": this.askLand(); break
            case "walls": { const w = Spot.sorted(this.realm.base.walls)[0]; if (w) this.pick({ is: "wall", at: w }); break }
            case "train": this.panel = "army"; break
            case "smith": this.panel = "smithy"; break
            case "raid": this.target = a.n > 0 ? { is: "village", n: a.n } : { is: "endless", number: Number(this.start() % 999_999n) + 1, strength: this.realm.level }; this.page = "raids"; break
            case "wait": break
        }
    }

    // MARK: Troops

    train(x: Troop | Help): void { this.attempt("train", () => this.realm.train(x)) }
    dismiss(x: Troop | Help): void { this.realm.dismiss(x); this.sound("tap"); this.saveSoon() }
    trainAgain(): void { if (this.realm.trainAgain() > 0) { this.sound("train"); this.saveSoon() } else this.say("Nothing more fits, or there is not enough honey.", "no") }
    raiseTroop(t: Troop): void { if (this.attempt("build", () => this.realm.raiseTroop(t))) this.finishIfWithoutTimes() }

    // MARK: Planning

    startPlan(): void {
        if (this.areRaidersNear || this.plan) return
        this.question = undefined
        this.panel = undefined; this.picked = undefined; this.hand = undefined; this.spot = undefined; this.cursor = undefined
        this.plan = new Plan(this.realm.base)
        this.sound("tap"); this.refresh(); this.takeKeys()
    }
    planUndo(): void { const p = this.plan, b = p?.undo.pop(); if (!p || !b) return; p.redo.push(p.base); p.base = b; this.hand = undefined; this.spot = undefined; this.sound("tap"); this.refresh() }
    planRedo(): void { const p = this.plan, b = p?.redo.pop(); if (!p || !b) return; p.undo.push(p.base); p.base = b; this.hand = undefined; this.spot = undefined; this.sound("tap"); this.refresh() }
    planWalls(on: boolean): void { if (this.plan) this.plan.isWalls = on; this.hand = undefined; this.spot = undefined; this.refresh() }
    planTakeAllWalls(): void { const p = this.plan; if (p) { p.change(b => { b.walls = new Set(); b.live = new Set() }); p.isWalls = true } this.hand = undefined; this.spot = undefined; this.sound("tap"); this.refresh() }
    endPlan(uses: boolean, isSure = false): void {
        const p = this.plan
        if (!p) return
        if (!uses && !isSure && !sameBase(p.base, p.start)) { this.question = { is: "dropPlan" }; return }
        this.question = undefined
        if (uses && !this.attempt("done", () => this.realm.take(p.base.copy()))) return
        this.plan = undefined; this.hand = undefined; this.spot = undefined; this.cursor = undefined
        if (uses) this.say(p.inHand > 0 ? `Your village stands as planned. ${p.inHand} walls went back for ${AppModel.purseWords(purse(p.inHand * Realm.wallPrice, p.liveInHand * Kind.price("fence", 1).honey))}.` : "Your village stands as planned.")
        this.refresh()
    }

    // MARK: Battles

    /** A raid that counts must end before anything else is fought. */
    private isFree(): boolean {
        if (!this.isRaidOn) return true
        this.say("Your troops are still out on a raid. End it first.", "no")
        return false
    }
    static titleOf(t: Target): string { return t.is === "village" ? Campaign.villages[t.n - 1]?.name ?? "Raid" : t.is === "endless" ? `Village ${t.number}, strength ${t.strength}` : "Raiders at home" }
    /** The land a village lies in; the player's own lies in the vale. */
    static landOf(t: Target): Land { return t.is === "village" ? Campaign.villages[Math.max(0, Math.min(Campaign.villages.length, t.n) - 1)].land : t.is === "endless" ? Land.allCases[Math.abs(t.number % 5)] : "vale" }
    private open(f: Fight): void {
        this.fight = f
        this.closeNotice()
        this.panel = undefined; this.picked = undefined; this.hand = undefined; this.spot = undefined; this.cursor = undefined; this.areRaidersNear = false; this.question = undefined
        this.page = f.page
        this.refresh()
        this.field.fit()
        this.takeKeys()
    }
    scout(t: Target): void {
        if (!this.isFree()) return
        const s = this.realm.setup(t)
        if (!s) return
        this.open(this.fights.live({ is: "raid", target: t }, "raids", AppModel.titleOf(t), new Battle(s)))
        this.sound("tap")
        if (!s.army.canFight) this.say("You have no troops yet. You can look round; train some in your village first.")
    }
    practise(): void {
        if (!this.isFree()) return
        const s = this.realm.setup({ is: "home" })
        if (!s) return
        if (!s.army.canFight) { this.panel = "army"; this.say("Train some troops first. Practice costs none of them.", "no"); return }
        this.open(this.fights.live({ is: "practice" }, "village", "Practice", new Battle(s)))
    }
    startLesson(n: number): void {
        if (!this.isFree()) return
        const l = Lesson.all.find(l => l.id === n)
        if (!l) return
        this.change(s => { s.hasSeenLesson = true })
        this.open(this.fights.live({ is: "lesson", n }, "learn", l.title, new Battle(l.setup.copy())))
    }
    watch(e: Entry): void {
        if (!this.isFree()) return
        if (!e.replay.isCurrent) { this.say("This battle was fought by older rules and cannot be shown any more.", "no"); return }
        const f = this.fights.replayed({ is: "replay", entry: e }, "battles", AppModel.titleOf(e.target), e.replay)
        f.speed = this.settings.speed
        this.open(f)
    }
    /** How fast the battle runs. For replays it is kept. */
    setSpeed(n: number): void { const f = this.fight; if (!f) return; f.speed = n; if (f.kind.is === "replay") this.change(s => { s.speed = n }); this.changed() }
    meetRaiders(): void {
        if (!this.isFree() || this.plan) return
        this.areRaidersNear = false
        this.passTime()
        const r = this.realm.beginAttack(this.start())
        if (!r) return
        this.isUnsaved = true; this.save()
        this.open(this.fights.replayed({ is: "defence" }, "village", "Raiders at home", r))
        this.sound("horn")
    }
    sendRaidersAway(): void { this.areRaidersNear = false; this.realm.sendRaidersAway(this.start()); this.saveSoon(); this.say("The raiders turn back. Nothing is lost.") }
    /** A raid that was going on when the app ended. */
    private resume(): void {
        const r = this.realm.raid
        if (!r) return
        let f: Fight
        if (r.target.is === "home") {
            const whole = this.realm.attack
            if (!whole) return
            f = this.fights.replayed({ is: "defence" }, "village", "Raiders at home", whole, r.replay.step)
        } else { f = this.fights.live({ is: "raid", target: r.target }, "raids", AppModel.titleOf(r.target), r.replay.battle(r.replay.step)); f.isBegun = true }
        f.isPaused = true
        this.open(f)
        if (f.isAtEnd) this.finish(); else this.notice = "This battle was going on when you left. Go on whenever you like."
    }

    /** Where the pointer is, in the field. Does nothing for replays. */
    order(x: number, y: number): void {
        const f = this.shownBattle
        if (!f?.isLive || f.isDone || this.question) return
        const c = f.choice
        if (!c) { if (f.battle.left.count > 0) this.say("Choose a troop below first.", "no"); else this.say("Everybody has landed.", "no"); return }
        // A click on a covered field only goes on
        if (f.isPaused) { this.pause(); return }
        const px = Math.trunc(x * 1000), py = Math.trunc(y * 1000), isFirst = !f.isBegun
        // Helps make sense only once somebody is there
        if (isFirst && c.is === "help") { this.say("Land some troops first.", "no"); return }
        const r = f.give(c.is === "troop" ? { is: "land", troop: c.troop } : { is: "help", help: c.help }, px, py)
        switch (r) {
            case undefined:
                if (f.kind.is === "raid") {
                    if (isFirst) {
                        if (!this.realm.begin(f.kind.target, f.battle)) { this.fight = undefined; this.isHolding = false; this.say("Your army has changed. Look at the village again.", "no"); this.refresh(); return }
                        this.isUnsaved = true; this.save()
                    } else { this.realm.note(f.battle); this.saveSoon() }
                }
                if (c.is === "troop") { this.sound("land"); if (f.battle.left.get(c.troop) === 0) this.nextChoice(f) } else { this.sound("help"); this.happen(f.battle.events.filter(e => e.is === "fell"), f.battle); if (f.battle.left.get(c.help) === 0) this.nextChoice(f) }
                break
            case "place": this.say(c.is === "help" ? "Outside the field." : "Too near to the village. Land outside the white line.", "no"); this.isHolding = false; break
            case "none": this.say("None of these are left.", "no"); this.isHolding = false; this.nextChoice(f); break
            case "over": break
        }
        this.refresh()
    }
    private nextChoice(f: Fight): void {
        this.isHolding = false
        const troop = Troop.allCases.find(t => f.battle.left.get(t) > 0), help = Help.allCases.find(h => f.battle.left.get(h) > 0)
        f.choice = troop ? { is: "troop", troop } : help && { is: "help", help }
        this.refresh()
    }
    /** `choose` of a troop or a help in a battle. */
    chooseFighter(c: Choice): void {
        const f = this.shownBattle
        if (!f?.isLive) return
        if (f.battle.left.get(c.is === "troop" ? c.troop : c.help) <= 0) { this.say("None of these are left.", "no"); return }
        f.choice = c
        this.sound("tap")
        this.refresh()
        this.takeKeys()
    }
    /** Not while a question waits: the battle would run behind the card. */
    get canPause(): boolean { const f = this.shownBattle; return !this.question && f !== undefined && f.isBegun && !f.isDone }
    pause(): void { const f = this.shownBattle; if (!this.canPause || !f) return; f.isPaused = !f.isPaused; if (f.isPaused) { this.noteRaid(); this.save() } this.refresh() }
    callHome(isSure = false): void {
        const f = this.shownBattle
        if (!f || f.isDone) return
        if (!f.isBegun) { this.close(); return }
        if (!f.isLive) { if (f.kind.is === "defence") { f.go(Rules.longest); this.finish() } else this.close(); return }
        if (!isSure && f.kind.is === "raid") { this.question = { is: "callHome" }; f.isPaused = true; this.noteRaid(); this.refresh(); return }
        this.question = undefined
        f.give({ is: "home" })
        this.finish()
    }
    seek(step: number): void { const f = this.shownBattle; if (f?.kind.is !== "replay") return; f.go(step); this.field.field.end(); this.refresh(); if (f.isAtEnd) this.finish() }
    /** Every frame, while something moves. */
    frame(seconds: number): void {
        const f = this.shownBattle
        if (f?.isRunning) {
            const p = this.pointer, status = f.status
            if (this.isHolding && p) { this.sinceLanding += seconds; while (this.sinceLanding > 0.1 && this.isHolding) { this.sinceLanding -= 0.1; this.order(p.x, p.y) } }
            f.pass(seconds, (e, b) => this.happen(e, b))
            this.field.field.draw(f.battle, f.before, f.part)
            this.sinceNote += seconds
            if (this.sinceNote > 5) { this.sinceNote = 0; this.noteRaid(); if (this.isUnsaved) this.saveSoon() }
            if (f.battle.isOver || f.isAtEnd) this.finish()
            if (f.status !== status) this.changed()
        }
        this.field.rest()
    }
    private happen(events: readonly Event[], b: Battle): void {
        if (events.length === 0) return
        this.field.field.happen(events, b)
        for (const e of events) {
            if (e.is === "fell") { const k = b.pieces[e.n].kind; this.sound(k === "wall" ? "stone" : "fall"); if (k === "keep") this.announce("The Keep has fallen.") }
            else if (e.is === "shot") { if (e.kind === "nest") this.sound("shot"); else if (e.kind === "thrower" || e.kind === "kite" || e.kind === "mortar" || e.kind === "missiles") this.sound("stone") }
            else if (e.is === "burst" && e.kind !== "shell" && e.kind !== "storm") this.sound("thud")
        }
    }
    /** The battle is over: what was won is stored in the same step. */
    private finish(): void {
        const f = this.fight
        if (!f || f.isDone) return
        this.isHolding = false
        const k = f.kind
        if (k.is === "raid") {
            const r = this.realm.settle(f.battle)
            if (r) {
                f.report = r
                this.chronicle.add(r, Replay.of(f.battle), this.now())
                this.isChronicleUnsaved = true
                const t = r.target
                if (t.is === "village" && r.newStars > 0 && this.realm.starCount(t.n) === r.newStars && t.n < Campaign.villages.length) this.target = { is: "village", n: t.n + 1 }
            }
            this.isUnsaved = true; this.save()
        } else if (k.is === "defence") {
            const whole = f.whole, r = whole && this.realm.settleAttack()
            if (whole && r) {
                f.report = r
                this.chronicle.add(r, new Replay(whole.rules, whole.setup, whole.orders, f.battle.step), this.now())
                this.isChronicleUnsaved = true
            }
            this.isUnsaved = true; this.save()
        }
        f.isDone = true
        f.isPaused = false
        this.closeNotice()
        f.look()
        this.question = undefined
        const o = f.battle.outcome, isHome = k.is === "defence" || (k.is === "replay" && k.entry.target.is === "home")
        if (k.is !== "replay") this.sound((isHome ? !o.keep : o.isWin) ? "win" : "lose")
        this.announce(`The battle is over. ${o.stars} ${o.stars === 1 ? "star" : "stars"}, ${o.share} percent.`)
        this.refresh()
    }
    close(): void {
        if (!this.fight || this.isRaidOn) return
        this.fight = undefined
        this.question = undefined
        this.cursor = undefined
        this.refresh()
        this.field.fit()
    }
    watchAgain(): void {
        const f = this.fight
        if (!f?.isDone) return
        if (f.kind.is === "replay") { f.go(0); f.isPaused = false; this.field.field.end(); this.refresh(); return }
        const e = f.report && this.chronicle.entries.find(e => e.id === f.report!.id)
        if (e) { this.close(); this.watch(e) }
    }
    tryAgain(): void {
        const f = this.fight
        if (!f?.isDone) return
        if (f.kind.is === "lesson") this.startLesson(f.kind.n); else if (f.kind.is === "practice") this.practise()
    }

    // MARK: Lists by keys

    static readonly buildGroups = buildGroups
    static readonly buildColumns = 9
    get buildItems(): readonly BuildItem[] { return buildGroups[this.buildTab].items }
    turnTab(d: number): void { this.buildTab = (this.buildTab + d + buildGroups.length) % buildGroups.length; this.row = undefined; this.announce(buildGroups[this.buildTab].name) }
    openTab(n: number): void { this.buildTab = n; this.row = undefined; this.sound("tap") }
    /** To the card beside, or with `isDown` to the one above or below: the same column, or the last of a shorter row. */
    private moveRow(d: number, isDown = false): void {
        const { panel, realm, row } = this
        if (!panel || panel === "life") return
        const most = panel === "build" ? this.buildItems.length : Troop.allCases.length + (panel === "army" ? Help.allCases.length : 0)
        const wide = panel === "build" ? AppModel.buildColumns : TroopRows.columns, lines = Math.trunc((most + wide - 1) / wide)
        const n = row === undefined ? (d > 0 ? 0 : most - 1) : isDown ? Math.min(most - 1, (Math.trunc(row / wide) + d + lines) % lines * wide + row % wide) : (row + d + most) % most
        this.row = n
        const why = (r: Refusal | undefined): string => r ? Refusal.text(r) : ""
        if (panel === "build") { const i = this.buildItems[n]; this.announce(i.is === "kind" ? `${Kind.name(i.kind)}, ${realm.base.count(i.kind)} built. ${why(realm.whyNotBuild(i.kind))}` : `${BuildItem.name(i)}. ${BuildItem.about(i)}`) }
        else if (panel === "army") { const x = AppModel.fighterAt(n); this.announce(`${n < Troop.allCases.length ? Troop.name(x as Troop) : Help.name(x as Help)}, ${realm.army.get(x)}. ${why(realm.whyNotTrain(x))}`) }
        else { const t = TroopRows.all[n]; this.announce(`${Troop.name(t)}, rank ${realm.ranks[Troop.number(t)]}. ${why(realm.whyNotRaiseTroop(t))}`) }
    }
    private static fighterAt(n: number): Troop | Help { return n < Troop.allCases.length ? TroopRows.all[n] : Help.allCases[n - Troop.allCases.length] }
    /** The pointer came over a card. A list that is just closing has no say. */
    /** Nor has a card of the build list that was open before: it can stand further on than the new list is long. */
    pointAt(n: number, list: Panel): void { if (this.panel === list && (list !== "build" || n < this.buildItems.length)) this.row = n }
    /** The marked card of this list; undefined while it closes. */
    rowIn(list: Panel): number | undefined { return this.panel === list ? this.row : undefined }
    private useRow(): void {
        const n = this.row
        if (n === undefined) { this.moveRow(1); return }
        switch (this.panel) {
            case "build": this.take(this.buildItems[n]); break
            case "army": this.train(AppModel.fighterAt(n)); break
            case "smithy": this.raiseTroop(TroopRows.all[n]); break
        }
    }
    private takeRow(): void { if (this.panel === "army" && this.row !== undefined) this.dismiss(AppModel.fighterAt(this.row)) }
    raisePicked(): void { if (this.picked?.is === "building") this.raise(this.picked.id); else if (this.picked) this.raiseWalls() }
    sellPicked(): void { if (this.picked?.is === "building") this.askSell(this.picked.id); else if (this.picked) this.takeWall() }
    movePicked(): void { if (this.picked?.is === "building") this.startMoving(this.picked.id) }
    /** The next village on the raid page that is open. */
    nextTarget(d: number): void {
        const t = this.target, n = t.is === "village" ? Math.min(Campaign.villages.length, Math.max(1, t.n + d)) : this.realm.nextVillage ?? 30
        if (!this.realm.isOpen(n)) return
        this.target = { is: "village", n }; this.sound("tap")
        this.announce(`${AppModel.titleOf(this.target)}, ${this.realm.starCount(n)} of 3 stars`)
    }

    // MARK: The field's pointer and keys

    private takeKeys(): void { queueMicrotask(() => this.field.takeKeys()) }
    private wire(): void {
        this.listenToSaving()
        const { field, shell } = this
        field.field.onFrame = s => this.frame(s)
        field.field.onDressed = () => { const f = this.shownBattle; if (f) field.field.draw(f.battle, f.before, f.part) }
        field.onCalm = () => this.refresh()
        field.onTurn = d => this.turnView(d)
        field.takesRows = () => this.arrowsGoThroughRows
        field.onSight = s => { const o = this.sight; if (s.x !== o.x || s.y !== o.y || s.width !== o.width || s.height !== o.height) this.sight = { ...s } }
        field.onPress = (x, y) => this.press(x, y)
        field.onDrag = (x, y) => this.drag(x, y)
        field.onRelease = (x, y, isClick) => this.release(x, y, isClick)
        field.onDrop = () => this.drop()
        field.onHover = (x, y) => this.hovered(x, y)
        field.onKey = k => this.key(k)
        field.places = () => this.places
        field.onPlace = id => this.place(id)
        field.title = () => this.fieldTitle
        shell.on.back = () => this.back()
        shell.on.paused = () => { this.isAway = true; this.stand() }
        shell.on.resumed = () => { this.isAway = false; this.stand() }
        shell.on.front = () => this.stand()
        shell.on.closing = () => { this.isWatched = false; return this.leave() }
    }
    /** Seen and in front, or not: then the clock stands, nothing is heard, and everything is given to the disk at once. */
    private stand(): void {
        const is = !this.isAway && this.shell.inFront
        this.player.front(is)
        if (!is) void this.leave(false)
        this.isWatched = is
    }
    private static spotAt(x: number, y: number): Spot { return Spot.at(Math.floor(x), Math.floor(y)) }
    /** The upper corner of something whose middle is under the pointer. */
    private static corner(k: Kind, x: number, y: number): Spot { const d = (Kind.size(k) - 1) / 2; return AppModel.spotAt(x - d, y - d) }
    private handKind(): Kind | undefined { const h = this.hand; return h?.is === "placing" ? h.kind : h?.is === "moving" ? (this.plan?.base ?? this.realm.base).building(h.id)?.kind : undefined }

    /** With a mouse at once. With a finger when it moves, leaves or stays, since a second one may follow. */
    private begin(work: () => void): Press {
        if (this.isTouch) { this.begun = work; this.begunSoon = setTimeout(() => this.goOn(), 180) } else work()
        return "hold"
    }
    private goOn(): void { clearTimeout(this.begunSoon); const b = this.begun; this.begun = undefined; b?.() }
    private drop(): void {
        clearTimeout(this.begunSoon); this.begun = undefined
        if (this.isDragging && this.hand?.is === "moving") { this.hand = undefined; this.spot = undefined }
        this.isHolding = false; this.isLaying = false; this.isDragging = false; this.isHauling = false
        this.refresh()
    }
    private press(x: number, y: number): Press {
        this.cursor = undefined
        const f = this.shownBattle
        if (f) {
            if (!f.isLive || f.isDone || !f.choice) return "pan"
            this.pointer = { x, y }
            return this.begin(() => { this.sinceLanding = -0.25; this.isHolding = f.choice?.is === "troop"; this.order(x, y) })
        }
        if (this.question) return "pan"
        const s = AppModel.spotAt(x, y), { plan, hand } = this, k = this.wallInHand
        if (plan) {
            if (plan.isWalls) return this.begin(() => { this.isLaying = true; this.isTaking = plan.base.walls.has(Spot.key(s)); this.lay(s) })
            if (hand) return "pan"
            const b = plan.base.buildingAt(s)
            if (b) { this.hand = { is: "moving", id: b.id }; this.spot = b.at; this.isDragging = true; this.refresh(); return "hold" }
            return "pan"
        }
        if (hand?.is === "laying") return this.begin(() => { this.isLaying = true; this.drawn = undefined; this.draw(hand.ground, s) })
        if (k) return this.begin(() => { this.isLaying = true; this.isTaking = false; if (this.canStand(k, s)) this.put(s); else this.say(Refusal.text({ is: "place" }), "no") })
        // A finger has no hover: what is in the hand follows it, and stands where it leaves
        if (this.isTouch && hand) return this.begin(() => { this.isHauling = true; this.drag(x, y) })
        if (!hand && this.pickedBuilding?.covers(s)) { this.isDragging = true; return "hold" }
        return "pan"
    }
    private lay(s: Spot): void {
        const p = this.plan, k = Spot.key(s)
        if (!p) return
        if (this.isTaking) { if (p.base.walls.has(k)) { p.change(b => { b.walls.delete(k); b.live.delete(k) }); this.sound("tap") } }
        else if (p.inHand > 0 && p.base.fits("wall", s)) { const isLive = p.liveInHand > 0; p.change(b => { b.walls.add(k); if (isLive) b.live.add(k) }); this.sound("build") }
        else if (!this.isDragging && p.inHand === 0) { this.say("No walls are in your hand. Click a wall to take it up.", "no"); this.isLaying = false }
        this.refresh()
    }
    private drag(x: number, y: number): void {
        this.goOn()
        const s = AppModel.spotAt(x, y)
        if (this.shownBattle) { this.pointer = { x, y }; return }
        if (this.isLaying) {
            const k = this.wallInHand
            if (this.plan) { if (this.plan.inHand > 0 || this.isTaking) this.lay(s) } else if (this.hand?.is === "laying") { if (!sameSpot(s, this.drawn)) this.draw(this.hand.ground, s) } else if (k && this.canStand(k, s)) this.put(s)
            return
        }
        if (!this.isDragging && !this.isHauling) return
        if (!this.hand && this.picked?.is === "building") this.hand = { is: "moving", id: this.picked.id }
        const k = this.handKind()
        if (k) { const c = AppModel.corner(k, x, y); if (!sameSpot(c, this.spot)) { this.spot = c; this.refresh() } }
    }
    private release(x: number, y: number, isClick: boolean): void {
        this.goOn()
        this.isHolding = false
        try { this.released(x, y, isClick) } finally { this.isLaying = false; this.isDragging = false; this.isHauling = false }
    }
    private released(x: number, y: number, isClick: boolean): void {
        if (this.shownBattle || this.isLaying) return
        const s = AppModel.spotAt(x, y)
        if (this.isDragging) {
            if (isClick) { this.hand = undefined; if (this.plan) this.spot = undefined; else this.pick(undefined); this.refresh(); return }
            if (this.spot && this.hand) { this.put(this.spot); this.hand = undefined; this.spot = undefined; this.refresh() }
            return
        }
        if (!isClick && !this.isHauling || this.question) return
        const k = this.handKind()
        if (k) { const c = AppModel.corner(k, x, y); this.spot = c; this.put(c); this.refresh(); return }
        if (this.plan) return
        const b = this.realm.base.buildingAt(s)
        if (b) this.pick({ is: "building", id: b.id }); else if (this.realm.base.walls.has(Spot.key(s))) this.pick({ is: "wall", at: s }); else { this.picked = undefined; this.panel = undefined; this.refresh() }
    }
    private hovered(x: number, y: number): void {
        const s = AppModel.spotAt(x, y), n = Spot.key(s), k = this.handKind()
        if (!this.shownBattle && k && !this.isDragging) { const c = AppModel.corner(k, x, y); if (!sameSpot(c, this.spot)) { this.spot = c; this.cursor = undefined; this.refresh() } }
        const base = this.shownBattle?.battle.setup.base ?? this.plan?.base ?? this.realm.base, b = base.buildingAt(s), g = base.groundAt(s)
        this.hover = b ? `${Kind.name(b.kind)}, level ${b.level}` : base.live.has(n) ? `Electric Fence, level ${base.wallLevel}` : base.walls.has(n) ? `Wall, level ${base.wallLevel}` : g && (g === "water" ? "Water" : g === "road" ? "Road" : g === "rail" ? "Rails" : "Bridge")
    }
    private get arrowsGoThroughRows(): boolean { const f = this.shownBattle; return f ? f.kind.is === "replay" : this.panel !== undefined && !this.plan }
    private key(k: Key): boolean {
        if (this.question) { if (k.is !== "escape") return false; this.question = undefined; return true }
        const f = this.shownBattle, { plan, hand } = this
        if (!f && this.panel && !plan) {
            switch (k.is) {
                case "arrow": if (k.x !== 0) this.moveRow(k.x); else this.moveRow(k.y, true); return true
                case "tab": if (this.panel === "build") this.turnTab(k.by); else this.moveRow(k.by); return true
                case "enter": this.useRow(); return true
                case "delete": this.takeRow(); return true
            }
        }
        if (f?.kind.is === "replay" && k.is === "arrow") { if (k.x !== 0) this.seek(Math.min(f.length, Math.max(0, f.battle.step + k.x * 5 * Rules.second))); return true }
        switch (k.is) {
            case "arrow": {
                const c = this.cursor ?? this.spot ?? (f ? Spot.at(2, 16) : Spot.at(14, 20)), all = (f?.battle.setup.base ?? this.realm.base).grid.squares
                const on = (v: number) => Math.min(all.high - 1, Math.max(all.low, v)), n = Spot.at(on(c.x + k.x), on(c.y + k.y))
                this.cursor = n
                if (!f && hand) this.spot = n
                this.field.reveal(n)
                this.refresh()
                const base = f?.battle.setup.base ?? plan?.base ?? this.realm.base, b = base.buildingAt(n)
                if (b) this.announce(`${Kind.name(b.kind)}, level ${b.level}`)
                else if (hand?.is === "laying") { const g = base.groundAt(n), r = hand.ground ? this.realm.whyNotLay(hand.ground, n) : this.realm.whyNotClear(n); this.announce(base.walls.has(Spot.key(n)) ? "Wall" : (g ? Ground.name(g) : "Free") + (r ? ", not here" : "")) }
                return true
            }
            case "enter": {
                const c = this.cursor
                if (f) { if (f.isDone) return false; if (!c) { this.cursor = Spot.at(2, 16); this.refresh() } else this.order(c.x + 0.5, c.y + 0.5); return true }
                if (hand?.is === "laying") { if (c) { this.drawn = undefined; this.draw(hand.ground, c) } return true }
                if (hand) { if (this.spot) this.put(this.spot); return true }
                if (!c) return false
                if (plan) {
                    const b = plan.base.buildingAt(c)
                    if (plan.isWalls) { this.isTaking = plan.base.walls.has(Spot.key(c)); this.lay(c) } else if (b) { this.hand = { is: "moving", id: b.id }; this.spot = b.at; this.cursor = b.at; this.refresh() }
                    return true
                }
                const b = this.realm.base.buildingAt(c)
                if (b) { if (this.isPicked(b.id)) this.startMoving(b.id); else this.pick({ is: "building", id: b.id }) } else if (this.realm.base.walls.has(Spot.key(c))) this.pick({ is: "wall", at: c })
                return true
            }
            case "tab": {
                if (f) return false
                if (hand) return true
                // As they are seen: from the top down, and from left to right
                const turn = this.turn, seen = (b: Building) => turn.corner(b.at.x, b.at.y, Kind.size(b.kind))
                const all = [...(plan?.base ?? this.realm.base).buildings].sort((a, b) => { const p = seen(a), q = seen(b); return p[0] + p[1] - q[0] - q[1] || p[0] - q[0] })
                const found = this.cursor ? all.findIndex(b => sameSpot(b.at, this.cursor)) : -1, now = found >= 0 ? found : k.by > 0 ? -1 : 0, b = all[(now + k.by + all.length) % all.length]
                this.cursor = b.at; this.field.reveal(b.at); this.refresh(); this.announce(`${Kind.name(b.kind)}, level ${b.level}`)
                return true
            }
            case "number": { if (!f?.isLive) return false; const c = Slots.choice(k.n, f.battle.setup.army); if (c) this.chooseFighter(c); return true }
            case "space": if (!f) return false; this.pause(); return true
            case "escape":
                if (f) { if (!f.isDone && f.isBegun && f.kind.is !== "replay") return false; this.close() } else if (plan && !hand) this.endPlan(false); else this.letGo()
                return true
            case "delete": if (f || plan || !this.picked) return false; this.sellPicked(); return true
        }
    }

    // MARK: Screen readers

    private side(x: number, y: number): string { const [a, b] = this.turn.point(x, y); return AppModel.sideOf(a, b) }
    /** Where something lies, seen from the middle. */
    static sideOf(x: number, y: number): string {
        const p = Iso.point(x - 16, y - 16)
        if (Math.hypot(p.x, p.y * 2) < 90) return "in the middle"
        // y goes down here, and up on the Mac
        const n = (Math.round(Math.atan2(-p.y * 2, p.x) / (Math.PI / 4)) + 8) % 8
        return ["right", "upper right", "top", "upper left", "left", "lower left", "bottom", "lower right"][n]
    }
    private get fieldTitle(): string {
        const f = this.shownBattle
        if (f) { const o = f.battle.outcome; return `${f.title}. ${f.battle.fighters.filter(x => x.isUp).length} troops on the field, ${f.battle.left.count} waiting, ${o.stars} stars, ${o.share} percent, ${Math.trunc(f.battle.secondsLeft)} seconds left` }
        return this.plan ? "Plan of your village" : `Your village, Keep level ${this.realm.level}`
    }
    private get places(): FieldPlace[] {
        const f = this.shownBattle
        if (f) {
            const c = f.choice
            if (!f.isLive || f.isDone || !c) return []
            if (c.is === "help") { const m = AppModel.crowd(f.battle); return m ? [{ id: "help", words: `Use ${Help.name(c.help)} on the largest group, ${this.side(m.x, m.y)}`, ...m, size: 2 }] : [] }
            return [0, 2, 4, 6, 8, 10, 12, 14].flatMap(d => { const p = Captain.spot(f.battle.setup.base, d); if (!p) return []; const x = p.x / 1000, y = p.y / 1000; return [{ id: `land ${d}`, words: `Land ${Troop.name(c.troop)}, ${this.side(x, y)}`, x, y, size: 1.5 }] })
        }
        const k = this.handKind(), h = this.hand
        if (k) {
            const n = Kind.size(k), seen = new Map<string, Spot>()
            for (const s of this.freePlaces(k, h?.is === "moving" ? h.id : undefined)) { const w = this.side(s.x + n / 2, s.y + n / 2); if (!seen.has(w)) { seen.set(w, s); if (seen.size === 9) break } }
            return [...seen].map(([w, s]) => ({ id: `put ${s.x} ${s.y}`, words: `Put the ${Kind.name(k)} here, ${w}`, x: s.x + n / 2, y: s.y + n / 2, size: n }))
        }
        if (h?.is === "laying") return this.groundPlaces(h.ground)
        return (this.plan?.base ?? this.realm.base).buildings.map(b => {
            const n = Kind.size(b.kind), x = b.at.x + n / 2, y = b.at.y + n / 2
            return { id: `building ${b.id}`, words: `${Kind.name(b.kind)}, level ${b.level}, ${this.side(x, y)}${!this.plan && this.realm.job(b.id) ? ", being raised" : ""}${this.isPicked(b.id) ? ", chosen" : ""}`, x, y, size: n }
        })
    }
    /** The four squares round the one where the last was laid, so that a way can be led on, and one in each direction to begin. */
    private groundPlaces(g: Ground | undefined): FieldPlace[] {
        const can = (s: Spot) => g ? !this.realm.whyNotLay(g, s) : this.realm.base.groundAt(s) !== undefined, what = g ? `Lay ${Ground.name(g).toLowerCase()}` : "Take up what lies"
        const place = (s: Spot, where: string): FieldPlace => ({ id: `ground ${s.x} ${s.y}`, words: `${what} ${where}`, x: s.x + 0.5, y: s.y + 0.5, size: 1 })
        const c = this.cursor ?? this.drawn, back = this.turn.back, all: FieldPlace[] = []
        const round = [[0, 0, "here"], [1, 0, "next to it, lower right"], [0, 1, "next to it, lower left"], [-1, 0, "next to it, upper left"], [0, -1, "next to it, upper right"]] as const
        if (c) for (const [x, y, w] of round) { const d = back.direction(x, y), s = Spot.at(c.x + d[0], c.y + d[1]); if (can(s)) all.push(place(s, w)) }
        const seen = new Set<string>(), land = this.realm.base.land
        for (let y = land.low; y < land.high; y++) for (let x = land.low; x < land.high && seen.size < 9; x++) {
            const s = Spot.at(x, y), w = this.side(x + 0.5, y + 0.5)
            if (!seen.has(w) && can(s)) { seen.add(w); if (!all.some(p => p.id === `ground ${x} ${y}`)) all.push(place(s, w)) }
        }
        return all
    }
    private static crowd(b: Battle): { x: number, y: number } | undefined {
        const up = b.fighters.filter(f => f.isUp), near = up.map(p => up.filter(f => Math.abs(f.x - p.x) + Math.abs(f.y - p.y) < 3000).length), f = up[near.indexOf(Math.max(...near))]
        return f && { x: f.x / 1000, y: f.y / 1000 }
    }
    private place(id: string): void {
        const w = id.split(" "), n = Number(w[1]), m = Number(w[2])
        switch (w[0]) {
            case "building": if (this.plan) { this.hand = { is: "moving", id: n }; this.spot = this.plan.base.building(n)?.at; this.refresh() } else this.pick({ is: "building", id: n }); break
            case "put": this.spot = Spot.at(n, m); this.put(this.spot); break
            case "ground": if (this.hand?.is === "laying") { this.cursor = Spot.at(n, m); this.drawn = undefined; this.draw(this.hand.ground, this.cursor) } break
            case "land": case "help": { const p = this.places.find(p => p.id === id); if (p) this.order(p.x, p.y) }
        }
    }
    addTrouble(t: string): void { this.troubles = [...this.troubles, t] }

    // Only for tests, pictures and measuring.
    setRealm(r: Realm): void { this.realm = r; this.target = { is: "village", n: r.nextVillage ?? 30 }; this.refresh() }
    setChronicle(c: Chronicle): void { this.chronicle = c }
    callRaiders(): void { this.areRaidersNear = true }
}

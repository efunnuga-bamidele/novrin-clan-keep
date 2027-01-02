import { landAll, until } from "./demo.ts"
import type { Shell } from "./shell.ts"
import type { Check } from "./shelltest.ts"
import { Spot } from "./core/Base.ts"
import { Troop } from "./core/Rules.ts"
import type { AppModel } from "./ui/AppModel.ts"
import { buildGroups } from "./ui/Lists.ts"
import type { Fight } from "./ui/Ports.ts"
import type { Stagehand } from "./ui/Stagehand.ts"

/** Its own files beside the real ones: a test never sees or writes the player's village. */
function besides(shell: Shell): Shell {
    let carried = ""
    const mark = `test-${Date.now()}-`, own = (n: string | null) => n?.slice(mark.length) ?? null
    return Object.assign(Object.create(shell) as Shell, {
        exportFile: async (_: string, t: string) => { carried = t; return true }, importFile: async () => ({ name: "test.json", text: carried }),
        read: (n: string) => shell.read(mark + n), write: (n: string, t: string) => shell.write(mark + n, t),
        list: async () => (await shell.list()).filter(n => n.startsWith(mark)).map(n => n.slice(mark.length)), setAside: async (n: string) => own(await shell.setAside(mark + n)),
    })
}
/** What a person would press: it is seen, can be used, and nothing lies over it. True when it was pressed. */
async function push(name: string, within = ".shell"): Promise<true | string> {
    let why = ""
    const find = (): HTMLElement | undefined => {
        const e = [...document.querySelectorAll<HTMLElement>(`:is(${within}) :is(button, label)`)].find(b => b.checkVisibility({ visibilityProperty: true }) && (b.ariaLabel ?? b.textContent ?? "").trim().startsWith(name))
        if (!e) { why = `there is no button ${name}`; return undefined }
        if ((e as HTMLButtonElement).disabled) { why = `${name} cannot be pressed`; return undefined }
        e.scrollIntoView({ block: "nearest", inline: "nearest" })
        const r = e.getBoundingClientRect(), top = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2)
        if (top && e.contains(top)) return e
        why = `${name} lies under ${top?.className || top?.tagName}`
        return undefined
    }
    let e: HTMLElement | undefined
    if (!await until(() => (e = find()) !== undefined, 10)) return why
    e!.click()
    return true
}
/** On phones some places are behind "More". */
async function goTo(name: string): Promise<true | string> {
    const nav = document.querySelector(".shell-places")!, isThere = [...nav.querySelectorAll<HTMLElement>("button")].some(b => b.checkVisibility() && (b.ariaLabel ?? b.textContent ?? "").trim().startsWith(name))
    if (isThere) return push(name, ".shell-places")
    const more = await push("More", ".shell-places")
    return more === true ? push(name, ".shell-more") : more
}
/** The game with its real field, by real presses. It asks for conditions and never for a time. */
export function gameTest(shell: Shell, field: Stagehand, open: (s: Shell) => Promise<AppModel>, reopen: () => Promise<boolean>): Check[] {
    const folder = besides(shell), { view } = field, canvas = document.querySelector<HTMLCanvasElement>(".field canvas")!
    const host = canvas.parentElement!, kept = () => JSON.stringify([m.realm.base, m.realm.stars, m.realm.army, m.realm.battles, m.chronicle.entries.length])
    let m: AppModel, stall = 0, most = 0, last = 0, isOver = false, now = "", slowest = ""
    // Is it the page that stops, or only the screen? A clock apart from the frames tells, and what the graphics library was given just before
    let tick = performance.now(), gap = 0, cause = ""
    const given = { calls: 0, draws: 0, texels: 0, programs: 0 }, before = { ...given }
    const clock = setInterval(() => { const t = performance.now(); gap = Math.max(gap, t - tick); tick = t; if (isOver) clearInterval(clock) }, 50)
    // Which calls of the graphics library take long, and with what: a wait for the graphics card shows in the call that happens to wait
    const slow: [number, string][] = [], proto = WebGL2RenderingContext.prototype as unknown as Record<string, unknown>
    for (const name of Object.getOwnPropertyNames(proto)) {
        const d = Object.getOwnPropertyDescriptor(proto, name), call = d?.value as unknown
        if (typeof call !== 'function' || name === 'constructor') continue
        proto[name] = function (this: unknown, ...a: unknown[]): unknown {
            given.calls++
            if (name.startsWith('draw')) given.draws++
            if (name === 'linkProgram') given.programs++
            if (name === 'texImage2D' && a.length > 8) given.texels += Number(a[3]) * Number(a[4])
            const from = performance.now(), r = (call as (...a: unknown[]) => unknown).apply(this, a), took = performance.now() - from
            if (took > 300) { slow.push([Math.round(took), `${name}(${a.map(x => typeof x === 'number' ? x : typeof x).join(' ').slice(0, 60)}) in "${now.slice(0, 24)}"`]); slow.sort((x, y) => y[0] - x[0]); slow.length = Math.min(slow.length, 8) }
            return r
        }
    }
    const watch = (t: number): void => { 
        if (last && t - last > stall) { stall = t - last; slowest = now; cause = `the page itself ${Math.round(Math.max(gap, performance.now() - tick))} ms, after ${given.calls - before.calls} calls, ${given.draws - before.draws} draws, ${given.texels - before.texels} texels, ${given.programs - before.programs} programs, hidden ${document.hidden}` }
        last = t; gap = 0; Object.assign(before, given); most = Math.max(most, view.field.art.bytes + view.field.bytes); if (!isOver) requestAnimationFrame(watch) }
    const point = (type: string, x: number, y: number): void => { const p = field.viewPoint(x, y), r = canvas.getBoundingClientRect(); canvas.dispatchEvent(new PointerEvent(type, { pointerId: 9, pointerType: "mouse", button: 0, clientX: r.left + p.x, clientY: r.top + p.y, bubbles: true, cancelable: true })) }
    const press = (x: number, y: number): void => { point("pointermove", x, y); point("pointerdown", x, y); point("pointerup", x, y) }
    /** Folds the field to a narrow screen and back while they fight. */
    const fold = async (f: Fight): Promise<true | string> => {
        const at = f.battle.step
        host.style.right = "auto"; host.style.width = "360px"
        try {
            if (!await until(() => view.camera.width === 360 && canvas.getBoundingClientRect().width === 360)) return "the field does not follow its size"
            if (!await until(() => f.battle.step > at + 5)) return `folded, the battle stands still at step ${f.battle.step}`
        } finally { host.style.right = host.style.width = "" }
        if (!await until(() => view.misfit === "")) return view.misfit
        return m.fight === f && field.field.isFighting || "the battle is gone"
    }
    const all: Check[] = [
        ["a new village is drawn", async () => { m = await open(folder); requestAnimationFrame(watch); m.hidesWelcome = true; return await until(() => view.field.isFinished && view.field.isGrounded) || "its pictures did not come" }],
        ["a press builds a Hive", async () => {
            const n = m.realm.base.buildings.length, at = m.firstPlace("hive")
            if (!at) return "no place is free"
            const tab = buildGroups.find(g => g.items.some(i => i.is === "kind" && i.kind === "hive"))!.name
            for (const [name, within] of [["Build", ".shell-actions"], [tab, ".tabs"], ["Hive", ".shell-panel"]] as const) { const is = await push(name, within); if (is !== true) return is }
            if (!await until(() => m.hand?.is === "placing")) return "no Hive is in the hand"
            press(at.x + 1, at.y + 1)
            return m.realm.base.buildings.length === n + 1 || `nothing was built. ${m.notice}`
        }],
        ["a wall is drawn by dragging", async () => {
            const { base } = m.realm, before = base.walls.size, first = base.places("wall").find(s => [1, 2, 3].every(d => base.fits("wall", Spot.at(s.x + d, s.y))))
            if (!first) return "no four places in a row"
            m.choose("wall")
            const x = first.x + 0.5, y = first.y + 0.5
            point("pointermove", x, y); point("pointerdown", x, y)
            for (let d = 0.25; d <= 3; d += 0.25) point("pointermove", x + d, y)
            point("pointerup", x + 3, y); m.letGo()
            const all = [0, 1, 2, 3].filter(d => m.realm.base.walls.has(Spot.key(Spot.at(first.x + d, first.y)))).length
            return all === 4 && m.realm.base.walls.size === before + 4 || `${all} of 4 stand. ${m.notice}`
        }],
        ["a building is sold", async () => {
            const b = m.realm.base.buildings.filter(b => b.kind === "hive").at(-1)!, { honey, stone } = m.realm, n = m.realm.base.buildings.length
            m.sell(b.id)
            return !m.realm.base.building(b.id) && m.realm.base.buildings.length === n - 1 && m.realm.honey + m.realm.stone > honey + stone || `it stands, or nothing was paid. ${m.notice}`
        }],
        ["a troop is trained", async () => {
            const t = Troop.allCases.find(t => m.realm.knows(t))!
            const opened = await push("Troops", ".shell-actions")
            if (opened !== true) return opened
            // Hives go on bringing honey, so what is paid shows only at the moment of the press
            let paid = false
            const before = m.train.bind(m)
            m.train = (...a) => { const { honey } = m.realm; before(...a); paid = m.realm.honey < honey }
            for (const name of [Troop.name(t), "Close"]) { const is = await push(name, ".shell-panel"); if (is !== true) return is }
            m.train = before
            return !m.panel && m.realm.army.get(t) === 1 && paid || `panel ${m.panel}, ${m.realm.army.get(t)} came, ${paid ? "" : "not "}paid. ${m.notice}`
        }],
        ["the wheel zooms", async () => { const z = view.camera.zoom; canvas.dispatchEvent(new WheelEvent("wheel", { deltaY: -120, ctrlKey: true, clientX: 300, clientY: 300, cancelable: true })); return view.camera.zoom > z || "the zoom is the same" }],
        ["the view turns", async () => { m.turnView(1); return await until(() => view.field.look.turn.n === 1 && view.field.isFinished) || "it did not" }],
        ["a battle goes on while the field folds, and is fought until its end", async () => {
            m.startLesson(1)
            const f = m.fight
            if (!f) return `it did not begin. ${m.notice}`
            await until(() => view.field.isGrounded && !field.field.isAwaiting)
            const g = f.battle.grid
            for (let k = 0; k < 400 && !f.isBegun; k++) { const x = g.low + 1.5 + k % 20, y = g.low + 1.5 + Math.trunc(k / 20); if (f.battle.canLand(Math.round(x * 1000), Math.round(y * 1000))) press(x, y) }
            if (!f.isBegun) return `nobody could land. ${m.notice}`
            const folded = await fold(f)
            if (folded !== true) return folded
            m.setSpeed(4)
            if (!await until(() => f.battle.step > 40)) return `it stands still at step ${f.battle.step}`
            if (!f.isDone) m.callHome(true)
            if (!await until(() => f.isDone)) return "no end"
            m.close()
            return !field.field.isFighting || "the field still fights"
        }, 80],
        ["a raid is fought to its result, and its loot and stars are kept", async () => {
            // As many as there is room for. Honey is given for them, and room in the stores for the loot
            const t = Troop.allCases.find(t => m.realm.knows(t))!
            for (let n = -1; m.realm.army.count > n;) { n = m.realm.army.count; m.realm.honey = 160; m.train(t) }
            m.realm.honey = m.realm.stone = 0
            for (const [name, within] of [["Raids", ".shell-places"], ["Go there", ".shell-page"]] as const) { const is = await push(name, within); if (is !== true) return is }
            const f = m.fight
            if (!f) return `it did not begin. ${m.notice}`
            await until(() => view.field.isGrounded && !field.field.isAwaiting)
            const { stone, honey, battles } = m.realm
            landAll(m, press)
            m.setSpeed(16)
            if (!await until(() => f.isDone, 50)) return `no end at step ${f.battle.step}`
            const r = f.report
            if (!r) return "it has no result"
            if (!r.outcome.isWin || r.won.stone + r.won.honey <= 0) return `it was lost: ${r.outcome.share} percent`
            if (m.realm.stone < stone + r.won.stone || m.realm.honey < honey + r.won.honey) return `won ${r.won.stone}/${r.won.honey}, but the stores went from ${stone}/${honey} to ${m.realm.stone}/${m.realm.honey}`
            if (m.realm.starCount(1) !== r.outcome.stars || m.realm.battles !== battles + 1 || m.chronicle.entries.length !== 1) return "its stars were not kept"
            const closed = await push("To your village")
            if (closed !== true) return closed
            if (!await until(() => !m.fight && m.page === "village" && m.panel === "army")) return "the result does not lead home"
            m.panel = undefined
            return { fine: `${r.outcome.stars} stars, ${r.won.stone} stone, ${r.won.honey} honey` }
        }, 80],
        ["a village comes back from the file it was carried out in", async () => {
            const old = kept()
            await m.exportVillage()
            m.realm.removeWall(Spot.of([...m.realm.base.walls][0]!))
            if (kept() === old) return "nothing could be changed in between"
            await m.importVillage(); await m.takeImported()
            return kept() === old || `it is another one. ${m.notice}`
        }],
        ["the same village is there again", async () => {
            await m.leave()
            const old = kept()
            m = await open(folder)
            return kept() === old && m.troubles.length === 0 || `it is another one. ${m.troubles}`
        }],
        ["every page opens, and the field stays the same and rests", async () => {
            for (const [name, page] of [["Trade", "trade"], ["Country", "country"], ["Raids", "raids"], ["Battles", "battles"], ["How to Play", "learn"], ["Festival", "festivals"], ["Settings", "settings"]] as const) {
                const is = await goTo(name)
                if (is !== true) return is
                if (!await until(() => m.page === page && document.querySelector(".shell-page h2") !== null)) return `${name} does not open`
                if (document.querySelector(".shell-field canvas") !== canvas || !host.isConnected) return `${name} took the field away`
                if (field.isAlive) return `the field does not rest behind ${name}`
            }
            return true
        }],
        ["the evening comes", async () => { const is = await push("Evening", ".shell-page"); if (is !== true) return is; const back = await goTo("Village"); if (back !== true) return back; return await until(() => !view.field.look.isLight && view.field.isFinished && view.field.isGrounded) || "it stays light" }],
        ["stays within its memory", async () => { isOver = true; const mb = Math.round(most / 1048576); return mb < 600 ? { fine: `${mb} MB of textures at most` } : `${mb} MB` }],
        // Android calls an app dead after 5 seconds, but on a real graphics card
        ["never stands still for long", async () => stall < 10_000 ? { fine: `${Math.round(stall)} ms at most, in "${slowest}" (${cause}). ${view.drawing}. ${slow.map(x => x.join(' ')).join('; ')}` } : `${Math.round(stall)} ms, in "${slowest}" (${cause}). ${view.drawing}. ${slow.map(x => x.join(' ')).join('; ')}`],
        ["the player's own village is open again", async () => await reopen() || "it is another one"],
    ]
    return all.map(([name, work, ...rest]) => [name, () => { now = name; return work() }, ...rest] as Check)
}

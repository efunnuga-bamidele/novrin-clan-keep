import type { Shell } from "./shell.ts"
import type { AppModel } from "./ui/AppModel.ts"
import type { Stagehand } from "./ui/Stagehand.ts"

/** Lives in the memory only, so that no picture touches a file. */
function inMemory(shell: Shell, village: string): Shell {
    const files = new Map<string, string>()
    return Object.assign(Object.create(shell) as Shell, {
        read: async (n: string) => files.get(n) ?? null, write: async (n: string, t: string) => { files.set(n, t) }, list: async () => [...files.keys()], setAside: async () => null,
        importFile: async () => ({ name: "demo.json", text: village }),
    })
}
export async function until(is: () => boolean, seconds = 25): Promise<boolean> {
    const end = performance.now() + seconds * 1000
    while (!is()) { if (performance.now() > end) return false; await new Promise(r => setTimeout(r, 50)) }
    return true
}
/** Lands everybody, or as many as `most`, by `press`. */
export function landAll(m: AppModel, press: (x: number, y: number) => void, most = 400): void {
    const f = m.fight!, g = f.battle.grid, size = g.side, n = () => f.battle.left.count
    for (let k = 0; k < size * size && n() > 0 && most > 0; k++) {
        const x = g.low + 0.5 + k % size, y = g.low + 0.5 + Math.trunc(k / size)
        for (let here = 0; here < 4 && most > 0 && f.battle.canLand(Math.round(x * 1000), Math.round(y * 1000)); here++) { const before = n(); press(x, y); if (n() === before) break; most-- }
    }
}

/** What `window.demo` can show: the model is brought there, without any button. */
const states: Record<string, (m: AppModel) => void | Promise<unknown>> = {
    city: () => {},
    evening: m => m.change(s => { s.light = "dark" }),
    clash: async m => { m.scout(m.target); landAll(m, (x, y) => m.order(x, y), Math.trunc(m.fight!.battle.left.count * 0.6)); m.setSpeed(1); return until(() => m.fight!.battle.step > 60 || m.fight!.isDone) },
    build: m => { m.panel = "build" },
    army: m => { m.panel = "army" },
    card: m => { m.picked = { is: "building", id: m.realm.base.buildings.find(b => b.kind === "keep")!.id } },
    hand: m => { m.choose("nest") },
    smithy: m => { m.panel = "smithy" },
    raids: m => { m.page = "raids" },
    trade: m => { m.page = "trade" },
    country: m => { m.page = "country" },
    battles: m => { m.page = "battles" },
    learn: m => { m.page = "learn" },
    festivals: m => { m.page = "festivals" },
    settings: m => { m.page = "settings" },
    won: async m => { m.scout({ is: "village", n: 1 }); landAll(m, (x, y) => m.order(x, y)); m.setSpeed(16); return until(() => m.fight!.isDone) },
}
/** Sets `window.demo`. `open` puts a model on the field, `own` the player's. */
export function offerDemo(shell: Shell, field: Stagehand, open: (s: Shell) => Promise<AppModel>, own: () => Promise<unknown>): void {
    const show = async (name: string): Promise<string> => {
        if (name === "own") { await own(); return "own is shown" }
        const state = states[name]
        if (!state) return `There is no ${name}`
        const m = await open(inMemory(shell, await (await fetch("/demo/village.json")).text()))
        await m.importVillage(); await m.takeImported()
        m.change(s => { s.light = "light" })
        m.areRaidersNear = false; m.notice = undefined
        await state(m)
        const f = field.view.field
        // A battle brings hundreds of pictures; an emulator without a graphics card needs a minute for them
        if (!await until(() => f.isFinished && f.isGrounded && !field.field.isAwaiting && field.view.misfit === "", 80)) return `${name} did not get its pictures. ${field.view.misfit} ${field.view.drawing}, ${field.field.isAwaiting ? "the crowd waits" : "the crowd is there"}, the ground is ${f.isGrounded ? "" : "not "}laid`
        // The page and the field draw once more
        for (let n = 0; n < 3; n++) await new Promise(r => requestAnimationFrame(r))
        return `${name} is shown`
    }
    window.demo = async name => { window.demoSaid = null; return window.demoSaid = await show(name).catch(e => `${name} failed: ${e}`) }
}

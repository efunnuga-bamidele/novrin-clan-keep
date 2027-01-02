import type { Shell } from "./shell.ts"
import type { Check } from "./shelltest.ts"
import type { AppModel } from "./ui/AppModel.ts"
import type { Stagehand } from "./ui/Stagehand.ts"

/** Its own files beside the real ones: a test never sees or writes the player's village. */
function besides(shell: Shell): Shell {
    const mark = `test-${Date.now()}-`, own = (n: string | null) => n?.slice(mark.length) ?? null
    return Object.assign(Object.create(shell) as Shell, {
        read: (n: string) => shell.read(mark + n), write: (n: string, t: string) => shell.write(mark + n, t),
        list: async () => (await shell.list()).filter(n => n.startsWith(mark)).map(n => n.slice(mark.length)), setAside: async (n: string) => own(await shell.setAside(mark + n)),
    })
}
/** The game with its real field, by real presses. It asks for conditions and never for a time. */
export function gameTest(shell: Shell, field: Stagehand, open: (s: Shell) => Promise<AppModel>): Check[] {
    const folder = besides(shell), { view } = field, canvas = document.querySelector<HTMLCanvasElement>(".field canvas")!
    let m: AppModel, stall = 0, last = 0, isOver = false
    const watch = (t: number): void => { if (last) stall = Math.max(stall, t - last); last = t; if (!isOver) requestAnimationFrame(watch) }
    const until = async (is: () => boolean): Promise<boolean> => { const end = performance.now() + 25_000; while (!is()) { if (performance.now() > end) return false; await new Promise(r => setTimeout(r, 50)) } return true }
    const point = (type: string, x: number, y: number): void => { const p = field.viewPoint(x, y), r = canvas.getBoundingClientRect(); canvas.dispatchEvent(new PointerEvent(type, { pointerId: 9, pointerType: "mouse", button: 0, clientX: r.left + p.x, clientY: r.top + p.y, bubbles: true, cancelable: true })) }
    const press = (x: number, y: number): void => { point("pointermove", x, y); point("pointerdown", x, y); point("pointerup", x, y) }
    return [
        ["a new village is drawn", async () => { m = await open(folder); requestAnimationFrame(watch); m.hidesWelcome = true; return await until(() => view.field.isFinished && view.field.isGrounded) || "its pictures did not come" }],
        ["a press builds a Hive", async () => {
            const n = m.realm.base.buildings.length, at = m.firstPlace("hive")
            if (!at) return "no place is free"
            m.choose("hive"); press(at.x + 1, at.y + 1)
            return m.realm.base.buildings.length === n + 1 || `nothing was built. ${m.notice}`
        }],
        ["the wheel zooms", async () => { const z = view.camera.zoom; canvas.dispatchEvent(new WheelEvent("wheel", { deltaY: -120, ctrlKey: true, clientX: 300, clientY: 300, cancelable: true })); return view.camera.zoom > z || "the zoom is the same" }],
        ["the view turns", async () => { m.turnView(1); return await until(() => view.field.look.turn.n === 1 && view.field.isFinished) || "it did not" }],
        ["a battle is fought until its end", async () => {
            m.startLesson(1)
            const f = m.fight
            if (!f) return `it did not begin. ${m.notice}`
            await until(() => view.field.isGrounded && !field.field.isAwaiting)
            const g = f.battle.grid
            for (let k = 0; k < 400 && !f.isBegun; k++) { const x = g.low + 1.5 + k % 20, y = g.low + 1.5 + Math.trunc(k / 20); if (f.battle.canLand(Math.round(x * 1000), Math.round(y * 1000))) press(x, y) }
            if (!f.isBegun) return `nobody could land. ${m.notice}`
            m.setSpeed(4)
            if (!await until(() => f.battle.step > 40)) return `it stands still at step ${f.battle.step}`
            if (!f.isDone) m.callHome(true)
            if (!await until(() => f.isDone)) return "no end"
            m.close()
            return !field.field.isFighting || "the field still fights"
        }],
        ["the same village is there again", async () => {
            await m.leave()
            const n = m.realm.base.buildings.length, old = JSON.stringify(m.realm.base)
            m = await open(folder)
            return m.realm.base.buildings.length === n && JSON.stringify(m.realm.base) === old && m.troubles.length === 0 || `it is another one. ${m.troubles}`
        }],
        ["the evening comes", async () => { m.change(s => { s.light = "dark" }); return await until(() => !view.field.look.isLight && view.field.isFinished && view.field.isGrounded) || "it stays light" }],
        ["stays within its memory", async () => { isOver = true; const mb = Math.round(view.field.art.bytes / 1048576); console.info(`pictures ${mb} MB, longest stall ${Math.round(stall)} ms`); return mb < 600 || `${mb} MB` }],
    ]
}

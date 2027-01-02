import { render } from "preact"
import "./page.css"
import { gameTest } from "./gametest.ts"
import { openShell, type Shell } from "./shell.ts"
import { shellTest } from "./shelltest.ts"
import { AppModel } from "./ui/AppModel.ts"
import { Player } from "./ui/Player.ts"
import { Fault, Root } from "./ui/Root.tsx"
import { Thumbs } from "./ui/Thumbs.tsx"
import { fights, Stagehand } from "./ui/Stagehand.ts"
import { Art, workerKitchen } from "./view/Art.ts"
import { FieldView } from "./view/FieldView.ts"
import { Grounds } from "./view/ground/Grounds.ts"

const page = document.getElementById("page")!, light = matchMedia("(prefers-color-scheme: light)")
const worker = (name: string) => new Worker(`/workers/${name}.js`, { type: "module" })

async function begin(): Promise<void> {
    const shell = await openShell()
    if (!document.createElement("canvas").getContext("webgl2")) { render(<Fault text="This device does not offer WebGL 2, which the game draws with. An update of the system or of the graphics driver may help. Your village is safe." />, page); return }
    const host = document.createElement("div")
    host.className = "field"
    // It needs its size before the page is there
    document.body.append(host)
    const art = await Art.load("/assets/art/", workerKitchen(worker("kitchen")))
    Thumbs.begin(art, worker("thumbs"), "/assets/art/")
    const field = new Stagehand(await FieldView.create(host, art, new Grounds(worker("ground"), "/assets/art/")), host)
    let model: AppModel
    /** Another model on the same field: the player's own, or one of the self-test. */
    const open = async (shell: Shell, player: Player): Promise<AppModel> => {
        if (model) { await model.leave(); model.isWatched = false; field.field.end() }
        model = await AppModel.open({ shell, field, fights, player })
        model.isSystemLight = light.matches
        render(<Root key={++opened} model={model} field={host} />, page)
        field.fit()
        return model
    }
    let opened = 0, isPrepared = false
    const player = new Player(true)
    await open(shell, player)
    // The pictures of the lists, before somebody opens them
    requestIdleCallback(() => Thumbs.store.prepare(Thumbs.lists(model.realm)))
    light.addEventListener("change", () => { model.isSystemLight = light.matches })
    const touched = (e: Event, pointer?: string) => {
        if (!e.isTrusted) return
        model.touched(pointer)
        if (!isPrepared) { isPrepared = true; void player.prepare(model.settings) }
    }
    window.addEventListener("pointerdown", e => touched(e, e.pointerType), true)
    window.addEventListener("keydown", e => { touched(e); model.isShift = e.shiftKey }, true)
    window.addEventListener("keyup", e => { model.isShift = e.shiftKey }, true)
    window.addEventListener("blur", () => { model.isShift = false })
    window.misfit = () => { const a = host.getBoundingClientRect(), b = host.closest(".shell-field")?.getBoundingClientRect(); return !b || a.width < 1 || Math.abs(a.width - b.width) > 1 || Math.abs(a.height - b.height) > 1 ? `the field has ${a.width}x${a.height}, its place ${b?.width}x${b?.height}` : field.view.misfit }
    window.middle = () => { const c = field.view.camera; return c.ground({ x: c.width / 2, y: c.height / 2 }) }
    if (!shell.isTest) return
    const opens = (s: Shell) => open(s, new Player(false)), own = () => open(shell, player), villageNow = () => JSON.stringify(model.realm.base)
    window.selfTest = () => { const before = villageNow(); return shellTest(shell, gameTest(shell, field, opens, async () => { await own(); return villageNow() === before })) }
    const { offerDemo } = await import("./demo.ts")
    offerDemo(shell, field, opens, own)
}
begin().catch((e: unknown) => { console.error(e); render(<Fault text={`Something went wrong: ${e instanceof Error ? e.message : String(e)}. Your village was not touched. Close the app and open it again.`} />, page) })

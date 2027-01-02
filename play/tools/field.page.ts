// The page of `field.ts`: a village in the game's own field.
import { Base, Spot, type BaseJSON } from '../src/core/Base.ts'
import { Battle, Order, Setup, type OrderJSON, type SetupJSON } from '../src/core/Battle.ts'
import type { Kind } from '../src/core/Rules.ts'
import { Action } from '../src/view/Action.ts'
import { Art, workerKitchen } from '../src/view/Art.ts'
import { Crowd } from '../src/view/Crowd.ts'
import { fieldLook, type FieldLook } from '../src/view/Field.ts'
import { FieldView } from '../src/view/FieldView.ts'
import { Pictures } from '../src/view/Stage.ts'
import type { Land } from '../src/view/types.ts'
import { Turn } from '../src/view/View.ts'
import { Grounds } from '../src/view/ground/Grounds.ts'

const rest = (ms: number) => new Promise(go => setTimeout(go, ms))
/** Shows the village, then turned by `turn` quarters. Milliseconds of a frame while it is moved, and the longest stall of the page while loading and while turning. */
async function field(json: BaseJSON, turn: number, isNight: boolean): Promise<Record<string, number>> {
    let stall = 0
    new PerformanceObserver(l => { for (const e of l.getEntries()) stall = Math.max(stall, e.duration) }).observe({ type: 'longtask' })
    const art = await Art.load('/assets/art/', workerKitchen(new Worker('/.build/look/kitchen.worker.js', { type: 'module' })))
    const v = await FieldView.create(document.getElementById('field')!, art, new Grounds(new Worker('/.build/look/ground.worker.js', { type: 'module' }), '/assets/art/'))
    const base = Base.from(json), keep = base.buildings.find(b => b.kind === 'keep')!, look = fieldLook({ base, isLight: !isNight, picked: { building: keep.id }, work: new Map([[base.buildings[1]!.id, 0.6]]), ghost: { kind: 'nest', level: 3, at: { x: 4, y: 4 }, isGood: false, id: null } })
    v.camera.isWide = false
    const ready = async () => { const t = performance.now(); while (!(v.field.isFinished && v.field.isGrounded && art.isSettled) && performance.now() - t < 12_000) await rest(50); if (!v.field.isFinished || !v.field.isGrounded) console.log(`not ready: pictures ${v.field.isFinished}, ground ${v.field.isGrounded}`); await rest(400); return Math.round(performance.now() - t) }
    v.show(look); const loaded = await ready(), loading = stall
    stall = 0
    if (turn) { v.show({ ...look, turn: new Turn(turn) }); await rest(700); await ready() }
    const turning = stall, times: number[] = []
    for (let n = 0; n < 90; n++) { const t = performance.now(); v.camera.pan(n % 2 ? 9 : -9, 4); v.wake(); await new Promise(requestAnimationFrame); times.push(performance.now() - t) }
    let work = 0
    v.field.onFrame(() => { const t = performance.now(); queueMicrotask(() => { work = Math.max(work, performance.now() - t) }) })
    for (let n = 0; n < 60; n++) { v.camera.pan(5, 0); v.wake(); await new Promise(requestAnimationFrame) }
    v.fit(); await rest(900)
    return { loaded, loading, turning, frame: times.sort((a, b) => a - b)[45]!, slowest: work, turned: v.field.look.turn.n, resting: v.isResting ? 1 : 0, megabytes: Math.round(art.bytes / 1e6) }
}
/** A scene of the Mac's `NOVRIN_SCENE`: its village with the crowd, or its battle with all orders up to a step, seen by the same camera. */
interface Scene { base: BaseJSON; land: Land; roads: number; people: number; busy: number[]; width: number; height: number; zoom: number; x: number; y: number; isWide: boolean; setup?: SetupJSON; orders: OrderJSON[]; step: number; part: number
    /** What a player does with the village, and Reduce Motion. */
    isFoe?: boolean; isCalm?: boolean; hasGrid?: boolean; showsReach?: boolean; pickedBuilding?: number; pickedWall?: Spot; cursor?: Spot; ghost?: { kind: Kind; level: number; at: Spot; isGood: boolean; id?: number }; work?: Record<string, number>
    /** How many people are out; 200 and everything on its way without it, as in the Mac's `city`. */
    crowd?: number }
async function scene(s: Scene, turn: number, isNight: boolean): Promise<Record<string, number>> {
    // `Demo.modern` on the Mac gives ten numbers to two houses each; the Mac's battle counts houses by their place in the list, this field by their number.
    // The battle sorts houses by their number, so they keep their order, and fields their time of 120 seconds
    for (const b of [s.base, s.setup?.base]) { const seen = new Set<number>(); for (const h of b?.buildings ?? []) { const isSecond = seen.has(h.id); seen.add(h.id); h.id = h.id * 361 + (isSecond ? 120 : 0) } }
    s.busy = s.busy.map(id => id * 361)
    const marks: Partial<FieldLook> = {
        isFoe: s.isFoe ?? false, hasGrid: s.hasGrid ?? false, showsReach: s.showsReach ?? false, cursor: s.cursor ?? null,
        picked: s.pickedBuilding !== undefined ? { building: s.pickedBuilding * 361 } : s.pickedWall ? { wall: s.pickedWall } : null,
        ghost: s.ghost ? { ...s.ghost, id: s.ghost.id === undefined ? null : s.ghost.id * 361 } : null,
        work: new Map(Object.entries(s.work ?? {}).map(([id, share]) => [Number(id) * 361, share])),
    }
    let stall = 0
    Object.assign(document.getElementById('field')!.style, { width: `${s.width}px`, height: `${s.height}px` })
    new PerformanceObserver(l => { for (const e of l.getEntries()) stall = Math.max(stall, e.duration) }).observe({ type: 'longtask' })
    const art = await Art.load('/assets/art/', workerKitchen(new Worker('/.build/look/kitchen.worker.js', { type: 'module' })))
    const v = await FieldView.create(document.getElementById('field')!, art, new Grounds(new Worker('/.build/look/ground.worker.js', { type: 'module' }), '/assets/art/')), f = v.field
    const base = Base.from(s.base), pictures = new Pictures(art), crowd = new Crowd(f.crowd, n => art.has(n), pictures), action = new Action(f, pictures, () => s.isCalm ?? false, crowd)
    const until = async (isReady: () => boolean) => { const t = performance.now(); while (!isReady() && performance.now() - t < 15_000) await rest(30); if (!isReady()) console.log('not ready') }
    const look = (n: number) => fieldLook({ base, land: s.land, isLight: !isNight, roads: s.roads, people: s.people, busy: new Set(s.busy), turn: new Turn(n), ...marks })
    pictures.dress(s.land, isNight); v.camera.isWide = s.isWide
    const b = s.setup && new Battle(Setup.from(s.setup)), names = b ? action.names(b, false) : Crowd.names(n => art.has(n))
    f.holdAlso('moving', names); pictures.ahead(names)
    v.show(look(0))
    const isThere = () => f.isFinished && f.isGrounded && pictures.missing === 0 && art.isSettled
    await until(isThere)
    const loading = stall, before: number[] = []
    stall = 0
    if (b) {
        f.setBattle(true, { landing: b.landing, grid: b.grid }); action.begin(b, false)
        const orders = s.orders.map(Order.from), step = () => { before.length = 0; for (const t of b.fighters) before.push(t.x / 1000, t.y / 1000); b.advance(); action.happen(b.events, b) }
        for (let n = 0; b.step <= s.step;) { while (orders[n]?.step === b.step) { const o = orders[n++]!; b.give(o.what, o.x, o.y) } if (b.step === s.step) break; step(); action.draw(b, before, 1) }
    } else {
        v.isAlive = true
        crowd.show(base, s.people, new Set(s.busy), true)
        if (s.crowd === undefined) crowd.show(base, 200, new Set(base.buildings.filter(h => ['depot', 'station', 'harbour', 'airfield'].includes(h.kind)).map(h => h.id)))
        // Fields ripen by the same clock
        for (let n = 0; n < 270; n++) { crowd.move(1 / 30); f.clock += 1 / 30 }
    }
    await rest(200); const starting = stall; stall = 0
    // In the middle of it, as a player turns it
    if (turn) { v.show(look(turn)); await until(() => f.look.turn.n === turn && isThere()); crowd.turn = new Turn(turn) }
    v.camera.hasOwnView = true; v.camera.zoom = s.zoom; v.camera.middle = { x: s.x, y: s.y }
    // Lines are as wide as the zoom asks for when they are drawn, so they are drawn again for this one
    v.zoom(1); v.show(look(turn)); await rest(300); await until(isThere)
    if (b) action.draw(b, before, s.part)
    v.wake(); await rest(700)
    return { loading, starting, turning: stall, turned: f.look.turn.n, step: b?.step ?? 0, troops: b?.fighters.filter(t => t.isUp).length ?? 0, ...crowd.count, zoom: v.camera.zoom, megabytes: Math.round(art.bytes / 1e6) }
}
Object.assign(window, { field, scene })

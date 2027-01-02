// The page of `field.ts`: a village in the game's own field.
import { Base, type BaseJSON } from '../src/core/Base.ts'
import { Art, workerKitchen } from '../src/view/Art.ts'
import { fieldLook } from '../src/view/Field.ts'
import { FieldView } from '../src/view/FieldView.ts'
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
    const ready = async () => { const t = performance.now(); while (!(v.field.isFinished && v.field.isGrounded) && performance.now() - t < 12_000) await rest(50); if (!v.field.isFinished || !v.field.isGrounded) console.log(`not ready: pictures ${v.field.isFinished}, ground ${v.field.isGrounded}`); await rest(400); return Math.round(performance.now() - t) }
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
Object.assign(window, { field })

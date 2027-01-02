// The page of `steady.ts`: a village that is loaded, turned, looked at closely, in the evening and in battle, with the memory and the longest stall of each.
import { Base, type BaseJSON } from '../src/core/Base.ts'
import { Battle, Order, Setup, type OrderJSON, type SetupJSON } from '../src/core/Battle.ts'
import { Troop } from '../src/core/Rules.ts'
import { Action } from '../src/view/Action.ts'
import { Art, workerKitchen } from '../src/view/Art.ts'
import { Crowd } from '../src/view/Crowd.ts'
import { fieldLook } from '../src/view/Field.ts'
import { FieldView } from '../src/view/FieldView.ts'
import { Pictures } from '../src/view/Stage.ts'
import type { Land } from '../src/view/types.ts'
import { Turn } from '../src/view/View.ts'
import { Grounds } from '../src/view/ground/Grounds.ts'

// What is made in WebGL, in bytes
const held = new Map<object, number>(), bound = new Map<number, WebGLTexture | null>(), gl2 = WebGL2RenderingContext.prototype
let unit = 0, target: WebGLRenderbuffer | null = null
const wrap = (name: string, before: (gl: WebGL2RenderingContext, a: any[]) => void) => { const own = (gl2 as any)[name]; (gl2 as any)[name] = function (this: WebGL2RenderingContext, ...a: any[]) { before(this, a); return own.apply(this, a) } }
wrap('activeTexture', (_, a) => { unit = a[0] })
wrap('bindTexture', (_, a) => { bound.set(unit, a[1]) })
wrap('texImage2D', (_, a) => { const t = bound.get(unit); if (!t || a[1] !== 0) return; const [w, h] = a.length >= 9 ? [a[3], a[4]] : [a[5].width ?? 0, a[5].height ?? 0]; held.set(t, w * h * 4) })
wrap('generateMipmap', () => { const t = bound.get(unit); if (t) held.set(t, held.get(t)! * 4 / 3) })
wrap('deleteTexture', (_, a) => { held.delete(a[0]) })
wrap('bindRenderbuffer', (_, a) => { target = a[1] })
wrap('renderbufferStorage', (_, a) => { if (target) held.set(target, a[2] * a[3] * 4) })
wrap('renderbufferStorageMultisample', (_, a) => { if (target) held.set(target, a[1] * a[3] * a[4] * 4) })
wrap('deleteRenderbuffer', (_, a) => { held.delete(a[0]) })

const rest = (ms: number) => new Promise(go => setTimeout(go, ms))
interface Scene { base: BaseJSON; land: Land; roads: number; people: number; busy: number[]; setup?: SetupJSON; orders: OrderJSON[] }
async function steady(s: Scene, isPhone: boolean, rounds: number): Promise<object> {
    await rest(100)
    if (isPhone) { const own = matchMedia.bind(window); window.matchMedia = q => q === '(pointer: coarse)' ? { matches: true } as MediaQueryList : own(q) }
    for (const b of [s.base, s.setup?.base]) { const seen = new Set<number>(); for (const [n, h] of (b?.buildings ?? []).entries()) { if (seen.has(h.id)) h.id = 1000 + n; seen.add(h.id) } }
    let task = 0, gap = 0, last = 0, peak = 0, shot = () => {}
    Object.assign(window, { shot: () => shot() })
    new PerformanceObserver(l => { for (const e of l.getEntries()) task = Math.max(task, e.duration) }).observe({ type: 'longtask' })
    const host = document.getElementById('field')!
    // The picture before the screen, one of the page's own, and its depth; four of each where edges are smoothed
    const memory = () => { const c = host.querySelector('canvas'), n = c ? c.width * c.height * 4 : 0; return [...held.values()].reduce((a, b) => a + b, 0) + n * (isPhone ? 3 : 10) }
    const tick = (t: number) => { if (last > 0) gap = Math.max(gap, t - last); last = t; peak = Math.max(peak, memory()); requestAnimationFrame(tick) }
    requestAnimationFrame(tick)
    const all: Record<string, { mb: number; peak: number; task: number; gap: number; ms: number }> = {}
    let began = performance.now()
    const note = async (name: string) => { const ms = Math.round(performance.now() - began); await rest(400); all[name] = { mb: Math.round(memory() / 1e6), peak: Math.round(peak / 1e6), task: Math.round(task), gap: Math.round(gap), ms }; await new Promise<void>(go => { shot = go; console.log(`shot ${name}`) }); await rest(60); task = gap = peak = 0; began = performance.now() }
    const art = await Art.load('/assets/art/', workerKitchen(new Worker('/.build/steady/kitchen.worker.js', { type: 'module' })))
    const v = await FieldView.create(host, art, new Grounds(new Worker('/.build/steady/ground.worker.js', { type: 'module' }), '/assets/art/')), f = v.field
    const pictures = new Pictures(art), crowd = new Crowd(f.crowd, n => art.has(n), pictures), action = new Action(f, pictures, () => false, crowd)
    const isThere = () => f.isFinished && f.isGrounded && pictures.missing === 0 && ((art as { isSettled?: boolean }).isSettled ?? true)
    const until = async (isReady = isThere) => { const t = performance.now(); await rest(50); while (!isReady() && performance.now() - t < 15_000) await rest(30); if (!isReady()) console.log('not ready', f.isFinished, f.isGrounded, pictures.missing) }
    const city = Base.from(s.base), look = (turn = 0, isLight = true, base = city, land = s.land) => fieldLook({ base, land, isLight, roads: s.roads, people: s.people, busy: new Set(s.busy), turn: new Turn(turn) })
    f.onFrame(dt => { if (v.isAlive) crowd.move(dt) })
    const alive = (of: Base, land: Land, isLight = true) => { pictures.dress(land, !isLight); const names = Crowd.names(n => art.has(n)); f.holdAlso('moving', names); pictures.ahead(names); v.isAlive = true; crowd.show(of, 200, new Set(s.busy), true) }
    const fight = async (steps: number, isWhole: boolean) => {
        const setup = Setup.from(s.setup!), b = new Battle(setup), foe = setup.base
        v.show(look(0, true, foe)); await until()
        const names = action.names(b, false); f.holdAlso('moving', isWhole ? [...names, ...Crowd.names(n => art.has(n))] : names)
        v.isAlive = false; f.setBattle(true, { landing: b.landing, grid: b.grid }); action.begin(b, false); v.fit(); v.isBusy = true
        const spots: [number, number][] = []; for (let n = 0; n < b.landing.length; n++) if (b.landing[n]) { const p = b.grid.spot(n); spots.push([p.x * 1000 + 500, p.y * 1000 + 500]) }
        const before: number[] = [], kinds = Troop.allCases; let most = 0
        for (let n = 0; n < steps; n++) {
            for (let k = 0; k < 20; k++) { const t = kinds.find(t => b.left.get(t) > 0), at = spots[(n * 20 + k) * 37 % spots.length]!; if (t) b.give({ is: 'land', troop: t } as never, at[0], at[1]) }
            before.length = 0; for (const t of b.fighters) before.push(t.x / 1000, t.y / 1000)
            b.advance(); action.happen(b.events, b); most = Math.max(most, b.fighters.filter(t => t.isUp).length)
            for (const part of [0, 0.5]) { action.draw(b, before, part); await new Promise(requestAnimationFrame) }
        }
        return { b, most }
    }
    const peace = () => { action.end(); f.setBattle(false); v.isBusy = false }
    await v.show(look()); alive(city, s.land); await until(); await note('loading')
    if (rounds) {
        const sizes: number[] = []
        for (let n = 0; n < rounds; n++) {
            if (s.setup) { await fight(15, false); peace() }
            v.show(look(0, true, city, 'moor')); alive(city, 'moor'); await until()
            v.show(look()); alive(city, s.land); v.fit(); await until(); await rest(300); sizes.push(Math.round(memory() / 1e6))
        }
        v.isAlive = false; crowd.hide(true); await rest(400); await note('rounds')
        const own = { width: innerWidth, height: innerHeight }, canvas = host.querySelector('canvas')!, lose = (canvas.getContext('webgl2') as WebGL2RenderingContext).getExtension('WEBGL_lose_context')!
        lose.loseContext(); await rest(500); held.clear(); lose.restoreContext(); await rest(300); await until(); await note('restored')
        Object.defineProperty(document, 'hidden', { value: true, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); await rest(2000)
        Object.defineProperty(document, 'hidden', { value: false, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); await until(); await note('shown')
        console.log('size 420 1100'); await rest(600); await until(); await note('folded')
        console.log(`size ${own.width} ${own.height}`); await rest(600); v.fit(); await until(); await note('unfolded')
        return { sizes, ...all }
    }
    v.show(look(1)); await until(() => f.look.turn.n === 1 && isThere()); crowd.turn = new Turn(1); await note('turning')
    v.zoom(20); await until(); for (let n = 0; n < 60; n++) { v.camera.pan(n < 30 ? 30 : -30, 12); v.zoom(1); await new Promise(requestAnimationFrame) } await until(); await note('near')
    v.fit(); v.show(look(1, false)); alive(city, s.land, false); await until(); await note('evening')
    v.show(look()); alive(city, s.land); await until(); began = performance.now(); task = gap = peak = 0
    if (!s.setup) return all
    const { most } = await fight(60, false); await note('battle')
    peace(); v.show(look()); alive(city, s.land); await until(); await note('end')
    return { ...all, most }
}
Object.assign(window, { steady })

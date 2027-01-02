// A small stand-in for the field: `battle <fight> <step> [turn] [calm]`, `battle 400`, `crowd <seconds> [turn]`. Flat ground, houses and walls.
import { Application, Container, Graphics } from 'pixi.js'
import { Base, Building, Spot } from '../src/core/Base.ts'
import { Battle, Order, Setup } from '../src/core/Battle.ts'
import { Kind, Troop } from '../src/core/Rules.ts'
import { Art, workerKitchen } from '../src/view/Art.ts'
import { Action } from '../src/view/Action.ts'
import { Crowd } from '../src/view/Crowd.ts'
import { Doll, Pictures, pieceId, type Stage } from '../src/view/Stage.ts'
import { Iso, Turn } from '../src/view/View.ts'
import type { Land } from '../src/view/types.ts'

export async function moving([what, one = '0', two = '0', three = '0', calm = '']: string[], land: Land, isNight: boolean, zoom: number): Promise<{ png: string; ms: number; bytes: number }> {
    const art = await Art.load('/assets/art/', workerKitchen(new Worker('/.build/look/kitchen.worker.js'))), book = await (await fetch('/test/golden/battles.json')).json(), app = new Application()
    await app.init({ width: 1280, height: 800, background: isNight ? '#3a4a3c' : '#a2cb69', antialias: true, preserveDrawingBuffer: true, autoStart: false })
    const isBattle = what === 'battle', isMany = isBattle && one === '400', g = book.fights[isMany || !isBattle ? book.fights.length - 1 : Number(one)], setup = Setup.from(g.setup), turn = new Turn(Number(isBattle ? three : two))
    let base = setup.base
    if (isMany) for (const t of Troop.allCases) setup.army.add(t, (t === 'spear' ? 400 - 20 * (Troop.allCases.length - 1) : 20) - setup.army.get(t))
    if (!isBattle) {
        base = new Base([new Building(1, 'keep', 8, Spot.at(14, 14)), new Building(2, 'depot', 8, Spot.at(7, 8)), new Building(3, 'harbour', 2, Spot.at(21, 7)), new Building(4, 'henhouse', 9, Spot.at(7, 13)), new Building(5, 'airfield', 3, Spot.at(21, 20)), new Building(6, 'station', 5, Spot.at(12, 21)), new Building(7, 'cowshed', 8, Spot.at(7, 17)), new Building(8, 'sheepfold', 9, Spot.at(14, 7))], new Set(), 1, 1)
        const l = base.land
        for (let n = l.low; n < l.high; n++) { base.ground.set(Spot.keyAt(20, n), n === 11 ? 'bridge' : n === 25 ? 'railBridge' : 'water'); if (n !== 20) { base.ground.set(Spot.keyAt(n, 11), 'road'); base.ground.set(Spot.keyAt(n, 25), 'rail') } }
    }
    const field = new Container({ sortableChildren: true }), nodes = new Map<string, Doll>(), pictures = new Pictures(art), isFoe = isBattle
    field.scale.set(zoom); field.position.set(640, 400 - 16 * 32 * zoom); app.stage.addChild(field)
    const put = (id: string, name: string, x: number, y: number, z: number) => { const d = field.addChild(new Doll()); nodes.set(id, d); d.position.copyFrom(Iso.point(x, y)); d.zIndex = z; void art.picture(name, land, isNight).then(p => { d.wear(p!); d.visible = true }) }
    const floor = new Graphics(); floor.zIndex = -900; field.addChild(floor)
    for (const [k, w] of base.ground) { const s = Spot.of(k), [x, y] = turn.corner(s.x, s.y), p = Iso.point(x, y); floor.poly([p.x, p.y, p.x + 32, p.y + 16, p.x, p.y + 32, p.x - 32, p.y + 16]).fill(w === 'water' ? 0x4A9FD0 : w === 'road' || w === 'bridge' ? 0xCBB58A : 0x8A8078) }
    for (const h of base.buildings) { const size = Kind.size(h.kind), [x, y] = turn.corner(h.at.x, h.at.y, size); put(pieceId.building(h.id), art.building(h.kind, h.level, isFoe)!, x, y, (x + y + size) * 10) }
    for (const k of base.walls) { const s = Spot.of(k), [x, y] = turn.corner(s.x, s.y); put(pieceId.wall(s), art.wall(base.wallLevel, 0, base.live.has(k))!, x, y, (x + y + 1) * 10) }
    const stage: Stage = { action: field, crowd: field, art, look: { base, land, isLight: !isNight, isFoe, turn }, onFrame() {}, hidePiece(id) { nodes.get(id)!.renderable = false }, setPiece(id, as) { const d = nodes.get(id)!; d.renderable = true; if (as.name) void art.picture(as.name, land, isNight).then(p => d.wear(p!)) } }
    pictures.dress(land, isNight)
    const ready = async () => { do await new Promise(go => setTimeout(go, 50)); while (pictures.missing > 0) }
    const time = (fn: () => void): string => { const all: number[] = []; for (let n = 0; n < 120; n++) { const t = performance.now(); fn(); all.push(performance.now() - t) } all.sort((a, b) => a - b); return `middle ${all[60]!.toFixed(2)} ms, 95th ${all[114]!.toFixed(2)} ms` }
    if (isBattle) {
        const b = new Battle(setup), orders: Order[] = g.orders.map(Order.from), a = new Action(stage, pictures, () => calm === 'calm'), before: number[] = []
        a.begin(b, false); await ready()
        if (isMany) { const places: [number, number][] = []; for (let n = 0; n < b.landing.length; n++) if (b.landing[n]) { const s = b.grid.spot(n); if (s.x >= 1 && s.y >= 1 && s.x < 31 && s.y < 31) places.push([s.x * 1000 + 500, s.y * 1000 + 500]) } let n = 0; for (const t of Troop.allCases) while (b.left.get(t) > 0) { const p = places[n++ * 7 % places.length]!; if (b.give({ is: 'land', troop: t }, p[0], p[1])) break } }
        const step = () => { before.length = 0; for (const f of b.fighters) before.push(f.x / 1000, f.y / 1000); b.advance(); a.happen(b.events, b) }
        let given = 0
        for (let n = isMany ? 60 : Number(two); b.step < n && !b.isOver;) { while (!isMany && given < orders.length && orders[given]!.step === b.step) { const o = orders[given++]!; b.give(o.what, o.x, o.y) } step(); a.draw(b, before, 0.5) }
        await ready(); a.draw(b, before, 0.5)
        console.log(`step ${b.step}, ${b.fighters.filter(f => f.isUp).length} troops, ${a.blasts.shown} bits, ${field.children.length} nodes`)
        if (isMany) { let n = 0; const draw = () => { if (n++ % 3 === 0) step(); a.draw(b, before, n % 3 / 3) }; console.log('rules, drawing and PixiJS: ' + time(() => { draw(); app.render() })); console.log(`then step ${b.step}, over: ${b.isOver}, ${b.fighters.filter(f => f.isUp).length} troops`) }
    } else {
        const c = new Crowd(field, n => art.has(n), pictures)
        pictures.ahead(Crowd.names(n => art.has(n))); await ready()
        c.turn = turn; c.show(base, 400, new Set([2, 3, 5, 6]))
        for (let t = 0; t < Number(one); t += 0.05) c.move(0.05)
        console.log(JSON.stringify(c.count) + ' ' + c.traffic.map(t => `${t.vehicle} ${t.gone.toFixed(1)}`).join(', ') + '; ' + time(() => c.move(0)) + '; with PixiJS: ' + time(() => { c.move(0); app.render() }))
    }
    app.render()
    return { png: app.canvas.toDataURL('image/png'), ms: 0, bytes: art.bytes }
}

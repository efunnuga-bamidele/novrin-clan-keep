import assert from 'node:assert/strict'
import { test } from 'node:test'
import { Camera } from '../src/view/Camera.ts'
import { Hands, wheel } from '../src/view/Hands.ts'
import { Turn, type Point } from '../src/view/View.ts'

const near = (a: number, b: number) => assert.ok(Math.abs(a - b) < 1e-6, `${a} is not ${b}`)
const camera = (w = 1280, h = 800) => { const c = new Camera(); c.isWide = false; c.resize(w, h); return c }

test('a place of the window and of the land belong together, however the view is turned', () => {
    for (let n = 0; n < 4; n++) {
        const c = camera()
        c.turnTo(new Turn(n)); c.zoomBy(1.7, { x: 200, y: 500 }); c.pan(30, -50)
        const p = c.view(11.25, 20.5), [x, y] = c.ground(p)
        near(x, 11.25); near(y, 20.5)
    }
})
test('the whole village fits, and zooming ends at 0.4 of that and at 2.6', () => {
    const c = camera()
    near(c.zoom, 1280 / 1780); near(c.middle.y, 500)
    c.zoomBy(0.001); near(c.zoom, 1280 / 1780 * 0.4)
    c.zoomBy(1000); near(c.zoom, 2.6)
    c.grown = 2; c.fit(); near(c.zoom, 1280 / (1780 + 512))
})
test('what is under the finger stays there while zooming', () => {
    const c = camera(), at = { x: 300, y: 250 }, [x, y] = c.ground(at)
    c.zoomBy(1.5, at)
    const [u, v] = c.ground(at)
    near(u, x); near(v, y)
})
test('a turn keeps the place in the middle, and the whole field stays whole', () => {
    const c = camera()
    c.look(10, 20); c.turnTo(new Turn(1))
    const [x, y] = c.ground({ x: 640, y: 400 })
    near(x, 10); near(y, 20)
    const whole = camera()
    whole.turnTo(new Turn(3)); near(whole.middle.x, 0); near(whole.middle.y, 500)
})
test('another size keeps the own view, otherwise everything fits again; the edge of the land is the end', () => {
    const c = camera()
    c.resize(640, 400); near(c.zoom, 640 / 1780)
    c.zoomBy(2); const z = c.zoom; c.resize(900, 700); near(c.zoom, z)
    c.pan(-1e6, 1e6); near(c.middle.x, 1060); near(c.middle.y, -60)
    assert.deepEqual(c.edge({ x: 450, y: 300 }), { x: 0, y: 0 })
    near(c.edge({ x: 0, y: 690 }).x, -1); near(c.edge({ x: 0, y: 679 }).y, 0.5)
    near(Camera.sharpness(0.7, 2), 1.4); near(Camera.sharpness(9, 2), 6)
})
test('a hidden square is brought into view, a visible one moves nothing', () => {
    const c = camera()
    c.zoomBy(3); const m = c.middle; c.reveal({ x: 16, y: 16 }); assert.deepEqual(c.middle, m)
    c.reveal({ x: 4, y: 27 }); const p = c.view(4.5, 27.5); assert.ok(p.x > 0 && p.x < 1280 && p.y > 0 && p.y < 800)
})

function hands(way: 'pan' | 'hold' = 'pan') {
    const log: string[] = [], r = Math.round
    const h = new Hands({ press: () => { log.push('press'); return way }, drag: p => log.push(`drag ${p.x} ${p.y}`), release: (_, tap) => log.push(tap ? 'tap' : 'release'), drop: () => log.push('drop'), pan: (x, y) => log.push(`pan ${r(x)} ${r(y)}`), zoom: (f, at) => log.push(`zoom ${f.toFixed(2)} ${r(at.x)} ${r(at.y)}`), turn: n => log.push(`turn ${n}`) })
    const down = (id: number, x: number, y: number, time = 0, isTouch = true, button = 0) => h.down({ id, isTouch, button, at: { x, y }, time })
    return { log, h, down, at: (x: number, y: number): Point => ({ x, y }) }
}
test('a tap is short and still; a finger trembles more than a mouse', () => {
    for (const [x, time, isTouch, want] of [[109, 0.4, true, 'tap'], [100, 0.6, true, 'release'], [111, 0.1, true, 'release'], [103, 9, false, 'tap'], [105, 0.1, false, 'release']] as const) {
        const { log, h, down, at } = hands()
        down(1, 100, 100, 0, isTouch); h.move(1, at(x, 100)); h.up(1, at(x, 100), time)
        assert.equal(log.at(-1), want)
    }
})
test('one finger moves the field, or what is in the hand', () => {
    const a = hands('pan'); a.down(1, 0, 0); a.h.move(1, a.at(20, 5)); a.h.move(1, a.at(21, 5))
    assert.deepEqual(a.log, ['press', 'pan 20 5', 'pan 1 0']); assert.equal(a.h.held, null)
    const b = hands('hold'); b.down(1, 0, 0); b.h.move(1, b.at(20, 5))
    assert.deepEqual(b.h.held, { x: 20, y: 5 }); b.h.up(1, b.at(20, 5), 1)
    assert.deepEqual(b.log, ['press', 'drag 20 5', 'release']); assert.equal(b.h.held, null)
})
test('a second finger ends what the first began, and nothing is built or picked afterwards', () => {
    const { log, h, down, at } = hands('hold')
    down(1, 0, 0); h.move(1, at(20, 0)); down(2, 120, 0)
    assert.equal(h.held, null)
    h.move(2, at(220, 0)); h.up(2, at(220, 0), 0.1); h.move(1, at(25, 0)); h.up(1, at(25, 0), 0.2)
    assert.deepEqual(log, ['press', 'drag 20 0', 'drop', 'pan 50 0', 'zoom 2.00 120 0', 'pan 5 0']); assert.ok(h.isIdle)
})
test('a pointer that is lost never builds', () => {
    for (const end of ['cancel', 'lose'] as const) { const { log, h, down, at } = hands('hold'); down(1, 0, 0); h.move(1, at(20, 0)); h[end](1); h.up(1, at(20, 0), 0.1); assert.deepEqual(log, ['press', 'drag 20 0', 'drop']) }
})
test('a twist over 30 degrees turns one quarter for each gesture, also across 180 degrees', () => {
    for (const way of [1, -1]) {
        const { log, h, down, at } = hands(), spin = (d: number) => h.move(2, at(-100 * Math.cos(d * way * Math.PI / 180), -100 * Math.sin(d * way * Math.PI / 180)))
        down(1, 0, 0); down(2, -100, 0)
        for (const d of [10, 20, 29]) spin(d)
        assert.ok(!log.some(l => l.startsWith('turn')))
        for (const d of [32, 50, 80]) spin(d)
        assert.deepEqual(log.filter(l => l.startsWith('turn')), [`turn ${way}`])
    }
})
test('the right and the middle button only move the field', () => {
    const { log, h, down, at } = hands('hold')
    down(1, 0, 0, 0, false, 2); h.move(1, at(9, 0)); h.up(1, at(9, 0), 1)
    assert.deepEqual(log, ['pan 9 0'])
})
test('a wheel zooms, a trackpad moves, and with Ctrl it zooms', () => {
    const e = { deltaX: 0, deltaY: 0, deltaMode: 0, ctrlKey: false, metaKey: false }, zoom = (w: ReturnType<typeof wheel>) => 'zoom' in w ? w.zoom : 0
    assert.ok(zoom(wheel({ ...e, deltaY: -120 })) > 1.1); assert.ok(zoom(wheel({ ...e, deltaY: 3, deltaMode: 1 })) < 0.9)
    assert.deepEqual(wheel({ ...e, deltaX: 3, deltaY: 7.5 }), { pan: { x: -3, y: -7.5 } })
    assert.ok(zoom(wheel({ ...e, deltaY: -5, ctrlKey: true })) > 1)
})

// The scene without a screen: pictures and grounds come from nowhere
const scene = async () => {
    const { Field, fieldLook } = await import('../src/view/Field.ts'), { ArtNames } = await import('../src/view/Art.ts'), { Base, Building, Spot } = await import('../src/core/Base.ts')
    const { Texture } = await import('pixi.js')
    const sprite = { sheet: 0, x: 0, y: 0, w: 8, h: 8, ax: 4, ay: 0, size: 1 }, held: string[][] = [], named = Object.fromEntries(['keep0', 'nest0', 'scaffold2', 'troop-front-stand', ...Array.from({ length: 16 }, (_, m) => `wall0.${m}`)].map(n => [n, sprite]))
    const art = Object.assign(new ArtNames({ all: { scale: 1, sheets: ['a'], sprites: named, glows: {} } }), { picture: async (n: string) => n.startsWith('wall') && n !== 'wall0.2' ? { texture: Texture.EMPTY, box: { x: 0, y: 0, width: 8, height: 8 } } : null, hold: (names: Iterable<string>) => { held.push([...names]) } })
    const grounds = { ground: async () => null, paths: async () => null, water: async () => null }
    const base = new Base([new Building(1, 'keep', 1, Spot.at(14, 14)), new Building(2, 'nest', 1, Spot.at(8, 8))], new Set([Spot.keyAt(5, 6), Spot.keyAt(6, 6), Spot.keyAt(7, 6)]))
    const field = new Field(art as never, grounds as never)
    field.show(fieldLook({ base }), 1)
    await new Promise(r => setTimeout(r, 20))
    return { field, held, Spot, Field, look: fieldLook({ base }) }
}
test('whoever moves stands in one order with the buildings, and stays when the village changes', async () => {
    const { field, look } = await scene(), { Container } = await import('pixi.js'), mine = new Container()
    assert.equal(field.action, field.crowd)
    mine.zIndex = 5; field.action.addChild(mine)
    field.show({ ...look, land: 'moor', hasGrid: true, turn: new Turn(1) }, 2); field.show(look, 1)
    assert.equal(mine.parent, field.action); assert.ok(field.action.children.length > 3)
})
test('a hidden piece is shown again by setPiece, and everything is as before after the battle', async () => {
    const { field, Spot, Field } = await scene(), at = (x: number, y: number) => field.action.children.find(n => n.position.x === (x - y) * 32 && n.position.y === (x + y) * 16 && n.zIndex > 0)!, wall = at(5, 6), id = `w${Spot.keyAt(5, 6)}`
    assert.equal(wall.zIndex, Field.z('wall', { x: 5, y: 6 }))
    field.setBattle(true); field.hidePiece(id); assert.equal(wall.visible, false)
    field.setPiece(id, { alpha: 0.5 }); assert.equal(wall.visible, true); assert.equal(wall.alpha, 0.5)
    field.hidePiece(id); field.setBattle(false); assert.equal(wall.visible, true); assert.equal(wall.alpha, 1)
})
test('the sheets of battle and crowd are held together with those of the village', async () => {
    const { field, held, look } = await scene()
    field.holdAlso('battle', ['troop-front-stand']); field.show(look, 1); await new Promise(r => setTimeout(r, 20))
    for (const n of ['troop-front-stand', 'keep0', 'nest0', 'wall0.3']) assert.ok(held.at(-1)!.includes(n), n)
    field.holdAlso('battle', []); assert.ok(!held.at(-1)!.includes('troop-front-stand'))
})
test('a turn is ready after its pictures came, and one that cannot be drawn does not hold it up', async () => {
    const { field, look } = await scene(), next = { ...look, turn: new Turn(1) }
    let asked = 0, isReady = false
    field.onTurnable = () => { if (++asked < 50 && !isReady) { isReady = field.canTurn(next, 1); if (!isReady) field.show(look, 1) } }
    assert.equal(field.canTurn(next, 1), false); field.show(look, 1)
    await new Promise(r => setTimeout(r, 50))
    assert.ok(isReady); assert.ok(asked < 6, `asked ${asked} times`)
})
test('what is in sight is planted before what is out of sight', async () => {
    const { nearest } = await import('../src/view/Field.ts'), places = [{ x: 900, y: 500 }, { x: 10, y: 510 }, { x: 0, y: 2000 }, { x: 300, y: 500 }]
    // The next one is the last
    assert.deepEqual(nearest([0, 1, 2, 3], places, { x: 0, y: 500 }).reverse(), [1, 3, 0, 2])
    assert.deepEqual(nearest([0, 2, 3], places, { x: 900, y: 500 }).reverse(), [0, 3, 2])
})

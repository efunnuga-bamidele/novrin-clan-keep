// All small pictures, for `tools/thumbs.ts`, which calls `show` for one part after the other.
import { render } from 'preact'
import './thumbs.page.css'
import { Base } from '../src/core/Base.ts'
import { Campaign } from '../src/core/Campaign.ts'
import { Help, Kind, price as cost, Troop } from '../src/core/Rules.ts'
import { Goods } from '../src/core/Traits.ts'
import { Craft, PicturePlate } from '../src/ui/GameUI.tsx'
import { buildGroups, BuildItem } from '../src/ui/Lists.ts'
import { GoodsLine, price, Stars, Thumb, Thumbs, type Wish } from '../src/ui/Thumbs.tsx'
import { Art } from '../src/view/Art.ts'
import type { Land } from '../src/view/types.ts'

const card = (name: string, w: Wish | undefined, stuff = Craft.ofKind('hut')) => w && <div key={name}><PicturePlate stuff={stuff}><Thumb image={w} alt={name} /></PicturePlate>{name}</div>
const r = { base: new Base(), stone: 100, honey: 5 }, items = buildGroups.flatMap(g => g.items)
const village = (l: Land) => Campaign.villages.find(v => v.land === l)!.base
const parts: Record<string, () => unknown> = {
    build: () => items.map(i => card(BuildItem.name(i), i.is === 'kind' ? Thumbs.building(i.kind, 1) : Thumbs.ground(i.ground), i.is === 'kind' ? Craft.ofKind(i.kind) : 'slate')),
    highest: () => Kind.allCases.map(k => card(Kind.name(k), Thumbs.building(k, 7), Craft.ofKind(k))),
    people: () => [...Troop.allCases.map(t => card(t, Thumbs.troop(t), Craft.ofTroop(t))), ...Help.allCases.map(h => card(h, Thumbs.help(h))), ...Goods.allCases.map(g => card(g, Thumbs.goods(g), 'honey')),
        <Stars key="s" count={2} size={20} />, <GoodsLine key="g" stone={1200} honey={35} time={125} size={18} />, <span key="p">{price(cost(150, 5, 60), r, true, 18)}</span>],
    villages: () => ([['vale', true], ['moor', true], ['shore', false], ['fells', true]] as const).map(([l, isLight]) => <div key={l}><Thumb image={Thumbs.village(village(l), l, isLight, 1120)} width={560} />{l}</div>),
}
const ready = Art.load('/assets/art/').then(a => Thumbs.begin(a, new Worker('/.build/thumbs/thumbs.worker.js', { type: 'module' }), '/assets/art/'))
Object.assign(window, {
    /** Milliseconds until all are there, the longest time in which the page could do nothing else after it was built, and what the store keeps. */
    async show(part: string) {
        await ready
        const page = document.getElementById('page')!, gate = new MessageChannel(), { store } = Thumbs
        render(null, page); store.forget(); const drawn = store.drawn, start = performance.now()
        render(<div class="all">{parts[part]!() as never}</div>, page)
        const built = performance.now() - start, sizes = () => [...document.querySelectorAll('.thumb')].map(t => { const b = t.getBoundingClientRect(); return [b.x, b.y, b.width, b.height].map(Math.round).join() }).join(' '), before = sizes()
        let last = performance.now(), stall = 0
        await new Promise<void>(go => { gate.port1.onmessage = () => { const now = performance.now(); stall = Math.max(stall, now - last); last = now; if (store.isIdle) go(); else gate.port2.postMessage(0) }; gate.port2.postMessage(0) })
        const all = performance.now() - start
        await new Promise(go => setTimeout(go, 200))
        const wide = Math.round(document.querySelector('.thumb')!.getBoundingClientRect().width)
        return `${part}: first ${wide} points wide at ${devicePixelRatio} pixels, ${store.drawn - drawn} pictures (${store.failed} failed), ${(store.bytes / 1e6).toFixed(1)} MB, all there after ${Math.round(all)} ms; page built in ${built.toFixed(1)} ms, then longest stall ${stall.toFixed(1)} ms; ${before === sizes() ? 'nothing jumped' : 'JUMPED'}`
    },
})

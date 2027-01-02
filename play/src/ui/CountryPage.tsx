// Other settlements of one's own on a map, and what can be done for the one that is chosen (`CountryPage` in `WorldPages.swift`).
import type { CSSProperties } from 'preact'
import { useLayoutEffect, useRef, useState } from 'preact/hooks'
import { Site, Town, type Cost } from '../core/Country.ts'
import { Dice } from '../core/Dice.ts'
import { Duty } from '../core/Living.ts'
import { Refusal, type Realm } from '../core/Realm.ts'
import { Kind, Rules, div } from '../core/Rules.ts'
import { Lane } from '../core/Trade.ts'
import { Goods } from '../core/Traits.ts'
import './country.css'
import { Craft, GameButton, GamePage, TokenArt } from './GameUI.tsx'
import { useModel } from './observe.ts'
import './pages.css'
import { SteadyScroll } from './Shell.tsx'
import { Thumb, Thumbs, price, type Wish } from './Thumbs.tsx'

const number = (n: number) => n.toLocaleString('en')
/** What the place is known for. */
const signs: Record<Site, Kind> = { woodham: 'woodcutter', millbrook: 'mill', saltmere: 'fishery', irondale: 'ironmine', kilnford: 'foundry', goldacre: 'cowshed' }

export function CountryPage() {
    const m = useModel(), r = m.realm, [chosen, choose] = useState<Site>(m.site ?? 'woodham'), places = r.towns.length + 1
    return <GamePage title="Country" note={`${number(r.allPeople)} people in ${places} ${places === 1 ? 'place' : 'places'}`}>
        <div class="ct-room"><div class="ct-body"><CountryMap realm={r} chosen={chosen} choose={choose} /><div class="niche ct-detail"><SteadyScroll key={chosen} name={Site.name(chosen)}><Detail site={chosen} /></SteadyScroll></div></div></div>
    </GamePage>
}

function Detail({ site: s }: { site: Site }) {
    const m = useModel(), r = m.realm, t = r.town(s), noFound = r.whyNotFound(s), noRaise = r.whyNotRaiseTown(s)
    return <div class="ct-facts">
        <h3 class="inked" style={Craft.font(19)}>{t ? `${Site.name(s)}, level ${t.level}` : Site.name(s)}</h3>
        <p style={{ ...Craft.font(12.5, 'semibold'), color: Craft.faded }}>{Site.about(s)}.</p>
        <div class="ct-makes" style={Craft.font(11.5, 'bold')}>{Site.makes(s).map(g => <span key={g}><GoodsIcon goods={g} size={24} />{Goods.name(g)}</span>)}</div>
        {t ? <>
            <p style={{ ...Craft.font(12.5, 'bold'), color: Craft.pale }}>{number(Town.people(t))} people. {!t.way ? 'No way leads there yet, so nothing comes home.'
                : !r.isJoined(t) ? `${Kind.name(Lane.kind(t.way))} or the way from it is gone, so nothing comes home.` : `${Lane.name(t.way)} brings home ${div(Duty.makes(t.level) * Lane.share(t.way), 100)} of each in a minute.`}</p>
            {t.level < Rules.top && <><CostLine cost={Site.price(s, t.level + 1)} realm={r} /><Why no={noRaise} /><GameButton rank="primary" isDisabled={!!noRaise} work={() => m.raiseTown(s)}>Raise to level {t.level + 1}</GameButton></>}
            <h3 class="inked ct-ways" style={Craft.font(15)}>A way home</h3>
            <div class="ct-lanes">{Lane.allCases.map(w => { const no = r.whyNotJoin(s, w); return <div key={w} class="niche ct-way" role="group" aria-label={Lane.name(w)}>
                <div><span style={Craft.font(13)}>{Lane.name(w)}, {Lane.share(w)}%</span>{t.way === w ? <span class="ct-used" style={Craft.font(12)}>In use</span> : <GameButton size={11.5} isDisabled={!!no} label={`Join by ${Lane.name(w)}`} work={() => m.join(s, w)}>Lay it</GameButton>}</div>
                {t.way !== w && <><CostLine cost={Site.wayPrice(s, w)} realm={r} /><Why no={no} /></>}
            </div> })}</div>
        </> : <>
            <p style={Craft.font(12.5, 'semibold')}>Found a settlement here. It grows when you raise it, and sends home what it makes once a way leads there.</p>
            <CostLine cost={Site.price(s, 1)} realm={r} /><Why no={noFound} />
            <GameButton rank="primary" size={14} isDisabled={!!noFound} work={() => m.found(s)}>Found {Site.name(s)}</GameButton>
        </>}
    </div>
}
function Why({ no }: { no: Refusal | undefined }) { return no ? <p class="ct-why" style={Craft.font(11, 'semibold')}>{Refusal.text(no)}</p> : null }
function CostLine({ cost, realm: r }: { cost: Cost; realm: Realm }) {
    return <div class="ct-cost">{price(cost.price, r, false)}
        <span class="goods-line ct-goods" style={Craft.font(13)}><span role="img" aria-label={`${cost.coins} coins`}><TokenArt token="coin" /><span class={r.coins < cost.coins ? 'short' : undefined}>{number(cost.coins)}</span></span><GoodsRow goods={cost.price.goods} isShort={g => r.have(g) < cost.price.goods[g]!} /></span></div>
}
/** So many of each of the goods, in a `goods-line` (`GoodsRow` in `Cards.swift`). */
function GoodsRow({ goods, isShort }: { goods: Partial<Record<Goods, number>>; isShort: (g: Goods) => boolean }) {
    return <>{Goods.allCases.filter(g => (goods[g] ?? 0) > 0).map(g => <span key={g} role="img" aria-label={`${goods[g]} ${Goods.name(g).toLowerCase()}`}><GoodsIcon goods={g} size={18} /><span class={isShort(g) ? 'short' : undefined}>{goods[g]}</span></span>)}</>
}
/** A picture of each of the goods; its first letter until there is one. */
function GoodsIcon({ goods, size }: { goods: Goods; size: number }) {
    const image = Thumbs.goods(goods), side = `calc(${size}px * var(--letters))`
    return image ? <Thumb image={image} width={side} height={side} style={{ flex: 'none' }} /> : <span class="ct-letter" aria-hidden="true" style={{ width: side, height: side }}>{Goods.name(goods)[0]}</span>
}

// The map

type Look = { zoom: number; x: number; y: number }
const whole: Look = { zoom: 1, x: 0, y: 0 }, most = 3
/** The land always fills its frame. */
const inside = (l: Look, w: number, h: number): Look => { const zoom = Math.min(Math.max(l.zoom, 1), most), hold = (v: number, s: number) => Math.min(0, Math.max(s - s * zoom, v)); return { zoom, x: hold(l.x, w), y: hold(l.y, h) } }

/** Fingers move and zoom it; with keys each place is a button, and comes into sight when it is reached. */
function CountryMap({ realm: r, chosen, choose }: { realm: Realm; chosen: Site; choose: (s: Site) => void }) {
    const frame = useRef<HTMLDivElement>(null), [size, setSize] = useState({ w: 0, h: 0 }), [free, setLook] = useState(whole), look = inside(free, size.w, size.h)
    const fingers = useRef(new Map<number, { x: number; y: number }>()).current, grip = useRef<{ look: Look; x: number; y: number; far: number; isMoving: boolean } | undefined>(undefined)
    useLayoutEffect(() => {
        const see = new ResizeObserver(() => { const f = frame.current; if (f) setSize({ w: f.clientWidth, h: f.clientHeight }) })
        see.observe(frame.current!)
        return () => see.disconnect()
    }, [])
    /** The middle of the fingers in the frame, and how far they are from each other. */
    const hold = () => { const [a, b = a] = [...fingers.values()], f = frame.current!.getBoundingClientRect(); return { x: (a.x + b.x) / 2 - f.x, y: (a.y + b.y) / 2 - f.y, far: Math.hypot(a.x - b.x, a.y - b.y) } }
    const take = (isMoving: boolean) => { grip.current = fingers.size > 0 ? { look, ...hold(), isMoving } : undefined }
    const down = (e: PointerEvent) => { if (fingers.size >= 2 || e.button !== 0) return; fingers.set(e.pointerId, { x: e.clientX, y: e.clientY }); take(grip.current?.isMoving ?? false) }
    const move = (e: PointerEvent) => {
        const g = grip.current
        if (!g || !fingers.has(e.pointerId)) return
        fingers.set(e.pointerId, { x: e.clientX, y: e.clientY })
        const now = hold()
        if (!g.isMoving) {
            if (Math.hypot(now.x - g.x, now.y - g.y) < 8 && Math.abs(now.far - g.far) < 8) return
            // From here on it is no touch of a place
            g.isMoving = true; for (const id of fingers.keys()) frame.current!.setPointerCapture(id)
        }
        const zoom = Math.min(Math.max(g.look.zoom * (g.far > 0 ? now.far / g.far : 1), 1), most), k = zoom / g.look.zoom
        setLook(inside({ zoom, x: now.x - (g.x - g.look.x) * k, y: now.y - (g.y - g.look.y) * k }, size.w, size.h))
    }
    const up = (e: PointerEvent) => { if (fingers.delete(e.pointerId)) take(fingers.size > 0) }
    const reach = (x: number, y: number) => setLook(l => {
        const near = (v: number, at: number, s: number) => { const on = v + at * s * l.zoom, edge = Math.min(70, s / 3); return v + Math.max(edge - on, 0) + Math.min(s - edge - on, 0) }
        return l.zoom === 1 || fingers.size > 0 ? l : { zoom: l.zoom, x: near(l.x, x, size.w), y: near(l.y, y, size.h) }
    })
    // On a small map the pictures are smaller, until one comes closer
    const k = Math.min(1, Math.max(0.68, Math.min(size.w * look.zoom / 620, size.h * look.zoom / 470) || 1))
    return <div ref={frame} class="ct-map" role="group" aria-label="Map of your country" onPointerDown={down} onPointerMove={move} onPointerUp={up} onPointerCancel={up}>
        <div class="ct-land" style={{ width: `${look.zoom * 100}%`, height: `${look.zoom * 100}%`, transform: `translate(${look.x}px, ${look.y}px)` }}>
            <Land w={size.w} h={size.h} zoom={look.zoom} towns={r.towns} />
            <div class="ct-place" role="img" aria-label="Birch Vale, your home" style={spot('Birch Vale', 104 * k, 0.5, 0.48)}><Sign name="Birch Vale" image={Thumbs.building('keep', r.level)} size={104 * k} /></div>
            {Site.allCases.map(s => {
                const t = r.town(s), at = Site.place(s), name = t ? `${Site.name(s)} ${t.level}` : Site.name(s)
                return <button key={s} type="button" class={`ct-place${t ? '' : ' unfounded'}`} aria-pressed={chosen === s} aria-label={`${Site.name(s)}, ${t ? `level ${t.level}` : 'not founded'}`} style={spot(name, 76 * k, at.x, at.y)} onClick={() => choose(s)} onFocus={() => reach(at.x, at.y)}><Sign name={name} image={Thumbs.building(signs[s], t?.level ?? 1)} size={76 * k} /></button>
            })}
        </div>
    </div>
}
/** Its middle where it lies on the map, but whole inside the map however large the letters are. */
function spot(name: string, size: number, x: number, y: number): CSSProperties {
    const w = `calc(${name.length * 3.7 + 12}px * var(--letters))`, h = `calc(${size * 0.43}px + 11px * var(--letters))`
    return { left: `clamp(${w}, ${x * 100}%, 100% - ${w})`, top: `clamp(${h}, ${y * 100}%, 100% - ${h})` }
}
function Sign({ name, image, size }: { name: string; image: Wish; size: number }) {
    // Whole inside its room, as wide as `size` at most
    const width = Math.min(size, size * 0.86 * image.width / image.height)
    return <><span class="ct-picture" style={{ width: `${size}px`, height: `${size * 0.86}px` }}><Thumb image={image} width={width} /></span><span class="ct-name" style={Craft.font(12)}>{name}</span></>
}

/** Hills, woods, a river to the sea, and the ways that were laid. Painted once for its size; while fingers zoom it is stretched, and painted again when they rest. */
function Land({ w, h, zoom, towns }: { w: number; h: number; zoom: number; towns: readonly Town[] }) {
    const canvas = useRef<HTMLCanvasElement>(null), last = useRef('')
    const ways = towns.map(t => `${t.site} ${t.way}`).join()
    useLayoutEffect(() => {
        if (w === 0 || h === 0) return
        const now = `${w} ${h} ${ways}`, draw = () => {
            last.current = now
            const c = canvas.current!, sharp = Math.min(devicePixelRatio * zoom, Math.sqrt(8e6 / (w * h)))
            c.width = Math.round(w * sharp); c.height = Math.round(h * sharp)
            // A small map shows the same land from higher up
            const k = Math.min(1, Math.max(0.5, Math.min(w / 700, h / 530)))
            paint(c.getContext('2d')!, w / k, h / k, sharp * k, towns)
        }
        if (last.current !== now) { draw(); return }
        const later = setTimeout(draw, 160)
        return () => clearTimeout(later)
    }, [w, h, zoom, ways])
    return <canvas ref={canvas} class="ct-ground" aria-hidden="true" />
}
function paint(c: CanvasRenderingContext2D, w: number, h: number, scale: number, towns: readonly Town[]) {
    const p = (x: number, y: number) => [x * w, y * h] as const
    const shade = (x0: number, y0: number, x1: number, y1: number, a: string, b: string) => { const g = c.createLinearGradient(x0, y0, x1, y1); g.addColorStop(0, a); g.addColorStop(1, b); return g }
    const fill = (path: Path2D, style: string | CanvasGradient) => { c.fillStyle = style; c.fill(path) }
    const line = (path: Path2D, style: string, width: number, cap: CanvasLineCap = 'round', dash: number[] = []) => { c.strokeStyle = style; c.lineWidth = width; c.lineCap = cap; c.setLineDash(dash); c.stroke(path) }
    const oval = (x: number, y: number, rx: number, ry: number) => { const o = new Path2D(); o.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2); return o }
    const shape = (...all: (readonly [number, number])[]) => { const s = new Path2D(); for (const [x, y] of all) s.lineTo(x, y); s.closePath(); return s }
    c.setTransform(scale, 0, 0, scale, 0, 0)
    c.fillStyle = shade(0, 0, 0, h, '#9cc45a', '#7fb043'); c.fillRect(0, 0, w, h)
    const d = new Dice(7), any = (a: number, b: number) => a + (b - a) * d.below(1000) / 1000
    // Fields and meadows
    for (let n = 0; n < 46; n++) { const x = any(0, 1), y = any(0, 1), r = any(0.05, 0.13) * w; fill(oval(x * w, y * h, r, r * 0.4), ['#b4d26a59', '#8dbb4c59', '#c9ce6c59'][d.below(3)]) }
    // The sea in the lower right, and the river that runs into it
    const sea = new Path2D(); sea.moveTo(...p(1, 0.5)); sea.bezierCurveTo(...p(0.93, 0.58), ...p(0.98, 0.74), ...p(0.9, 0.82)); sea.bezierCurveTo(...p(0.84, 0.89), ...p(0.76, 0.9), ...p(0.72, 1)); sea.lineTo(...p(1, 1)); sea.closePath()
    line(sea, '#ebd9a0', 16); fill(sea, shade(...p(0.85, 0.6), ...p(1, 1), '#4fb3c9', '#1f7fa6'))
    const river = new Path2D(); river.moveTo(...p(0.42, 0)); river.bezierCurveTo(...p(0.34, 0.16), ...p(0.46, 0.32), ...p(0.38, 0.5)); river.bezierCurveTo(...p(0.32, 0.72), ...p(0.62, 0.6), ...p(0.92, 0.86))
    line(river, '#d9c98e', 19); line(river, '#3e9dbb', 13); line(river, 'rgb(255 255 255 / .25)', 2, 'round', [14, 22])
    // Mountains
    for (const [x, y, k] of [[0.6, 0.1, 1], [0.67, 0.14, 0.8], [0.47, 0.09, 0.75], [0.73, 0.09, 0.9], [0.92, 0.12, 0.8]]) {
        const a = 0.075 * k * w, b = a * 1.15, [tx, ty] = p(x, y)
        fill(shape([tx - a, ty + b * 0.5], [tx, ty - b * 0.5], [tx + a, ty + b * 0.5]), shade(tx - a, ty, tx + a, ty, '#c9bba0', '#8d8a72'))
        fill(shape([tx - a * 0.3, ty - b * 0.2], [tx, ty - b * 0.5], [tx + a * 0.3, ty - b * 0.2], [tx + a * 0.1, ty - b * 0.26], [tx - a * 0.08, ty - b * 0.14]), 'rgb(255 255 255 / .9)')
    }
    // Woods, denser round Woodham
    for (let n = 0; n < 120; n++) {
        const x = n < 70 ? any(0.03, 0.34) : any(0, 1), y = n < 70 ? any(0.06, 0.46) : any(0, 1), r = any(5, 9), [qx, qy] = p(x, y)
        if (c.isPointInPath(sea, qx * scale, qy * scale) || Site.allCases.some(s => Math.hypot(Site.place(s).x - x, Site.place(s).y - y) < 0.075) || Math.hypot(x - 0.5, y - 0.48) <= 0.12) continue
        fill(oval(qx, qy + r * 0.4, r, r * 0.4), 'rgb(0 0 0 / .16)')
        fill(oval(qx, qy - r * 0.5, r, r), shade(qx, qy - r * 1.5, qx, qy + r * 0.5, '#6fae3e', '#2f6b2c'))
    }
    for (const t of towns) {
        if (!t.way) continue
        const at = Site.place(t.site), [ax, ay] = p(0.5, 0.52), [bx, by] = p(at.x, at.y + 0.03), bend = t.way === 'air' ? 0.22 : 0.08, way = new Path2D()
        way.moveTo(ax, ay); way.quadraticCurveTo((ax + bx) / 2 + (by - ay) * bend, (ay + by) / 2 - Math.abs(bx - ax) * bend, bx, by)
        switch (t.way) {
            case 'road': line(way, '#8a6b42', 9); line(way, '#dcc08a', 6); break
            case 'rail': line(way, '#5b3a22', 10, 'butt', [3, 6]); line(way, '#4a4f58', 3, 'butt'); break
            case 'water': line(way, 'rgb(255 255 255 / .9)', 3, 'round', [2, 9]); break
            case 'air': line(way, '#fff', 2.5, 'round', [11, 8]); break
        }
    }
}

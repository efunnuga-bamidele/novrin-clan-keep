// What the village is beyond its walls: life at home, the Market and its roads (`WorldPages.swift`).
import type { ComponentChildren } from 'preact'
import { useEffect, useRef, useState } from 'preact/hooks'
import type { Building } from '../core/Base.ts'
import { Campaign } from '../core/Campaign.ts'
import { Age, Law, type Cause } from '../core/Living.ts'
import { Refusal, type Realm } from '../core/Realm.ts'
import { Kind } from '../core/Rules.ts'
import { Lane, Route, Vehicle } from '../core/Trade.ts'
import { Goods } from '../core/Traits.ts'
import { Recipe } from '../core/World.ts'
import { Craft, GameButton, GamePage, GamePanel, Glyph, RoundButton, TokenArt, WorkBar } from './GameUI.tsx'
import { useModel } from './observe.ts'
import './pages.css'
import { SteadyScroll } from './Shell.tsx'
import { Thumb, Thumbs, time } from './Thumbs.tsx'
import type { Token } from './Tokens.ts'

const number = (n: number): string => n.toLocaleString('en'), small = (g: Goods): string => Goods.name(g).toLowerCase(), both = (all: readonly Goods[]): string => all.map(small).join(' and ')
/** A rendered picture of each of the goods; its first letter until there is one. */
function GoodsIcon({ goods, size }: { goods: Goods; size: number }) {
    const image = Thumbs.goods(goods)
    return image ? <Thumb image={image} width={size} height={size} class="pg-still" /> : <span class="pg-letter pg-still" aria-hidden="true" style={{ width: `${size}px`, height: `${size}px` }}>{Goods.name(goods)[0]}</span>
}

/** People, joy, pace, power and coins, over the field. Leads to the panel about them. A fortress without people has nothing to show here. */
export function LifeStrip() {
    const m = useModel(), r = m.realm
    if (r.age === 'fortress' && r.coins === 0 && !r.base.buildings.some(b => Kind.isWorld(b.kind))) return null
    const p = r.power, one = (token: Token, text: string) => <span><TokenArt token={token} size={20} />{text}</span>
    return <button type="button" class="pg-strip" style={Craft.font(13)} title={`Life in your ${r.age} (V)`} onClick={() => { m.panel = 'life' }}
        aria-label={`Village life. ${r.people} of ${r.homes} people, joy ${r.joy}, work at ${r.pace} percent, ${r.coins} coins`}><span class="pg-pill">
        {one('people', `${r.people}/${r.homes}`)}{one('joy', `${r.joy}`)}{one('speed', `${r.pace}%`)}{p.made > 0 && one('power', `${p.made}/${p.used}`)}{one('coin', number(r.coins))}</span></button>
}

function Box({ title, value, children }: { title: string; value: string; children?: ComponentChildren }) {
    return <section class="niche pg-box"><header><h3 class="inked">{title}</h3><b>{value}</b></header>{children}</section>
}
const Causes = ({ title, value, all }: { title: string; value: string; all: readonly Cause[] }) => <Box title={title} value={value}>{all.map(c => <div key={c.name}>
    <p class="pg-pair"><span>{c.name}</span><span class={c.has === c.most ? 'pg-good' : undefined}>{c.has} of {c.most}</span></p>{c.has < c.most && <p class="pg-small">{c.help}</p>}</div>)}</Box>

/** Why people are as glad and as quick as they are, what the next age needs, and the laws. */
export function LifePanel() {
    const m = useModel(), r = m.realm, next = Age.next(r.age), isFull = r.laws.size >= r.lawRoom
    const coming = r.people >= r.homes ? ' Every home is taken.' : r.isFed ? ' New people are coming.' : ' More will come when there is food for all.'
    return <GamePanel title={`Life in your ${Age.name(r.age)}`} class="pg-life" close={() => { m.panel = undefined }}><SteadyScroll name="Village life"><div class="pg-column"><div class="pg-three">
        <Causes title="Joy" value={`${r.joy} of 100`} all={r.joyCauses} />
        <div class="pg-stack"><Causes title="How fast work is done" value={`${r.pace}%`} all={r.paceCauses} />
            <Box title="People" value={`${r.people} of ${r.homes}`}><p class="pg-small">There is work for {r.workPlaces}. They eat {number(r.hungerTenths / 10)} meals a minute.{coming}</p></Box></div>
        <div class="pg-stack"><Box title={next ? `On the way to a ${Age.name(next)}` : 'A Country'} value={next ? `+${number(Age.gift(next))} coins` : ''}>
            {next ? r.needs(next).map(n => { const isMet = n.has >= n.of; return <p key={n.text} class="pg-pair pg-need"><i class={isMet ? 'pg-good' : undefined} role="img" aria-label={isMet ? 'Done' : 'Missing'}><Glyph kind={isMet ? 'circleCheck' : 'circle'} size={14} /></i><span>{n.text}</span>{n.of > 1 && <span>{Math.min(n.has, n.of)} of {n.of}</span>}</p> })
                : <p class="pg-small">From a fortress to a country. {number(r.allPeople)} people live in it.</p>}</Box>
            <Box title="Laws" value={`${r.laws.size} of ${r.lawRoom}`}>{r.lawRoom === 0 ? <p class="pg-small">A Town Hall keeps the laws of your country.</p> : Law.allCases.map(l => {
                const isOn = r.laws.has(l)
                return <button key={l} type="button" class="pg-law" aria-pressed={isOn} disabled={!isOn && isFull} onClick={() => m.toggle(l)}><Glyph kind={isOn ? 'squareCheck' : 'square'} size={15} /><span><b>{Law.name(l)}</b><span class="pg-small">{Law.about(l)}</span></span></button>
            })}</Box></div></div>
        <Box title="Goods in store" value={`room for ${r.goodsRoom} of each`}><div class="pg-stores">{Goods.allCases.map(g => { const have = r.have(g), from = Recipe.from(g)
            return <div key={g} role="img" class={have === 0 ? 'pg-none' : undefined} title={from} aria-label={`${Goods.name(g)}: ${have}. ${from}`}><GoodsIcon goods={g} size={24} /><span><b>{have}</b><small>{Goods.name(g)}</small></span></div> })}</div></Box>
    </div></SteadyScroll></GamePanel>
}

// Trade

export function TradePage() {
    const r = useModel().realm
    return <GamePage title="Trade" note={`${number(r.coins)} coins. The Market brings ${r.coinFlow} a minute.`}><SteadyScroll name="Trade"><div class="pg-column"><div class="pg-trade"><MarketPlace /><Roads /></div></div></SteadyScroll></GamePage>
}
function MarketPlace() {
    const r = useModel().realm, [amount, setAmount] = useState(10)
    return <section class="niche pg-market"><h3 class="inked">The Market</h3>
        <p class="pg-small">{r.levelOf('market') === 0 ? 'Build a Market to sell and buy here.' : 'The more you sell at once, the less the next ones bring. It passes after some minutes.'}</p>
        <Amount now={amount} most={Math.max(10, r.goodsRoom)} set={setAmount} />
        {Goods.allCases.map(g => <Ware key={g} goods={g} amount={amount} />)}</section>
}
/** How many go over the counter at once. − and + go on while they are held, in tens after a while. */
function Amount({ now, most, set }: { now: number; most: number; set: (n: number) => void }) {
    const [typed, setTyped] = useState<string>(), latest = useRef(now), timer = useRef<ReturnType<typeof setTimeout>>(undefined), wasHeld = useRef(false)
    latest.current = now
    const to = (n: number) => { latest.current = Math.min(most, Math.max(1, n)); set(latest.current) }
    const stop = () => { clearTimeout(timer.current); removeEventListener('pointerup', stop); removeEventListener('pointercancel', stop); removeEventListener('blur', stop) }
    useEffect(() => stop, [])
    const hold = (by: number) => {
        stop(); wasHeld.current = false
        addEventListener('pointerup', stop); addEventListener('pointercancel', stop); addEventListener('blur', stop)
        let n = 0
        const go = () => {
            wasHeld.current = true; n += 1
            to(n <= 10 ? latest.current + by : by > 0 ? (Math.floor(latest.current / 10) + 1) * 10 : (Math.ceil(latest.current / 10) - 1) * 10)
            timer.current = setTimeout(go, 90)
        }
        timer.current = setTimeout(go, 400)
    }
    const button = (by: number, label: string) => <span onPointerDown={e => { if (e.button === 0) hold(by) }} onKeyDown={() => { wasHeld.current = false }} onContextMenu={e => e.preventDefault()}>
        {/* What the letting go of a held button would add once more */}
        <RoundButton label={label} size={30} isDisabled={by < 0 ? now <= 1 : now >= most} work={() => { if (wasHeld.current) wasHeld.current = false; else to(latest.current + by) }}><Glyph kind={by < 0 ? 'minus' : 'plus'} size={12} /></RoundButton></span>
    return <div class="pg-amount" role="group" aria-label="Amount">{button(-1, 'Less')}
        <input type="text" inputMode="numeric" autocomplete="off" aria-label="Amount to sell or buy" style={Craft.font(16)} value={typed ?? String(now)} onFocus={e => e.currentTarget.select()} onBlur={() => setTyped(undefined)}
            onInput={e => { const t = e.currentTarget.value.replace(/\D/g, '').slice(0, 7); e.currentTarget.value = t; setTyped(t); if (Number(t) > 0) to(Number(t)) }} onKeyDown={e => { e.stopPropagation(); if (e.key === 'Enter' || e.key === 'Escape') e.currentTarget.blur() }} />
        {button(1, 'More')}<span class="pg-small">at once</span></div>
}
function Ware({ goods: g, amount }: { goods: Goods; amount: number }) {
    const m = useModel(), r = m.realm, have = r.have(g), mood = r.mood(g), flow = r.flow(g), n = Math.min(amount, Math.max(1, have)), name = small(g)
    // What cannot be done looks so, and says why when it is pressed: fingers have no hints
    const deal = (what: string, n: number, coins: number, why: Refusal | undefined, work: () => void) => { const words = why && Refusal.text(why)
        return <GameButton size={11.5} class={why && 'pg-refused'} help={words ?? `${what} ${n}`} label={`${what} ${n} ${name} for ${coins} coins${words ? `. ${words}` : ''}`} work={work}>{what} {n} for {coins}</GameButton> }
    return <div class="pg-ware" role="group" aria-label={Goods.name(g)}><GoodsIcon goods={g} size={34} /><div class="pg-name"><b>{Goods.name(g)}</b><small>{have} of {r.goodsRoom}{flow > 0 && `, +${flow} a minute`}</small></div>
        <span class={mood > 0 ? 'pg-mood pg-good' : 'pg-mood pg-bad'}>{mood !== 0 && `${mood > 0 ? '+' : '−'}${Math.abs(mood)}%`}</span>
        {deal('Sell', n, r.pays(g, n), r.whyNotSellGoods(g, n), () => m.sellGoods(g, n))}{deal('Buy', amount, r.asks(g, amount), r.whyNotBuyGoods(g, amount), () => m.buyGoods(g, amount))}</div>
}

// Routes

function Roads() {
    const r = useModel().realm, senders = r.base.buildings.filter(b => Lane.of(b.kind)), known = Campaign.villages.filter(v => r.starCount(v.id) > 0)
    return <section class="niche pg-roads"><h3 class="inked">On the way</h3>
        {senders.length === 0 ? <p class="pg-small">Carts, boats, trains and aircraft carry goods to villages you have beaten, and come back with coins or with other goods. Build a Depot, a Harbour, a Railway Station or an Airport.</p>
            : known.length === 0 ? <p class="pg-small">Beat a village first. Then you can trade with it.</p> : <Composer senders={senders} known={known} />}
        {r.routes.map(t => <Way key={t.id} route={t} realm={r} />)}</section>
}
/** A list of the system under a button of the game. */
function Picker<T extends string | number>({ title, now, value, all, pick }: { title: string; now: string; value: T; all: readonly (readonly [T, string])[]; pick: (v: T) => void }) {
    return <label class="pg-picker"><span class="pg-small">{title}</span><span class="pg-pick"><span class="game-button carved stone" style={{ '--size': '12px' }} aria-hidden="true"><span>{now}</span><i /></span>
        <select aria-label={`${title}: ${now}`} value={value} onChange={e => { const v = all[e.currentTarget.selectedIndex]; if (v) pick(v[0]) }}>{all.map(([v, text]) => <option key={v} value={v} selected={v === value}>{text}</option>)}</select></span></label>
}
function Composer({ senders, known }: { senders: readonly Building[]; known: typeof Campaign.villages }) {
    const m = useModel(), r = m.realm, [from, setFrom] = useState<number>(), [village, setVillage] = useState(1), [gives, setGives] = useState<Goods>('wood'), [wants, setWants] = useState<Goods>()
    const b = senders.find(s => s.id === from) ?? senders[0], v = r.vehicle(b.id)!, to = known.find(k => k.id === village) ?? known[0], brings = wants === gives ? undefined : wants
    const why = r.whyNotSend(b.id, to.id, gives, brings), gain = r.gain(gives, Vehicle.cargo(v), to.id, brings)
    return <div class="pg-send">
        <Picker title="With" now={`${Kind.name(b.kind)} (${Vehicle.name(v)})`} value={b.id} pick={setFrom} all={senders.map(s => [s.id, `${Kind.name(s.kind)}, level ${s.level}: ${r.routes.filter(t => t.from === s.id).length} of ${r.vehicles(s.id)} on the way`] as const)} />
        <Picker title="To" now={to.name} value={to.id} pick={setVillage} all={known.map(k => [k.id, k.name] as const)} />
        <Picker title="Carry" now={Goods.name(gives)} value={gives} pick={setGives} all={Goods.allCases.map(g => [g, `${Goods.name(g)} (${r.have(g)})`] as const)} />
        <Picker<Goods | ''> title="Bring" now={brings ? Goods.name(brings) : 'Coins'} value={brings ?? ''} pick={g => setWants(g === '' ? undefined : g)} all={[['', 'Coins'], ...Goods.allCases.filter(g => g !== gives).map(g => [g, Goods.name(g)] as const)]} />
        <p class="pg-small">{to.name} pays double for {both(to.wants)}, and has {both(to.offers)} cheaply.</p>
        <p class="pg-gain">{Vehicle.cargo(v)} {small(gives)} bring {number(gain)} {brings ? small(brings) : 'coins'} every {time(r.journey(b.id, to.id))}.</p>
        {why && <p class="pg-small pg-bad">{Refusal.text(why)}</p>}
        <GameButton rank="primary" size={13} isDisabled={why !== undefined} work={() => m.send(b.id, to.id, gives, brings)}>Send it</GameButton></div>
}
function Way({ route: t, realm: r }: { route: Route; realm: Realm }) {
    const m = useModel(), v = r.vehicle(t.from), name = Campaign.villages[t.village - 1].name, title = `${v ? Vehicle.name(v) : ''} to ${name}`
    return <div class="pg-way" role="group" aria-label={title}><GoodsIcon goods={t.gives} size={28} /><div class="pg-grow"><b>{title}</b>
        {Route.isAway(t) ? <WorkBar part={Route.part(t)} name={name} /> : <p class="pg-small">{r.isFull(t) ? `Waits for room for ${t.wants ? small(t.wants) : 'coins'}` : `Waits for ${v ? Vehicle.cargo(v) : 0} ${small(t.gives)}`}</p>}</div>
        {t.wants ? <GoodsIcon goods={t.wants} size={28} /> : <TokenArt token="coin" size={28} />}<GameButton size={11.5} label={`Stop: ${title}`} help="What is on the way comes back" work={() => m.stop(t)}>Stop</GameButton></div>
}

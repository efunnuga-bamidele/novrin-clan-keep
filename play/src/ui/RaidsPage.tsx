// `RaidsPage.swift`: the five lands with their villages, the one that was chosen, and villages without end.
import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks'
import { Campaign, Land, type Village } from '../core/Campaign.ts'
import { Realm } from '../core/Realm.ts'
import { look } from '../view/ground/Look.ts'
import { AppModel } from './AppModel.ts'
import { Carved, GameButton, GamePage, Glyph, Niche, RoundButton } from './GameUI.tsx'
import { useModel } from './observe.ts'
import { SteadyScroll } from './Shell.tsx'
import { GoodsLine, Stars, Thumb, Thumbs } from './Thumbs.tsx'
import { ShieldShape } from './Tokens.ts'
import './raids.css'

const narrow = matchMedia('(max-width: 599.98px) and (orientation: portrait)')
export function RaidsPage() {
    const m = useModel(), [isNarrow, set] = useState(narrow.matches)
    useEffect(() => { const see = () => set(narrow.matches); narrow.addEventListener('change', see); return () => narrow.removeEventListener('change', see) }, [])
    // As on the Mac, Enter goes there when nothing else has the focus
    useEffect(() => {
        const key = (e: KeyboardEvent) => { if (e.key === 'Enter' && !e.defaultPrevented && !m.question && !(e.target as Element).closest?.('button, input, dialog') && isOpen(m)) { e.preventDefault(); m.scout(m.target) } }
        addEventListener('keydown', key)
        return () => removeEventListener('keydown', key)
    }, [m])
    return <GamePage title="Raids" note={`${m.realm.allStars} of ${Campaign.villages.length * 3} stars. Each village opens when the one before has a star.`}><div class="raids">
        <SteadyScroll name="Lands"><div class="raids-column">{Land.allCases.map(l => <LandCard key={l} land={l} />)}{isNarrow && <EndlessCard />}</div></SteadyScroll>
        <SteadyScroll name="The chosen village" class="raids-side"><div class="raids-column"><TargetCard />{!isNarrow && <EndlessCard />}</div></SteadyScroll>
    </div></GamePage>
}
const isOpen = (m: AppModel) => m.target.is !== 'village' || m.realm.isOpen(m.target.n)
/** One of the five lands with its six villages along a path, or in two rows where it is small. */
function LandCard({ land }: { land: Land }) {
    const k = look(land), color = (c: readonly number[], by: number) => `rgb(${c.map(v => Math.round(v * by * 255)).join(' ')})`, off = [10, -6, 8, -8, 6, -4]
    const way = (n: number, across: number) => off.slice(0, n).map((o, i) => [across * (i % across + 0.5) * 100 / across / across, 70 + o] as const)
    const path = (all: readonly (readonly [number, number])[], step: number) => all.map(([x, y], i) => i === 0 ? `M${x} ${y}` : `C${all[i - 1]![0] + step / 2} ${all[i - 1]![1]} ${x - step / 2} ${y} ${x} ${y}`).join('')
    const two = way(6, 3).map(([x, y], i) => [x, i < 3 ? y : y + 104] as const)
    const line = (d: string, high: number, name: string) => <svg class={name} viewBox={`0 0 100 ${high}`} preserveAspectRatio="none" aria-hidden="true"><path d={d} stroke="#24140b" transform="translate(0 1.5)" /><path d={d} stroke="#f5ead3" /></svg>
    return <section class="raid-land" aria-label={Land.name(land)} style={{ background: `linear-gradient(135deg, ${color(k.around, 0.72)}, ${color(k.ground, 0.6)})` }}>
        {line(path(way(6, 6), 100 / 6), 156, 'way six')}{line(path(two.slice(0, 3), 100 / 3) + path(two.slice(3), 100 / 3), 260, 'way three')}
        <Carved stuff="dark" corner={10} lip={3} isGilded class="land-name"><h3 class="inked">{Land.name(land)}</h3></Carved>
        {Campaign.villages.filter(v => v.land === land).map((v, i) => <Medal key={v.id} village={v} n={i} off={off[i]!} />)}
    </section>
}
function Medal({ village: v, n, off }: { village: Village; n: number; off: number }) {
    const m = useModel(), isOpen = m.realm.isOpen(v.id), isOn = m.target.is === 'village' && m.target.n === v.id, stars = m.realm.starCount(v.id), at = useRef<HTMLButtonElement>(null)
    useLayoutEffect(() => { if (isOn) at.current!.scrollIntoView({ block: 'nearest' }) }, [])
    return <button ref={at} type="button" class={`medal${isOpen ? stars > 0 ? ' won' : '' : ' closed'}`} aria-pressed={isOn} aria-label={`${v.id}, ${v.name}, ${isOpen ? `${stars} of 3 stars` : 'closed'}`} style={{ '--n': n, '--c': n % 3, '--r': Math.trunc(n / 3), '--off': `${off}px` }} onClick={() => { m.target = { is: 'village', n: v.id }; m.sound('tap') }}>
        <span class="medal-shield"><svg viewBox="-6 -6 54 60" aria-hidden="true">{isOn && <><path d={ShieldShape(-6, -6, 54, 60)} fill="#24140b" /><path d={ShieldShape(-4, -4, 50, 56)} fill="#fff" /></>}<path d={ShieldShape(0, 0, 42, 48)} fill="#24140b" /><path d={ShieldShape(1.5, 1.5, 39, 45)} fill="#edb23c" opacity={isOpen ? 1 : 0.45} /><path class="medal-face" d={ShieldShape(4, 4, 34, 40)} /></svg>
            {isOpen ? <b class="inked">{v.id}</b> : <Glyph kind="lock" size={15} />}</span>
        <span class="medal-stars">{[0, 1, 2].map(s => <span key={s} class={s < stars ? 'won' : undefined}><Glyph kind="star" size={12} /></span>)}</span><span class="medal-name">{v.name}</span>
    </button>
}
/** The village that was chosen, and the way there. */
function TargetCard() {
    const m = useModel(), r = m.realm, t = m.target, b = r.baseOf(t), v = t.is === 'village' ? Campaign.villages[t.n - 1] : undefined, loot = Realm.loot(t), open = isOpen(m)
    return <Niche class="target">{b && <>
        <Carved corner={12} lip={3} isGilded class="target-picture"><Thumb image={Thumbs.village(b, AppModel.landOf(t), m.isLight)} width="100%" height="100%" /></Carved>
        <div class="target-words"><div class="line"><h3 class="inked">{AppModel.titleOf(t)}</h3>{v && <Stars count={r.starCount(v.id)} size={15} />}</div>
            <p>{v?.word ?? 'Drawn from its number. The same number gives the same village on every device.'}</p></div>
        <div class="target-facts"><div class="line"><span>Loot</span><GoodsLine stone={loot.stone} honey={loot.honey} /></div>
            {v && <div class="line"><span>Can be won with</span><b class={r.level < v.level ? 'warned' : undefined}>Keep level {v.level}</b></div>}
            {!open && v && <p class="warned">Win a star at {Campaign.villages[Math.max(0, v.id - 2)]!.name} first.</p>}</div>
        <GameButton class="whole" rank="primary" size={15} isDisabled={!open} work={() => m.scout(t)}>Go there</GameButton>
        <div class="line army"><span>Your army: {r.army.count} troops, room {r.army.room} of {r.troopRoom}</span><GameButton size={12} work={() => { m.page = 'village'; m.panel = 'army' }}>Train</GameButton></div>
    </>}</Niche>
}
const most = 999_999
function EndlessCard() {
    const m = useModel(), t = m.target, [number, setNumber] = useState(t.is === 'endless' ? t.number : 1), [strength, setStrength] = useState(t.is === 'endless' ? t.strength : 0), s = strength || Math.min(8, m.realm.level)
    const show = (n: number, s: number) => { m.target = { is: 'endless', number: n, strength: s } }
    const give = (n: number) => { const fit = Math.min(most, Math.max(1, Math.trunc(n) || 1)); setNumber(fit); if (t.is === 'endless' && t.number !== fit) show(fit, s); return fit }, step = (by: number) => { const to = Math.min(8, Math.max(1, s + by)); setStrength(to); show(number, to) }
    return <Niche title="Villages without end" class="endless">
        <div class="line"><span>Number</span><input inputMode="numeric" aria-label="Number of the village" value={number} maxLength={7} onChange={e => { e.currentTarget.value = String(give(Number(e.currentTarget.value.replace(/\D/g, '')))) }} onKeyDown={e => { if (e.key === 'Enter') e.currentTarget.blur() }} />
            <GameButton size={12} help="Another number" work={() => { const n = Math.floor(Math.random() * most) + 1; setNumber(n); show(n, s) }}>Any</GameButton></div>
        <div class="line"><span>Strength</span><div class="strength" role="group" aria-label="Strength"><RoundButton size={28} label="Less" isDisabled={s <= 1} work={() => step(-1)}><Glyph kind="minus" size={11} /></RoundButton><output>{s}</output><RoundButton size={28} label="More" isDisabled={s >= 8} work={() => step(1)}><Glyph kind="plus" size={11} /></RoundButton></div></div>
        <GameButton class="whole" work={() => show(number, s)}>Show it</GameButton>
    </Niche>
}

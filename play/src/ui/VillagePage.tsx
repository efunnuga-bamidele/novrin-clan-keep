// The village (`VillagePage.swift`): what its page puts into the slots of the frame.
import type { ComponentChildren, FunctionComponent, VNode } from 'preact'
import { useRef, useState, useLayoutEffect } from 'preact/hooks'
import { Spot, type Building } from '../core/Base.ts'
import { Duty } from '../core/Living.ts'
import { Job, Realm, Refusal } from '../core/Realm.ts'
import { div, Kind, price as cost, Rules, Troop } from '../core/Rules.ts'
import { Lane, Vehicle } from '../core/Trade.ts'
import { Goods } from '../core/Traits.ts'
import { Recipe } from '../core/World.ts'
import { AppModel, sameBase, type Hand, type Panel } from './AppModel.ts'
import { BuildShelf, forHand, type Scroll } from './Cards.tsx'
import { ActionStyle, Board, Carved, Craft, GameButton, GameDialog, Glyph, NamePlaque, PicturePlate, ResourceBar, RoundButton, WorkBar, type Token } from './GameUI.tsx'
import { BuildItem } from './Lists.ts'
import { useModel } from './observe.ts'
import type { FieldView } from './Ports.ts'
import { SmithyShelf } from './SmithyCards.tsx'
import { price, Thumb, Thumbs, time } from './Thumbs.tsx'
import { TroopShelf } from './TroopCards.tsx'

/** What the page needs of the frame and of other pages. */
export interface VillageParts {
    SteadyScroll: Scroll
    Corner: FunctionComponent<{ at: 'upper-left' | 'upper' | 'upper-right' | 'lower-left'; children?: ComponentChildren }>
    ZoomButtons: FunctionComponent<{ field: FieldView }>
    /** `LifePanel`, `LifeStrip` (with its own question whether it is needed) and `FieldCompass`. */
    life?: () => VNode; strip?: VNode; compass?: VNode
}
/** For `GameShell`. Call it in a component that reads the model. */
export function villageSlots(m: AppModel, { SteadyScroll, Corner, ZoomButtons, life, strip, compass }: VillageParts) {
    const isAsked = m.showsWelcome || m.areRaidersNear, p = m.panel, r = m.realm
    return {
        top: m.plan ? <PlanBar /> : <Stores />, actions: m.plan ? undefined : <Actions />,
        field: <>{!p && <Corner at="lower-left"><ZoomButtons field={m.field} /></Corner>}
            {!p && !isAsked && <Corner at="upper-left"><NamePlaque land="HOME" name="Birch Vale" line={m.hover ?? `Clan village · Keep level ${r.level}`} level={r.level} /></Corner>}
            {!p && !isAsked && !m.plan && strip && <Corner at="upper">{strip}</Corner>}{!p && !isAsked && compass && <Corner at="upper-right">{compass}</Corner>}
            <Questions /></>,
        panel: p === 'build' ? <BuildShelf Scroll={SteadyScroll} /> : p === 'army' ? <TroopShelf Scroll={SteadyScroll} /> : p === 'smithy' ? <SmithyShelf Scroll={SteadyScroll} /> : p === 'life' ? life?.() : undefined,
        foot: m.hand && !m.plan ? <HandBar hand={m.hand} /> : m.picked ? p ? undefined : <PickedCard /> : m.settings.showsElder && !m.plan && !p && !isAsked ? <Elder /> : undefined,
    }
}

// MARK: Stores and actions

function Stores() {
    const m = useModel(), r = m.realm
    return <><button type="button" class="store crews" disabled={m.areRaidersNear} onClick={() => m.askHire()} title={forHand(m, 'Building crews that are free. Click to hire more')} aria-label={`${r.crewsFree} of ${r.crews} building crews free. Hire more`}><ResourceBar token="crews" have={r.crewsFree} room={r.crews} colors={['#6fdccb', '#178a7d']} /></button>
        <StoreMeter name="Stone" token="stone" colors={['#e4dccb', '#9c8f78']} have={r.stone} room={r.stoneRoom} flow={r.stoneFlow} /><StoreMeter name="Honey" token="honey" colors={['#ffcf55', '#e08a12']} have={r.honey} room={r.honeyRoom} flow={r.honeyFlow} /></>
}
/** A press says what the Mac says under the mouse. */
function StoreMeter({ name, token, colors, have, room, flow }: { name: string; token: Token; colors: readonly [string, string]; have: number; room: number; flow: number }) {
    const m = useModel(), words = `${name}: ${flow} a minute${have >= room ? '. The stores are full' : ''}`
    return <button type="button" class="store" title={words} aria-label={`${name}: ${have} of ${room}, ${flow} a minute`} onClick={() => m.say(words)}><ResourceBar token={token} have={have} room={room} colors={colors} flow={flow} /></button>
}
function Actions() {
    const m = useModel(), r = m.realm
    const list = (title: string, token: Token, help: string, panel: Panel, count?: string) => <ActionStyle token={token} title={title} help={forHand(m, help)} isOn={m.panel === panel} {...(count ? { count, label: `${title} ${count}` } : {})} work={() => { m.panel = m.panel === panel ? undefined : panel }} />
    return <>{list('Build', 'build', 'New buildings and walls (B)', 'build')}{list('Troops', 'troops', 'Train troops and helps (T)', 'army', `${r.army.room}/${r.troopRoom}`)}{r.levelOf('smithy') > 0 && list('Smithy', 'smithy', 'Make troops better (S)', 'smithy')}
        <ActionStyle token="land" title="Land" label="More land" help={forHand(m, 'Buy more land to build on (N)')} isDisabled={m.areRaidersNear} work={() => m.askLand()} /><ActionStyle token="plan" title="Plan" help={forHand(m, 'Try another layout (L)')} isDisabled={m.areRaidersNear} work={() => m.startPlan()} /><Defence /></>
}
function Defence() {
    const m = useModel(), [isOpen, setOpen] = useState(false), place = useRef<HTMLDivElement>(null)
    // At once, not after the next picture: the keys must be let go in the moment the page goes
    useLayoutEffect(() => {
        if (!isOpen) return
        const away = (e: Event) => { if (!place.current!.contains(e.target as Node)) setOpen(false) }, key = (e: KeyboardEvent) => { if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); setOpen(false); place.current!.querySelector('button')!.focus() } }
        addEventListener('pointerdown', away, true); addEventListener('keydown', key, true); place.current!.querySelector<HTMLElement>('.choice')!.focus()
        return () => { removeEventListener('pointerdown', away, true); removeEventListener('keydown', key, true) }
    }, [isOpen])
    const one = (title: string, work: () => void) => <GameButton class="choice" work={() => { setOpen(false); work() }}>{title}</GameButton>
    return <div class="defence" ref={place}><ActionStyle token="defence" title="Defence" help="Test how well your village holds" work={() => setOpen(!isOpen)} />
        {isOpen && <Board class="defence-menu"><span>Test how well your village holds</span>{one('Practice with your own troops', () => m.practise())}{one('Call raiders now', () => m.meetRaiders())}</Board>}</div>
}
function PlanBar() {
    const m = useModel(), p = m.plan
    if (!p) return null
    const tool = (title: string, help: string, isOn: boolean | undefined, work: () => void, isDisabled = false) => <GameButton size={12} rank={isOn ? 'primary' : 'secondary'} isPressed={isOn} help={forHand(m, help)} isDisabled={isDisabled} work={work}>{title}</GameButton>
    return <Carved corner={16} isGilded class="plan-bar"><p><strong class="inked">Planning</strong><span>Nothing changes until you use the plan.</span></p>
        <div class="tools">{tool('Move', 'Drag buildings', !p.isWalls, () => m.planWalls(false))}{tool(`Walls, ${p.inHand} in hand`, forHand(m, 'Draw walls, or click walls to take them up'), p.isWalls, () => m.planWalls(true))}{tool('Take up all walls', 'All walls into your hand (K)', undefined, () => m.planTakeAllWalls(), p.base.walls.size === 0)}</div>
        <div class="steps"><RoundButton size={26} label="Undo" help={forHand(m, 'One step back (⌘Z)')} isDisabled={p.undo.length === 0} work={() => m.planUndo()}><Glyph kind="left" size={12} /></RoundButton><RoundButton size={26} label="Redo" help={forHand(m, 'One step forth (⇧⌘Z)')} isDisabled={p.redo.length === 0} work={() => m.planRedo()}><Glyph kind="right" size={12} /></RoundButton></div>
        <div class="ends"><GameButton rank="danger" size={12} work={() => m.endPlan(false)}>Cancel</GameButton><GameButton rank="primary" size={12} isDisabled={sameBase(p.base, p.start)} work={() => m.endPlan(true)}>Use this plan</GameButton></div>
        <em>{p.isWalls ? forHand(m, 'Draw walls, or click walls to take them up') : 'Drag buildings'}</em></Carved>
}

// MARK: Over the field

function HandBar({ hand: h }: { hand: Hand }) {
    const m = useModel(), r = m.realm, k = h.is === 'placing' ? h.kind : undefined, isWall = k !== undefined && Kind.isWall(k), isDrawn = h.is === 'laying' || isWall, item: BuildItem | undefined = h.is === 'laying' ? { is: 'ground', ground: h.ground } : undefined
    return <Board class="hand-bar">
        {k ? <><Thumb image={Thumbs.building(k, isWall ? r.base.wallLevel : 1)} width={44} height={40} /><div class="what"><strong class="inked">{isWall ? `${k === 'wall' ? 'Walls' : 'Fences'}: ${r.base.count(k)}` : Kind.name(k)}</strong>{price(r.price(k), r, false)}</div></>
            : item ? <><Thumb image={Thumbs.item(item, r)} width={52} height={36} /><div class="what"><strong class="inked">{BuildItem.name(item)}</strong><span>{forHand(m, 'Hold the button and draw')}</span></div></> : <div class="what"><strong class="inked">Choose the new place</strong></div>}
        <div class="choices">
            {k && !isWall && !Kind.isSingle(k) && <button type="button" class="several" role="checkbox" aria-checked={m.placesMany} title={forHand(m, 'Keep it in hand after each one. Or hold ⇧ while you click')} onClick={() => { m.placesMany = !m.placesMany; if (m.isTouch && m.placesMany) m.say('It stays in your hand after each one.') }}><Glyph kind={m.placesMany ? 'squareCheck' : 'square'} size={20} />Place several</button>}
            {!isDrawn && <span class={m.isTouch ? undefined : 'by-hand'}><GameButton rank="primary" work={() => { m.field.onKey?.({ is: 'enter' }) }}>Put here</GameButton></span>}
            <GameButton rank={isDrawn ? 'primary' : 'secondary'} work={() => m.letGo()}>{isDrawn ? 'Done' : 'Put away'}</GameButton></div>
    </Board>
}
function Elder() {
    const m = useModel(), a = m.realm.advice
    return <div role="group" aria-label="The Elder’s advice"><Board class="elder"><Glyph kind="bulb" size={20} /><p>{a.text}</p>{a.what.is !== 'wait' && <GameButton rank="primary" help={forHand(m, 'Show me (E)')} label="Show me" work={() => m.follow(a.what)}>Show me</GameButton>}</Board></div>
}
/** Which of two villages it shall be. Settings show it after an import, the village at the start. */
export function CarryQuestion() {
    const m = useModel(), q = m.question, stay = () => m.letGo()
    if (q?.is !== 'import' && q?.is !== 'newer') return null
    const isNewer = q.is === 'newer'
    return <GameDialog key="carry" title={isNewer ? 'You have two villages' : 'Import this village?'} text={q.text} width={520} token="village" escape={stay}>
        <GameButton size={14} work={stay}>{isNewer ? 'Keep this one' : 'Cancel'}</GameButton><GameButton size={14} rank="primary" work={() => void m.takeImported()}>{isNewer ? 'Take the newer one' : 'Import it'}</GameButton></GameDialog>
}
function Questions() {
    const m = useModel(), r = m.realm, q = m.question, drop = () => { m.question = undefined }
    const no = (title: string, work = drop) => <GameButton size={14} work={work}>{title}</GameButton>, yes = (title: string, work: () => void, rank: 'primary' | 'danger' = 'primary') => <GameButton size={14} rank={rank} work={work}>{title}</GameButton>
    if (q?.is === 'newer') return <CarryQuestion />
    if (q?.is === 'dropPlan') return <GameDialog key="drop" title="Drop this plan?" text="Your village stays as it is now." width={380} escape={drop}>{no('Keep planning')}{yes('Drop it', () => m.endPlan(false, true), 'danger')}</GameDialog>
    if (q?.is === 'sell') {
        const b = r.base.building(q.id)
        return b ? <GameDialog key="sell" title={`Sell this ${Kind.name(b.kind)}?`} text={`Level ${b.level}. You get back half of its plain price: ${AppModel.purseWords(Realm.worth(b))}. To have it again you would have to build and raise it anew.`} width={440} escape={drop}>{no('Keep it')}{yes('Sell it', () => m.sell(b.id), 'danger')}</GameDialog> : null
    }
    if (q?.is === 'land') {
        const now = r.base.land.high - r.base.land.low, why = r.whyNotEnlarge, p = r.landPrice
        return <GameDialog key="land" title="More land" text={p ? `Your land is ${now} by ${now} squares. The next strip makes it ${now + 4} by ${now + 4}, and costs ${p.stone.toLocaleString('en')} stone and ${p.honey.toLocaleString('en')} honey. Everything stays where it is.${why ? `\n\n${Refusal.text(why)}` : ''}` : `Your land is ${now} by ${now} squares. That is all there is.`} width={480} token="land" escape={drop}>{no(why ? 'Close' : 'Not now')}{!why && yes('Buy the land', () => m.buyLand())}</GameDialog>
    }
    if (q?.is === 'hire') {
        const why = r.whyNotHire, p = r.crewPrice, next = Realm.skills[r.skill + 1], skill = `Your crews are ${Realm.skillNames[r.skill]!.toLowerCase()}${r.skill > 0 ? ` and need ${8 * r.skill}% less time.` : '.'}${next === undefined ? '' : ` After ${next - r.worksDone} more finished works they will be quicker.`}`
        return <GameDialog key="hire" title="Building crews" text={`${p ? `You have ${r.crews} crews. Each one raises a building while the others raise theirs. The next one costs ${p.stone.toLocaleString('en')} stone and ${p.honey.toLocaleString('en')} honey.` : `You have ${r.crews} crews, all there are.`}\n\n${skill}${p && why ? `\n\n${Refusal.text(why)}` : ''}`} token="crews" escape={drop}>{no(why ? 'Close' : 'Not now')}{!why && yes('Hire a crew', () => m.hire())}</GameDialog>
    }
    if (m.showsWelcome) { const look = () => { m.hidesWelcome = true }; return <GameDialog key="welcome" title="Welcome to the Fells" text="You lead a small clan. Cut stone, gather honey, build round your Keep, and raid thirty villages between the reed shore and the snow. Nobody gets hurt: whoever is beaten runs home, and a raided village stands again at once." width={540} token="village" escape={look}>{no('Look round first', look)}{yes('Play the short lesson', () => m.startLesson(1))}</GameDialog> }
    if (m.areRaidersNear) { const away = () => m.sendRaidersAway(); return <GameDialog key="raiders" title="Raiders are at the border" text="Your village defends itself; you watch. If the Keep holds, the clan gets a gift. If it falls, they take at most a tenth of your stores. Buildings stand again at once." token="defence" escape={away}>{no('Send them away', away)}{yes('Let them come', () => m.meetRaiders())}</GameDialog> }
    return null
}

// MARK: What was picked

const living: readonly Kind[] = ['house', 'townhall', 'hospital', 'school', 'well', 'park']
/** Its state, and what can be done with it. */
function PickedCard() {
    const m = useModel(), b = m.pickedBuilding, p = m.picked
    return b ? <BuildingCard b={b} /> : p?.is === 'wall' ? <WallCard isLive={m.realm.base.live.has(Spot.key(p.at))} /> : null
}
function BuildingCard({ b }: { b: Building }) {
    const m = useModel(), r = m.realm, k = b.kind, why = r.whyNotRaise(b.id), isTop = why?.is === 'top', job = r.job(b.id)
    return <Board corner={20} class="picked"><PicturePlate stuff={Craft.ofKind(k)}><Thumb image={Thumbs.building(k, b.level)} width="100%" height="100%" /></PicturePlate>
        <div class="about"><h2 class="inked">{Kind.name(k)}, level {b.level}</h2><p>{Kind.about(k)}</p><p class="facts">{facts(b, isTop ? undefined : b.level + 1, r)}</p></div>
        <div class="raise">{job ? <><WorkBar part={Job.part(job)} /><strong>Ready in {time(Math.max(1, Math.ceil(job.left)))}</strong></> : isTop ? <span>As high as it goes</span> : <>{price(Kind.price(k, b.level + 1), r, m.settings.hasTimes)}
            <GameButton rank="primary" size={14} help={forHand(m, 'Raise it (R)')} isDisabled={why !== undefined} work={() => m.raise(b.id)}>Raise to level {b.level + 1}</GameButton>{why && <em>{Refusal.text(why)}</em>}</>}</div>
        <div class="choices">{(k === 'green' || k === 'drill' || k === 'hut') && <GameButton work={() => { m.panel = 'army' }}>Troops</GameButton>}{(Lane.of(k) || k === 'market') && <GameButton work={() => { m.page = 'trade' }}>Trade</GameButton>}
            {living.includes(k) && <GameButton work={() => { m.panel = 'life' }}>Village life</GameButton>}{k === 'smithy' && <GameButton work={() => { m.panel = 'smithy' }}>Make troops better</GameButton>}
            <GameButton help={forHand(m, 'Another place (M)')} work={() => m.startMoving(b.id)}>Move</GameButton>{k !== 'keep' && <GameButton rank="danger" help={forHand(m, `Sell it for ${AppModel.purseWords(Realm.worth(b))} (Delete)`)} work={() => m.askSell(b.id)}>Sell</GameButton>}</div></Board>
}
function facts(b: Building, next: number | undefined, r: Realm): string {
    const k = b.kind, n = (v: number) => v.toLocaleString('en'), to = (f: (level: number) => number) => next !== undefined && f(next) !== f(b.level) ? `${n(f(b.level))} → ${n(f(next))}` : n(f(b.level)), h = `Strength ${to(l => Kind.health(k, l))}`
    if (Kind.isWorld(k) && !Kind.isDefence(k)) {
        const hands = Duty.places(k, b.level)
        return now() + (hands > 0 ? `Work for ${to(l => Duty.places(k, l))}. ` : '') + h
    }
    switch (k) {
        case 'quarry': return `Brings ${to(Kind.brings)} stone a minute. ${h}`
        case 'hive': return `Brings ${to(Kind.brings)} honey a minute. ${h}`
        case 'keep': return `Holds ${to(l => Kind.holds('keep', l))} of each. ${h}`
        case 'stoneyard': case 'cellar': return `Holds ${to(l => Kind.holds(k, l))} more. ${h}`
        case 'green': return `Room for ${to(Kind.room)} troops. ${h}`
        case 'hut': return `Room for ${to(Kind.helpRoom)} helps. ${h}`
        case 'drill': { const t = Troop.allCases.find(t => Troop.yard(t) === next); return t ? `Next: ${Troop.name(t)}. ${Troop.strong(t)}` : h }
        case 'smithy': return `Makes troops better up to rank ${to(l => Math.min(Rules.top, l + 1))}. ${h}`
        default: return `${k === 'sunglass' ? 'Harm a second, at first' : 'Harm a second'} ${to(l => Kind.harm(k, l))}. ${h}`
    }
    function now(): string {
        const w = r.work(b)
        switch (w.is) {
            case 'makes': return `Makes ${w.n} ${Goods.name(w.goods).toLowerCase()} a minute. `
            case 'lacks': return `Waits for ${Goods.name(w.goods).toLowerCase()}. ${Recipe.from(w.goods)} `
            case 'full': return `The stores are full of ${Goods.name(w.goods).toLowerCase()}. `
            case 'serves': return `Enough for ${to(l => Duty.serves(k, l))} people. `
            case 'power': return `Gives ${to(l => Duty.power(k, l))} power. `
            case 'noCoal': return 'Waits for coal. '
            case 'homes': return `${to(l => Duty.homes('house', l))} people live here. `
            case 'cut': return `${Lane.missing(w.way)} `
            case 'ready': return `${Vehicle.name(Vehicle.of(k, b.level)!)}s on the way: ${r.routes.filter(o => o.from === b.id).length} of ${r.vehicles(b.id)}. `
            case 'none': return k === 'warehouse' ? `Room for ${to(l => Kind.holdsGoods('warehouse', l))} more of each of the goods. ` : k === 'firehouse' ? `Raiders take ${8 * b.level}% less. ` : k === 'townhall' ? `Keeps ${to(l => 1 + div(l, 2))} laws. ` : ''
        }
    }
}
function WallCard({ isLive }: { isLive: boolean }) {
    const m = useModel(), r = m.realm, kind: Kind = isLive ? 'fence' : 'wall', why = r.whyNotRaiseWalls, one = Kind.price(kind, 1)
    return <Board corner={20} class="picked wall"><PicturePlate stuff="stone"><Thumb image={Thumbs.building(kind, r.base.wallLevel)} width="100%" height="100%" /></PicturePlate>
        <div class="about"><h2 class="inked">{Kind.name(kind)}, level {r.base.wallLevel}</h2><p>{r.base.walls.size} pieces. All have the same level.</p>{why ? <em>{Refusal.text(why)}</em> : price(r.wallPrice, r)}</div>
        <div class="choices"><GameButton rank="primary" isDisabled={why !== undefined} work={() => m.raiseWalls()}>Raise all walls</GameButton><GameButton work={() => m.choose(kind)}>Set more</GameButton><GameButton rank="danger" work={() => m.takeWall()}>{`Sell this one for ${AppModel.purseWords(cost(one.stone, one.honey))}`}</GameButton></div></Board>
}

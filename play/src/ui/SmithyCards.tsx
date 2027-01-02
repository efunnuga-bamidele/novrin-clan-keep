// The list of the Smithy (`SmithyCards.swift`).
import { Job, Refusal, type Realm } from '../core/Realm.ts'
import { Kind, Rules, Troop, type Price } from '../core/Rules.ts'
import { CardGroup, DetailLine, GameCard, type Scroll } from './Cards.tsx'
import { Craft, GamePanel, TokenArt, WorkBar } from './GameUI.tsx'
import { TroopRows } from './Lists.ts'
import { useModel } from './observe.ts'
import { price as priceLine, Thumbs, time } from './Thumbs.tsx'
import { Opens } from './TroopCards.tsx'

/** What a card of the Smithy says about the next rank. */
export type RankState = { is: 'ready' | 'short' | 'busy' | 'atWork' | 'finished' } | { is: 'small'; n: number } | { is: 'locked'; opens: string }
export const RankState = {
    of(t: Troop, r: Realm): RankState {
        if (r.troopJob?.troop === t) return { is: 'atWork' }
        const opens = Opens.troop(t, r), why = r.whyNotRaiseTroop(t)
        if (opens) return { is: 'locked', opens }
        if (!why) return { is: 'ready' }
        return why.is === 'top' ? { is: 'finished' } : why.is === 'forge' ? { is: 'small', n: why.n } : why.is === 'smithy' ? { is: 'busy' } : { is: 'short' }
    },
    /** Undefined where the price stands. */
    tag: (s: RankState): string | undefined => s.is === 'finished' ? 'Highest rank' : s.is === 'small' ? `${Kind.name('smithy')} level ${s.n}` : s.is === 'locked' ? s.opens : undefined,
}
const left = (j: Job): string => time(Math.max(1, Math.ceil(j.left)))
/** From the rank now to the next, in words. */
function gain(t: Troop, r: Realm): string {
    const n = r.ranks[Troop.number(t)]!, what = Troop.heals(t) ? 'heals' : t === 'ram' ? 'one blow' : 'harm', end = t === 'ram' ? '.' : ' a second.', h = (k: number) => Troop.health(t, k), d = (k: number) => Troop.harm(t, k)
    return n < Rules.top ? `Rank ${n} → ${n + 1}: strength ${h(n)} → ${h(n + 1)}, ${what} ${d(n)} → ${d(n + 1)}${end}` : `Rank ${n}: strength ${h(n)}, ${what} ${d(n)}${end}`
}
/** All troops and their next rank at once. */
export function SmithyShelf({ Scroll }: { Scroll: Scroll }) {
    const m = useModel(), r = m.realm, row = m.rowIn('smithy'), t = row === undefined ? undefined : TroopRows.all[row], why = t && r.troopJob?.troop !== t ? r.whyNotRaiseTroop(t) : undefined
    const group = (k: Kind) => <CardGroup key={k} name={Kind.name(k)} count={TroopRows.of(k).length}>{TroopRows.of(k).map(t => <RankCard key={t} troop={t} />)}</CardGroup>
    const rest = TroopRows.columns - TroopRows.second.reduce((n, k) => n + TroopRows.of(k).length, 0)
    return <GamePanel title="Smithy" class="shelf" close={() => { m.panel = undefined }}>
        <Scroll name="Troops">
            <div class="row">{TroopRows.first.map(group)}</div>
            <div class="row">{TroopRows.second.map(group)}<section class="group anvil-group" style={{ '--n': rest } as Record<string, number>}><h3>Smithy level {r.levelOf('smithy')}</h3><Anvil /></section></div>
        </Scroll>
        <DetailLine name={t && Troop.name(t)} text={t ? gain(t, r) : `${m.isTouch ? 'Tap' : 'Click'} a card to make that troop better. The heart marks strength, the bolt harm.`} warning={why && Refusal.text(why)} />
    </GamePanel>
}
const signs = { heart: 'M10 18C-4 8 4-1 10 5 16-1 24 8 10 18Z', cross: 'M7 2h6v5h5v6h-5v5H7v-5H2V7h5Z', hammer: 'M2 3h12l4 4-3 2-2-2h-1v11H8V8H2Z', bolt: 'M12 0 3 11h6L7 20 17 8h-6Z' }
const Value = ({ sign, children }: { sign: keyof typeof signs; children: string }) => <span class="takes"><svg viewBox="0 0 20 20" aria-hidden="true"><path d={signs[sign]} /></svg>{children}</span>
function RankCard({ troop: t }: { troop: Troop }) {
    const m = useModel(), r = m.realm, state = RankState.of(t, r), tag = RankState.tag(state), n = r.ranks[Troop.number(t)]!, isTop = n >= Rules.top, p = Troop.rankPrice(n + 1), isLocked = state.is === 'locked', job = state.is === 'atWork' ? r.troopJob?.job : undefined
    const more = (f: (t: Troop, rank: number) => number) => isTop ? String(f(t, n)) : `+${f(t, n + 1) - f(t, n)}`
    return <GameCard image={Thumbs.troop(t)} stuff={Craft.ofTroop(t)} zoom={1.5} name={Troop.name(t)} label={`${Troop.name(t)}. ${gain(t, r)} ${words(t, state, p, r, m.settings.hasTimes)}`} help={gain(t, r)} list="smithy" row={TroopRows.all.indexOf(t)}
        badge={isLocked ? undefined : isTop ? String(n) : `${n} → ${n + 1}`} isReady={state.is === 'ready' || state.is === 'atWork'} isLocked={isLocked} isQuiet={tag !== undefined && !isLocked} work={() => m.raiseTroop(t)}>
        {!isLocked && <span class="costs"><Value sign="heart">{more(Troop.health)}</Value><Value sign={Troop.heals(t) ? 'cross' : t === 'ram' ? 'hammer' : 'bolt'}>{more((t, n) => Troop.harm(t, n))}</Value></span>}
        {tag ? <span class="tag locks">{tag}</span> : job ? <span class="at-work">{left(job)}<WorkBar part={Job.part(job)} /></span> : priceLine(p, r, m.settings.hasTimes, 11.5)}
    </GameCard>
}
function words(t: Troop, s: RankState, p: Price, r: Realm, hasTimes: boolean): string {
    if (s.is === 'atWork') return 'At work now.'
    const why = r.whyNotRaiseTroop(t)
    return (RankState.tag(s) === undefined ? `${p.honey} honey${hasTimes ? `, ${p.time} seconds` : ''}. ` : '') + (why ? Refusal.text(why) : `Make ${Troop.name(t)} better`)
}
/** What the Smithy does now, and how far it can go. */
function Anvil() {
    const r = useModel().realm, j = r.troopJob
    return <div class="anvil"><TokenArt token="smithy" size={76} /><div>{j ? <><strong>{Troop.name(j.troop)} to rank {r.ranks[Troop.number(j.troop)]! + 1}</strong><span class="at-work">{left(j.job)}<WorkBar part={Job.part(j.job)} /></span><p>One troop at a time.</p></>
        : <><strong>The anvil is free</strong><p>{r.topRank < Rules.top ? `It makes troops better up to rank ${r.topRank}. A higher Smithy goes further.` : `It makes troops better up to rank ${Rules.top}, the highest.`}</p></>}</div></div>
}

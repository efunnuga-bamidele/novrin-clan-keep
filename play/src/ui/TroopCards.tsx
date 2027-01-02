// The list of troops and helps (`TroopCards.swift`).
import { useEffect, useRef } from 'preact/hooks'
import { Refusal, type Realm } from '../core/Realm.ts'
import { Help, Kind, Troop } from '../core/Rules.ts'
import { CardGroup, DetailLine, forHand, GameCard, type Scroll } from './Cards.tsx'
import { Craft, GameButton, GamePanel, Glyph, ResourceBar, RoundButton } from './GameUI.tsx'
import { TroopRows } from './Lists.ts'
import { useModel } from './observe.ts'
import { GoodsLine, Thumbs } from './Thumbs.tsx'

/** What a locked card says: the building that brings it, and its level. Undefined when it is open. */
export const Opens = {
    troop: (t: Troop, r: Realm): string | undefined => r.knows(t) ? undefined : `${Kind.name(Troop.school(t))} level ${Troop.yard(t)}`,
    help: (r: Realm): string | undefined => r.helpRoom > 0 ? undefined : `${Kind.name('hut')} level 1`,
}
/** A troop or a help, as its card shows it. */
function itemAt(n: number, r: Realm) {
    const troop: Troop | undefined = TroopRows.all[n]
    if (troop) {
        const k = r.ranks[Troop.number(troop)]!, why = r.whyNotTrain(troop)
        return { troop, x: troop, name: Troop.name(troop), count: r.army.get(troop), price: Troop.price(troop), room: Troop.room(troop), rank: k, opens: Opens.troop(troop, r), why: why && Refusal.text(why), about: `${Troop.strong(troop)} Weak: ${Troop.weak(troop)}`,
            facts: `Goes for: ${Troop.goesFor(troop)}. Strength ${Troop.health(troop, k)}, ${Troop.heals(troop) ? 'heals' : troop === 'ram' ? 'one blow of' : 'harm'} ${Troop.harm(troop, k)}${troop === 'ram' ? '' : ' a second'}.` }
    }
    const help = Help.allCases[n - TroopRows.all.length]!, why = r.whyNotTrain(help)
    return { troop: undefined, x: help, name: Help.name(help), count: r.army.get(help), price: Help.price(help), room: 1, rank: undefined, opens: Opens.help(r), why: why && Refusal.text(why), about: Help.about(help), facts: Help.about(help) }
}
/** All troops and helps at once. */
export function TroopShelf({ Scroll }: { Scroll: Scroll }) {
    const m = useModel(), r = m.realm, row = m.rowIn('army'), i = row === undefined ? undefined : itemAt(row, r)
    const school = (k: Kind) => <CardGroup key={k} name={Kind.name(k)} count={TroopRows.of(k).length}>{TroopRows.of(k).map(t => <TroopCard key={t} n={TroopRows.all.indexOf(t)} />)}</CardGroup>
    const left = TroopRows.columns - TroopRows.second.reduce((n, k) => n + TroopRows.of(k).length, 0) - Help.allCases.length
    return <GamePanel title="Troops" class="shelf" close={() => { m.panel = undefined }}>
        <div class="strip"><div class="room" title="Room in your Muster Greens"><ResourceBar token="troops" have={r.army.room} room={r.troopRoom} colors={['#6fdccb', '#178a7d']} label="Army room" /></div>
            {r.raid && <em>{Refusal.text({ is: 'busy' })}</em>}
            <GameButton size={12} help={forHand(m, 'Train it again (A)')} isDisabled={r.last.isEmpty || r.raid !== undefined} work={() => m.trainAgain()}>Same army as last time</GameButton></div>
        <Scroll name="Troops and helps">
            <div class="row">{TroopRows.first.map(school)}</div>
            <div class="row">{TroopRows.second.map(school)}
                <CardGroup name={r.helpRoom > 0 ? `Helps: ${r.army.helpRoom} of ${r.helpRoom}` : 'Helps'} count={Help.allCases.length}>{Help.allCases.map((h, n) => <TroopCard key={h} n={TroopRows.all.length + n} />)}</CardGroup>
                {left > 0 && <span class="filler" style={{ '--n': left } as Record<string, number>} />}</div>
        </Scroll>
        <DetailLine name={i?.name} text={i ? i.troop ? `${i.about} ${i.facts}` : i.about : `${m.isTouch ? 'Tap' : 'Click'} a card to train. The number in its corner is its rank, the person marks the room it takes.`} warning={i?.why} />
    </GamePanel>
}
function TroopCard({ n }: { n: number }) {
    const m = useModel(), r = m.realm, i = itemAt(n, r), isOpen = i.opens === undefined, train = () => m.train(i.x)
    return <GameCard image={i.troop ? Thumbs.troop(i.troop) : Thumbs.help(i.x as Help)} stuff={i.troop ? Craft.ofTroop(i.troop) : 'honey'} zoom={i.troop ? 1.5 : 1.16} name={i.name} help={i.facts} list="army" row={n}
        label={`${i.name}, ${i.count} in the army${i.rank === undefined ? '' : `, rank ${i.rank}`}. ${i.opens ? `Needs ${i.opens}` : `${i.price} honey, room ${i.room}`}. ${isOpen ? i.why ?? i.about : i.about}`}
        badge={isOpen && i.rank !== undefined ? String(i.rank) : undefined} isReady={isOpen && !i.why} isLocked={!isOpen} work={train}
        over={isOpen && <div class="stepper"><Repeated label={`Send ${i.name} home for the full price`} isOn={i.count > 0 && !r.raid} glyph="minus" work={() => m.dismiss(i.x)} /><span class={i.count > 0 ? undefined : 'zero'} aria-hidden="true">{i.count}</span><Repeated label={`Train ${i.name}`} isOn={!i.why} glyph="plus" work={train} /></div>}>
        {i.opens ? <span class="tag locks">{i.opens}</span> : <><span class="costs"><GoodsLine honey={i.price} isShort={{ honey: r.honey < i.price }} size={12} /><span class="takes"><svg viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="5.500" r="4.500" /><path d="M1 20a9 8.500 0 0 1 18 0Z" /></svg>{i.room}</span></span><span class="stepper-place" /></>}
    </GameCard>
}
/** Goes on as long as it is held. */
function Repeated({ label, isOn, glyph, work }: { label: string; isOn: boolean; glyph: 'plus' | 'minus'; work: () => void }) {
    const timer = useRef<ReturnType<typeof setTimeout>>(undefined), now = useRef({ isOn, work }), isHeld = useRef(false)
    now.current = { isOn, work }
    const end = () => clearTimeout(timer.current), again = () => { if (!now.current.isOn) return; isHeld.current = true; now.current.work(); timer.current = setTimeout(again, 110) }
    useEffect(() => end, [])
    return <span class="held" onPointerDown={e => { if (e.button !== 0) return; isHeld.current = false; end(); timer.current = setTimeout(again, 450) }} onPointerUp={end} onPointerLeave={end} onPointerCancel={end}>
        <RoundButton size={24} label={label} isDisabled={!isOn} work={() => { if (!isHeld.current) work(); isHeld.current = false }}><Glyph kind={glyph} size={11} /></RoundButton></span>
}

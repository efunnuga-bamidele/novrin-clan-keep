// The cards of the lists and the build list (`Cards.swift`). Sizes and shapes are in `village.css`.
import type { ComponentChildren, CSSProperties, FunctionComponent } from 'preact'
import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks'
import { Refusal, type Realm } from '../core/Realm.ts'
import { Kind } from '../core/Rules.ts'
import { Goods } from '../core/Traits.ts'
import type { AppModel, Panel } from './AppModel.ts'
import { Carved, Craft, GamePanel, Glyph, type Stuff } from './GameUI.tsx'
import { buildGroups, BuildItem } from './Lists.ts'
import { useModel } from './observe.ts'
import { price, Thumb, Thumbs, type Wish } from './Thumbs.tsx'
import './village.css'

/** `SteadyScroll` of the frame. */
export type Scroll = FunctionComponent<{ name: string; class?: string; children?: ComponentChildren }>
/** The Mac's words for mouse and keys: for whoever uses a finger, and with the keys of Windows. */
export const forHand = (m: AppModel, text: string): string => m.isTouch ? text.replace(/ \((?:[A-Z]|⇧?⌘Z|Delete)\)/g, '').replace(/ Or hold ⇧ while you click/, '').replace(/hold the button/gi, w => w.startsWith('H') ? 'Hold your finger down' : 'hold your finger down').replace(/\bClick/g, 'Tap').replace(/\bclick/g, 'tap') : text.replace('⇧⌘', 'Ctrl+Shift+').replace('⌘', 'Ctrl+').replace('⇧', 'Shift')

interface Card {
    image: Wish; stuff: Stuff; name: string; /** All of it, for those who listen. */ label: string; help: string
    list: Panel; row: number; work: () => void; badge?: string | undefined
    isReady?: boolean; isLocked?: boolean; isQuiet?: boolean; zoom?: number
    /** Words on dark below the picture. */ children?: ComponentChildren
    /** Lies over the lower edge: buttons cannot stand in a button. */ over?: ComponentChildren
}
/** A timber card. The mouse marks it by pointing, a finger by the small "i"; the line at the foot of the list then says what it is good for. */
export function GameCard(c: Card) {
    const m = useModel(), isChosen = m.rowIn(c.list) === c.row, place = useRef<HTMLDivElement>(null), mark = () => m.pointAt(c.row, c.list)
    // Arrow keys may lead to a card that is not seen
    useLayoutEffect(() => { if (isChosen && !m.isTouch) place.current!.scrollIntoView({ block: 'nearest' }) }, [isChosen])
    return <div ref={place} class={`cell${isChosen ? ' chosen' : ''}`} onPointerEnter={e => { if (e.pointerType === 'mouse') mark() }}>
        <button type="button" class={`card${c.isQuiet ? ' quiet' : ''}${c.isLocked ? ' locked' : ''}`} aria-label={c.label} title={c.help} onClick={() => { mark(); c.work() }}>
            <Carved stuff={c.isLocked ? 'dark' : 'timber'} corner={14} isGilded={c.isReady ?? true} class="card-frame">
                <span class={`card-picture ${c.isLocked ? 'slate' : c.stuff}`} style={{ '--zoom': c.zoom ?? 1.16 } as CSSProperties}><Thumb image={c.image} width="100%" height="100%" />{c.isLocked && <span class="card-lock"><Glyph kind="lock" size={24} /></span>}</span>
                <span class="card-words"><strong>{c.name}</strong>{c.children}</span>
            </Carved>
        </button>
        {c.badge !== undefined && <span class="badge" aria-hidden="true">{c.badge}</span>}
        <button type="button" class="card-about" tabIndex={-1} aria-label={`About ${c.name}`} onClick={mark}><span>i</span></button>
        {c.over}
    </div>
}
/** A group of cards below its name, with a gold line after it. `count` is its share of a row of ten. */
export const CardGroup = ({ name, count, children }: { name: string; count: number; children?: ComponentChildren }) =>
    <section class="group" aria-label={name} style={{ '--n': count } as CSSProperties}><h3>{name}</h3><div class="cards">{children}</div></section>
/** The line at the foot of a list: what the marked card is good for. On a phone two lines of it, and the rest behind its own "i". */
export const DetailLine = ({ name, text, warning }: { name?: string | undefined; text: string; warning?: string | undefined }) => {
    const [isWhole, show] = useState(false)
    useEffect(() => show(false), [name])
    return <div class={`detail${name ? '' : ' none'}${isWhole ? ' whole-text' : ''}`} aria-hidden="true"><p>{name && <strong>{name} </strong>}{name && warning && <em>{warning} </em>}<span>{text}</span></p>
        <button type="button" class="detail-more" tabIndex={-1} aria-label={isWhole ? 'Less' : 'All of it'} onClick={() => show(!isWhole)}><span>i</span></button></div>
}

// MARK: Build

/** What a card of the build list says below its name. */
export type BuildState = 'ready' | 'short' | 'built' | 'full'
export const BuildState = {
    of(k: Kind, r: Realm): BuildState { const w = r.whyNotBuild(k)?.is; return w === undefined ? 'ready' : w === 'count' ? 'built' : w === 'full' || w === 'army' ? 'full' : 'short' },
    /** Undefined where the price stands. */
    tag: (s: BuildState): string | undefined => s === 'built' ? 'Built' : s === 'full' ? 'Full' : undefined,
    /** What the Keep provides for, and what one beyond that costs. */
    words(k: Kind, r: Realm): string {
        const extra = r.extra(k), most = Kind.isWorld(k) ? r.base.count(k) + 1 - extra : Kind.count(k, r.level), about = Kind.about(k)
        if (extra === 0 || (Kind.isSingle(k) && r.base.count(k) > 0)) return about
        if (Kind.isWorld(k)) return `There is a good place for ${most}. This one costs ${50 * extra}% more. ${about}`
        return `${most === 0 ? 'Your Keep does not provide for this yet' : `Your Keep provides for ${most}`}, so this one costs ${50 * extra}% more. ${about}`
    },
}
/** The buildings of one tab at once. */
export function BuildShelf({ Scroll }: { Scroll: Scroll }) {
    const m = useModel(), r = m.realm, group = buildGroups[m.buildTab]!, row = m.rowIn('build'), i = row === undefined ? undefined : m.buildItems[row], why = i && BuildItem.refusal(i, r)
    return <GamePanel title="Build" class="shelf" close={() => { m.panel = undefined }}>
        <div class="tabs" role="group" aria-label="Lists">{buildGroups.map((g, n) => <button key={g.name} type="button" aria-pressed={n === m.buildTab} onClick={() => m.openTab(n)}><span>{g.name}</span></button>)}</div>
        <Scroll key={m.buildTab} name={group.name}><div class="cards build">{m.buildItems.map((i, n) => i.is === 'ground' ? <GroundCard key={n} item={i} n={n} /> : <KindCard key={i.kind} kind={i.kind} n={n} />)}</div></Scroll>
        <DetailLine name={i && BuildItem.name(i)} text={i ? i.is === 'kind' ? BuildState.words(i.kind, r) : BuildItem.about(i) : m.isTouch ? 'Choose something, then tap where it shall stand. The “i” tells what it is good for.' : 'Choose something, then click where it shall stand. Tab leads to the next list.'} warning={why && Refusal.text(why)} />
    </GamePanel>
}
function GroundCard({ item, n }: { item: BuildItem; n: number }) {
    const m = useModel(), name = BuildItem.name(item), about = BuildItem.about(item)
    return <GameCard image={Thumbs.item(item, m.realm)} stuff="sea" name={name} label={`${name}. ${about}`} help={about} list="build" row={n} isReady={!BuildItem.refusal(item, m.realm)} work={() => m.take(item)} />
}
function KindCard({ kind: k, n }: { kind: Kind; n: number }) {
    const m = useModel(), r = m.realm, state = BuildState.of(k, r), have = r.base.count(k), p = r.price(k), tag = BuildState.tag(state), why = r.whyNotBuild(k)
    return <GameCard image={Thumbs.item({ is: 'kind', kind: k }, r)} stuff={Craft.ofKind(k)} name={Kind.name(k)} label={`${Kind.name(k)}, ${have} built. ${why ? Refusal.text(why) : BuildState.words(k, r)}`} help={Kind.about(k)}
        list="build" row={n} badge={String(have)} isReady={state === 'ready'} isQuiet={tag !== undefined} work={() => m.choose(k)}>
        {tag ? <span class="tag">{tag}</span> : <>{price(p, r, false, 12)}<GoodsRow goods={p.goods} /></>}
    </GameCard>
}
/** Goods with their signs, in a fixed order. */
export function GoodsRow({ goods, size = 10.5, isShort }: { goods: Partial<Record<Goods, number>>; size?: number; isShort?: (g: Goods) => boolean }) {
    const all = Goods.allCases.filter(g => (goods[g] ?? 0) > 0)
    return all.length === 0 ? null : <span class="goods-row" style={Craft.font(size)}>{all.map(g => <span key={g} role="img" aria-label={`${goods[g]} ${Goods.name(g).toLowerCase()}`}><GoodsIcon goods={g} /><span class={isShort?.(g) ? 'short' : undefined}>{goods[g]}</span></span>)}</span>
}
/** A rendered picture of each of the goods; its first letter until there is one. */
export function GoodsIcon({ goods }: { goods: Goods }) { const i = Thumbs.goods(goods); return i ? <Thumb image={i} width="1.35em" height="1.35em" /> : <span class="goods-letter">{Goods.name(goods)[0]}</span> }

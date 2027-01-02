// The look of the game's controls (`GameUI.swift`): carved timber, pale stone, gold edges, teal cloth. The colours and edges are in `game.css`.
import type { ComponentChildren, CSSProperties, JSX } from 'preact'
import { useEffect, useId, useLayoutEffect, useRef, useState } from 'preact/hooks'
import type { Kind, Troop } from '../core/Rules.ts'
import { Kind as Kinds, Troop as Troops } from '../core/Rules.ts'
import './game.css'
import { ems, isWorthAPulse, marksOf, ShieldShape, type Token } from './Tokens.ts'

export type { Token } from './Tokens.ts'
export type Stuff = 'timber' | 'dark' | 'stone' | 'teal' | 'clay' | 'honey' | 'slate' | 'sea' | 'brick'
type Style = CSSProperties & Record<`--${string}`, string | number>
type Weight = 'semibold' | 'bold' | 'heavy'
const weights = { semibold: 600, bold: 700, heavy: 800 }
export const Craft = {
    ink: '#24140b', paper: '#f5ead3', faded: '#e9d9bc', umber: '#5b3a22', pale: '#ffe2a0',
    /** Letters in points; they grow with `--letters`. */
    font: (size: number, weight: Weight = 'heavy'): Style => ({ fontSize: `calc(${size}px * var(--letters))`, fontWeight: weights[weight] }),
    /** The same, but never wider than `width` (a CSS length). */
    fitting: (words: string, size: number, width: string, weight: Weight = 'heavy'): Style => ({ fontSize: `min(${size}px * var(--letters), (${width}) / ${ems(words).toFixed(2)})`, fontWeight: weights[weight] }),
    /** The colour behind a building or troop: clay for defence, honey and stone for goods, teal for the clan. */
    ofKind: (k: Kind): Stuff => k === 'hive' || k === 'cellar' ? 'honey' : k === 'quarry' || k === 'stoneyard' || k === 'wall' ? 'slate' : Kinds.isDefence(k) ? 'clay' : 'teal',
    ofTroop: (t: Troop): Stuff => { const s = Troops.school(t); return s === 'works' || s === 'hangar' ? 'clay' : 'teal' },
}
const classes = (...all: (string | false | undefined)[]) => all.filter(Boolean).join(' ')
/** The classes of a thick rounded piece: dark line, lip, lit face. Its `--corner` and `--lip` are set beside it. */
export const carved = (stuff: Stuff, isGilded = false): string => classes('carved', stuff, isGilded && 'gilded')
export function Carved({ stuff = 'timber', corner = 14, lip = 4, isGilded, class: more, style, children }: { stuff?: Stuff; corner?: number; lip?: number; isGilded?: boolean; class?: string; style?: Style; children?: ComponentChildren }) {
    return <div class={classes(carved(stuff, isGilded), more)} style={{ '--corner': `${corner}px`, '--lip': `${lip}px`, ...style }}>{children}</div>
}
/** A small dark board over the field. */
export function Board({ corner = 16, class: more, children }: { corner?: number; class?: string; children?: ComponentChildren }) { return <Carved stuff="dark" corner={corner} isGilded class={classes('board', more)}>{children}</Carved> }

// Buttons

interface Press { work: () => void; isDisabled?: boolean; /** For those who listen, and the hint under the mouse. */ label?: string; help?: string; /** One of several ways, and whether it is the one in use. */ isPressed?: boolean | undefined; class?: string; children?: ComponentChildren }
const press = (p: Press) => ({ type: 'button' as const, onClick: p.work, disabled: p.isDisabled ?? false, 'aria-label': p.label, 'aria-pressed': p.isPressed, title: p.help ?? p.label })
/** A wide button. Primary for what is most likely wanted, danger for what loses something. */
export function GameButton({ rank = 'secondary', size = 13, ...p }: Press & { rank?: 'primary' | 'secondary' | 'danger'; size?: number }) {
    return <button {...press(p)} class={classes('game-button', rank !== 'secondary' && !p.isDisabled && 'inked', carved(p.isDisabled ? 'slate' : rank === 'primary' ? 'sea' : rank === 'danger' ? 'brick' : 'stone'), p.class)} style={{ '--size': `${size}px` } as Style}><span>{p.children}</span></button>
}
/** Small and round, of stone: zoom, more and less, close. */
export function RoundButton({ stuff = 'stone', size = 34, ...p }: Press & { stuff?: Stuff; size?: number }) {
    return <button {...press(p)} class={classes('round-button', carved(p.isDisabled ? 'slate' : stuff), p.class)} style={{ '--size': `${size}px` } as Style}><span>{p.children}</span></button>
}
/** Plain signs for round buttons, and our own drawings where the Mac uses its system's symbols. */
export type GlyphKind = 'plus' | 'minus' | 'cross' | 'wide' | 'left' | 'right' | 'check' | 'star' | 'starOutline' | 'warning' | 'bulb' | 'lock' | 'circle' | 'circleCheck' | 'square' | 'squareCheck'
const starPath = 'M50 8 62.5 36 93 39.300 70 59.700 76.500 90 50 74.500 23.500 90 30 59.700 7 39.300 37.500 36Z', tick = 'M29 52 44 67 72 35'
const turnSign = <><path class="line" stroke-width="18" d="M44.100 83.500A34 34 0 1 1 81.900 38.400" /><path class="body" stroke-width="6" d="M58.500 46.900 105.400 29.800 75.900 75Z" /></>
const glyphs: Record<GlyphKind, JSX.Element> = {
    plus: <path class="line" d="M12 50H88M50 12V88" />, minus: <path class="line" d="M12 50H88" />, cross: <path class="line" d="M17 17 83 83M83 17 17 83" />, check: <path class="line" d="M14 54 39 79 86 24" />,
    wide: <path class="line" d="M39 12H12V39M61 12H88V39M39 88H12V61M61 88H88V61" />, right: turnSign, left: <g transform="matrix(-1 0 0 1 100 0)">{turnSign}</g>,
    star: <path class="body" stroke-width="8" d={starPath} />, starOutline: <path class="line" stroke-width="8" d={starPath} />,
    warning: <><path class="body" stroke-width="10" d="M50 12 94 88H6Z" /><path class="hole" d="M50 38V60M50 76V76.100" /></>,
    bulb: <><path class="body" stroke-width="4" d="M50 6A30 30 0 0 0 33 61Q36 64 36 70H64Q64 64 67 61A30 30 0 0 0 50 6Z" /><path class="line" stroke-width="8" d="M38 81H62M43 93H57" /></>,
    lock: <><path class="body" stroke-width="8" d="M22 46H78V90H22Z" /><path class="line" stroke-width="11" d="M32 44V30A18 18 0 0 1 68 30V44" /></>,
    circle: <circle class="line" stroke-width="8" cx="50" cy="50" r="42" />, circleCheck: <><circle class="body" stroke-width="8" cx="50" cy="50" r="42" /><path class="hole" d={tick} /></>,
    square: <rect class="line" stroke-width="8" x="9" y="9" width="82" height="82" rx="18" />, squareCheck: <><rect class="body" stroke-width="8" x="9" y="9" width="82" height="82" rx="18" /><path class="hole" d={tick} /></>,
}
export function Glyph({ kind, size = 14 }: { kind: GlyphKind; size?: number }) { const s = kind === 'left' || kind === 'right' ? size * 1.25 : size; return <svg class="glyph" width={s} height={s} viewBox="0 0 100 100" aria-hidden="true">{glyphs[kind]}</svg> }

/** The big square buttons beside the field. Their side is `--side`. */
export function ActionStyle({ token, title, count, isOn, isCurrent, letters = 13, ...p }: Press & { token: Token; title: string; count?: string; isOn?: boolean; /** The page that is open: a white line round it. */ isCurrent?: boolean; letters?: number }) {
    return <button {...press({ ...p, label: p.label ?? (count === undefined ? title : `${title}, ${count}`), help: p.help ?? title })} aria-pressed={isOn !== undefined && isCurrent === undefined ? isOn : undefined} aria-current={isCurrent ? 'page' : undefined}
        class={classes('action', isOn && 'on', isCurrent && 'current', carved(p.isDisabled ? 'slate' : isOn || isCurrent ? 'sea' : 'timber', true), p.class)}>
        <span class="face" aria-hidden="true"><TokenArt token={token} /><span class="title inked" style={Craft.fitting(title, letters, 'var(--side) - 5px')}>{title}</span></span>
        {count !== undefined && <span class="count" aria-hidden="true">{count}</span>}
    </button>
}

// What lies over the field

/** A store: its emblem on a coin over a fat bar, the number on top. */
export function ResourceBar({ token, have, room, colors, flow = 0, label = token }: { token: Token; have: number; room: number; colors: readonly [string, string]; /** What comes in by itself does not make the coin jump every second. */ flow?: number; label?: string }) {
    const old = useRef(have), coin = useRef<HTMLSpanElement>(null), a = have.toLocaleString('en'), b = `/${room.toLocaleString('en')}`
    useEffect(() => {
        if (isWorthAPulse(old.current, have, flow) && !matchMedia('(prefers-reduced-motion: reduce)').matches) coin.current?.animate([{ transform: 'none' }, { transform: 'scale(1.18)', offset: 0.28 }, { transform: 'scale(.96)', offset: 0.62 }, { transform: 'none' }], { duration: 560, easing: 'ease-out' })
        old.current = have
    }, [have])
    return <div class={classes('resource', room >= 1000 && 'long')} role="progressbar" aria-label={label} aria-valuemin={0} aria-valuemax={room} aria-valuenow={have} aria-valuetext={`${a} of ${room.toLocaleString('en')}`} style={{ '--part': Math.min(1, have / Math.max(1, room)), '--c0': colors[0], '--c1': colors[1] } as Style}>
        <span class="tube"><span class="fill" /></span>
        <span class="numbers"><span class="inked" style={{ '--alone': ems(a).toFixed(2), fontSize: `min(16px * var(--letters), 100cqw / ${(ems(a) + ems(b) * 0.656).toFixed(2)})` } as Style}>{a}<small>{b}</small></span></span>
        <span class="coin-place" ref={coin}><Coin token={token} /></span>
    </div>
}
/** An emblem on a gold-rimmed disc, as large as its place, or `size` points. */
export function Coin({ token, size }: { token: Token; size?: number }) {
    const id = useId()
    return <svg class="coin" viewBox="0 0 100 100" aria-hidden="true" style={size === undefined ? undefined : { width: `${size}px`, height: `${size}px` }}>
        <defs><Fade id={`${id}g`} of={['#ffe9a6', '#edb23c', '#a9690f']} /><Fade id={`${id}t`} of={['#1e9c90', '#084f4c']} /></defs>
        <circle cx="50" cy="50" r="50" fill={Craft.ink} /><circle cx="50" cy="50" r="46.5" fill={`url(#${id}g)`} /><circle cx="50" cy="50" r="39" fill={`url(#${id}t)`} />
        <svg x="15" y="15" width="70" height="70" viewBox="0 0 100 100" overflow="visible"><Marks token={token} line={6.5} /></svg>
    </svg>
}
const Fade = ({ id, of }: { id: string; of: readonly string[] }) => <linearGradient id={id} x1="0" y1="0" x2="0" y2="1">{of.map((c, n) => <stop key={n} offset={n / (of.length - 1)} stop-color={c} />)}</linearGradient>
/** The village's name beside its Keep level on a shield. */
export function NamePlaque({ land, name, line, level }: { land: string; name: string; line: string; level: number }) {
    return <div class="plaque"><Carved corner={15} isGilded class="words"><span class="land">{land}</span><strong class="inked">{name}</strong><span class="line">{line}</span></Carved><LevelShield level={level} /></div>
}
/** A level on a gold-rimmed shield. */
export function LevelShield({ level, tones = ['#2fb9aa', '#0a5b55'] }: { level: number; tones?: readonly [string, string] }) {
    const id = useId()
    return <div class="shield" role="img" aria-label={`Level ${level}`}>
        <svg viewBox="0 0 58 68" aria-hidden="true"><defs><Fade id={`${id}g`} of={['#ffe9a6', '#edb23c', '#a9690f']} /><Fade id={`${id}t`} of={tones} /></defs>
            <path d={ShieldShape(0, 0, 58, 68)} fill={Craft.ink} /><path d={ShieldShape(2, 2, 54, 64)} fill={`url(#${id}g)`} /><path d={ShieldShape(5.5, 5.5, 47, 57)} fill={`url(#${id}t)`} /></svg>
        <span class="inked" aria-hidden="true" style={Craft.fitting(String(level), 27, '40px')}>{level}</span>
    </div>
}

// Cards

/** A picture (a `Thumb`) on a coloured plate, lit from behind. */
export function PicturePlate({ stuff, children }: { stuff: Stuff; children?: ComponentChildren }) { return <Carved stuff={stuff} corner={13} lip={3} class="plate">{children}</Carved> }
/** How far a work has come. */
export function WorkBar({ part, name = 'Work' }: { part: number; name?: string }) {
    const p = Math.min(1, Math.max(0, part)), percent = Math.trunc(p * 100)
    return <div class="work" role="progressbar" aria-label={name} aria-valuemin={0} aria-valuemax={100} aria-valuenow={percent} aria-valuetext={`${percent} percent`} style={{ '--part': p } as Style}><span /></div>
}

// Panels

/** Cloth with a gold seam, as large as its place. Its lower edge hangs in points. */
export function Cloth({ points = 13, stuff = 'sea' }: { points?: number; stuff?: Stuff }) {
    const d = `M0 0${Array.from({ length: points }, (_, n) => `Q${n + 0.5} 16 ${n + 1} 0`).join('')}Z`, edge = <svg viewBox={`0 0 ${points} 8`} preserveAspectRatio="none"><path d={d} /></svg>
    return <div class={classes('cloth', stuff)} aria-hidden="true"><div class="seam">{edge}</div><div class="weave">{edge}</div></div>
}
export function ClothHeader({ title, size = 19, stuff = 'sea', close, id }: { title: string; size?: number; stuff?: Stuff; close?: () => void; id?: string }) {
    return <header class={classes('cloth-header', close && 'closes')} style={{ '--size': `${size}px` } as Style}><Cloth stuff={stuff} /><h2 class="inked" id={id}>{title}</h2>
        {close && <RoundButton stuff="clay" size={28} work={close} label="Close" help="Close (Esc)"><Glyph kind="cross" size={12} /></RoundButton>}</header>
}
/** A timber frame with a cloth header. Its content scrolls if the page lets it (`SteadyScroll`). */
export function GamePanel({ title, stuff = 'sea', close, class: more, children }: { title: string; stuff?: Stuff; close?: () => void; class?: string; children?: ComponentChildren }) {
    const id = useId()
    return <section class={classes('panel', more)} aria-labelledby={id}><Carved stuff="dark" corner={20} lip={5} isGilded class="frame"><div class="inside"><ClothHeader title={title} stuff={stuff} id={id} {...(close ? { close } : {})} />{children}</div></Carved></section>
}
/** A whole page on wood: cloth with its title, a line below it, then the content. */
export function GamePage({ title, note, children }: { title: string; note?: string; children?: ComponentChildren }) {
    return <GamePanel title={title} class="page"><div class="page-body">{note && <p class="note">{note}</p>}{children}</div></GamePanel>
}
/** A hollow in the wood that holds what belongs together. */
export function Niche({ title, class: more, children }: { title?: string; class?: string; children?: ComponentChildren }) { return <div class={classes('niche', more)}>{title && <h3>{title}</h3>}{children}</div> }
/** A question in the middle of the field: nothing else can be reached while it is there. `escape` is what Escape and Android's back gesture do. */
export function GameDialog({ title, text, width = 460, token, escape, children }: { title: string; text: string; width?: number; token?: Token; escape: () => void; children?: ComponentChildren }) {
    const box = useRef<HTMLDialogElement>(null), id = useId(), [isHere, setHere] = useState(true), leave = useRef(escape)
    leave.current = escape
    useLayoutEffect(() => {
        const d = box.current!, before = document.activeElement
        let isGone = false
        d.showModal()
        // The system may close it by itself; the model must know
        d.onclose = () => { if (!isGone) { setHere(false); leave.current() } }
        return () => { isGone = true; d.close(); if (before instanceof HTMLElement) before.focus() }
    }, [])
    const go = (e: Event) => { e.preventDefault(); e.stopPropagation(); leave.current() }
    return <dialog ref={box} class="question" hidden={!isHere} aria-labelledby={`${id}t`} aria-describedby={id} style={{ maxWidth: `min(${width}px, 100%)` }} onCancel={go} onKeyDown={e => { if (e.key === 'Escape') go(e) }}>
        <Carved stuff="dark" corner={20} lip={5} isGilded class="frame"><div class="inside"><ClothHeader title={title} id={`${id}t`} />
            <div class="asked"><div class={classes('said', token && 'with-coin')}>{token && <Coin token={token} size={64} />}<p id={id}>{text}</p></div><div class="choices">{children}</div></div></div></Carved>
    </dialog>
}

// Emblems

function Marks({ token, line }: { token: Token; line: number }) {
    const id = useId(), all = marksOf(token)
    return <><defs>{all.map((m, n) => m.fill && <Fade key={n} id={`${id}${n}`} of={m.fill} />)}</defs>{all.map((m, n) => {
        const width = m.width === 'pen' ? line : m.width
        // The line lies below its piece
        return m.fill ? <g key={n}><path d={m.d} fill="none" stroke={m.line} stroke-width={width} stroke-linejoin="round" /><path d={m.d} fill={`url(#${id}${n})`} /></g>
            : <path key={n} d={m.d} fill={m.flat ?? 'none'} stroke={m.line} stroke-width={width} stroke-linecap="round" stroke-linejoin="round" opacity={m.alpha} />
    })}</>
}
/** Own drawings for goods and actions, as large as their place, or `size` points. */
export function TokenArt({ token, size }: { token: Token; size?: number }) {
    return <svg class="token" viewBox="0 0 100 100" aria-hidden="true" style={size === undefined ? undefined : { width: `${size}px`, height: `${size}px` }}><Marks token={token} line={size !== undefined && size < 24 ? 5 : 6.5} /></svg>
}

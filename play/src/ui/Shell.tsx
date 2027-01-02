// The frame around the pages (`Root.swift`, `FieldCompass.swift`): the places, the field and what lies over it. The shapes are in `shell.css`.
// Everything stays in one tree, whatever the shape, so that folding and turning keep what is open, the scroll position and the focus.
import type { ComponentChildren, CSSProperties } from 'preact'
import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks'
import { Spot, type Base } from '../core/Base.ts'
import { Kind } from '../core/Rules.ts'
import { Ground } from '../core/Traits.ts'
import { Turn } from '../view/View.ts'
import { ActionStyle, Board, Carved, GameButton, Glyph, RoundButton, type GlyphKind } from './GameUI.tsx'
import { barOf, hasRail, layoutOf, lettersOf, roomOf, type Layout } from './Layout.ts'
import { pressKey } from './Keys.ts'
import { useModel } from './observe.ts'
import type { FieldView, Page, Sight } from './Ports.ts'
import './shell.css'
import { tokenOf } from './Tokens.ts'

/** In the order of a thumb: a small window shows the first and keeps the rest behind "More". */
export const places: readonly { page: Page; title: string; atBottom?: true }[] = [
    { page: 'village', title: 'Village' }, { page: 'trade', title: 'Trade' }, { page: 'country', title: 'Country' }, { page: 'raids', title: 'Raids' }, { page: 'battles', title: 'Battles' },
    { page: 'learn', title: 'How to Play' }, { page: 'festivals', title: 'Festival' }, { page: 'settings', title: 'Settings', atBottom: true },
]
/** Every slot may be empty. The shell places them; a page fills them and knows nothing of the shape. */
export interface ShellSlots {
    /** The stores, or the bar of a plan or a battle. */
    top?: ComponentChildren
    /** The big buttons beside the stores; on an upright phone they stand at the right edge of the field. */
    actions?: ComponentChildren
    /** The field and what stands in its corners: `Corner`. */
    field?: ComponentChildren
    /** A `GamePanel`: over the field, beside it, or as a sheet from below. */
    panel?: ComponentChildren
    /** A `GamePage` in place of the field, which stays alive behind it. */
    page?: ComponentChildren
    /** What the hand or the village says, at the lower edge of the field. */
    foot?: ComponentChildren
}
/** The window. What is open, who is asked and where Escape leads is known by the model. */
export function GameShell({ top, actions, field, panel, page, foot }: ShellSlots) {
    const model = useModel(), root = useRef<HTMLDivElement>(null), safe = useRef<HTMLDivElement>(null), low = useRef<HTMLDivElement>(null)
    const [size, setSize] = useState(() => ({ width: innerWidth, height: innerHeight })), held = useRef<string | undefined>(undefined)
    const layout = layoutOf(size.width, size.height), rail = hasRail(layout, size.width, size.height), bar = barOf(layout, rail ? size.height : size.width, places.length)
    const on = places.find(p => p.page === model.page) ?? places[0]!, shown = places.slice(0, bar.shown), rest = places.slice(bar.shown)
    useLetters()
    useLayoutEffect(() => {
        // In the next frame, since this changes sizes again
        let frame = 0
        const look = () => {
            const r = safe.current!.getBoundingClientRect()
            held.current = document.activeElement?.closest<HTMLElement>('[data-place]')?.dataset['place']
            setSize(s => s.width === r.width && s.height === r.height ? s : { width: r.width, height: r.height })
            root.current!.style.setProperty('--low', `${low.current!.offsetHeight}px`)
        }, see = new ResizeObserver(() => { cancelAnimationFrame(frame); frame = requestAnimationFrame(look) })
        look(); see.observe(safe.current!); see.observe(low.current!)
        return () => { cancelAnimationFrame(frame); see.disconnect() }
    }, [])
    // The view keeps to what the bars and cards leave free. Notices come and go over it, and behind a panel it rests.
    const seen = useRef<{ room?: string; focus?: unknown; isPut?: boolean; hadHand?: boolean }>({}), shape = `${layout} ${size.width} ${size.height} ${model.fight !== undefined} ${model.plan !== undefined}`
    useLayoutEffect(() => {
        const r = root.current!, was = seen.current
        if (page || panel && (layout === 'narrow' || layout === 'wide')) return
        let frame = 0
        const look = () => {
            const f = r.querySelector('.shell-field')!.getBoundingClientRect(), covers = [...r.querySelectorAll<HTMLElement>('[data-covers]')].map(e => ({ side: e.dataset['covers'] as 'top' | 'bottom', box: e.getBoundingClientRect() }))
            const room = roomOf(f, covers), now = JSON.stringify(room), { picked, hand } = model, focus = picked ?? hand, isNew = focus !== was.focus
            if (now !== was.room) { was.room = now; model.field.give(room, focus !== undefined) } else if (!isNew) return
            // What was just put down is chosen by itself: the view stays under the finger
            if (isNew) was.isPut = picked !== undefined && was.hadHand === true
            was.focus = focus; was.hadHand = !picked && hand !== undefined
            if (picked && was.isPut) return
            if (picked) { const b = model.pickedBuilding; if (b) model.field.reveal(b.at, Kind.size(b.kind)); else if (picked.is === 'wall') model.field.reveal(picked.at) } else if (hand && isNew && model.cursor) model.field.reveal(model.cursor)
        }, see = new ResizeObserver(() => { cancelAnimationFrame(frame); frame = requestAnimationFrame(look) })
        look(); see.observe(r.querySelector('.shell-field')!); for (const e of r.querySelectorAll('[data-covers]')) see.observe(e)
        return () => { cancelAnimationFrame(frame); see.disconnect() }
    }, [shape, !!page, !!panel, model.picked, model.hand, !!foot, model.areRaidersNear, model.showsWelcome])
    // A place that had the focus may stand elsewhere now
    useLayoutEffect(() => {
        const was = held.current, now = document.activeElement
        held.current = undefined
        if (was && (!now || now === document.body)) (root.current!.querySelector<HTMLElement>(`[data-place="${was}"] button`) ?? root.current!.querySelector<HTMLElement>('[data-place="more"] button'))?.focus({ preventScroll: true })
    }, [size])
    // Another page: those who listen hear its title. The field is its own title.
    const last = useRef(model.page)
    useEffect(() => {
        if (last.current === model.page) return
        last.current = model.page
        const r = root.current!, title = r.querySelector<HTMLElement>('.shell-page h2') ?? r.querySelector<HTMLElement>('.shell-field [tabindex="0"]') ?? r.querySelector<HTMLElement>('h1')!
        if (!title.hasAttribute('tabindex')) title.tabIndex = -1
        title.focus({ preventScroll: true })
    }, [model.page])
    useEffect(() => {
        const key = (e: KeyboardEvent) => { if (pressKey(model, e)) e.preventDefault(); else if (e.key === 'Escape' && !e.defaultPrevented) { e.preventDefault(); model.letGo() } }
        addEventListener('keydown', key)
        model.shell.on.back = () => model.back()
        return () => { removeEventListener('keydown', key); delete model.shell.on.back }
    }, [model])
    // "More" opens with the focus in it and gives it back
    const showsMore = model.showsMore && rest.length > 0, more = useRef<HTMLDivElement>(null)
    useLayoutEffect(() => {
        if (!showsMore) return
        const button = root.current!.querySelector<HTMLElement>('[data-place="more"] button')
        more.current!.querySelector<HTMLElement>('button')!.focus()
        return () => { const now = document.activeElement; if (!now || now === document.body || now.closest('.shell-more')) button?.focus() }
    }, [showsMore])
    const go = (p: Page) => { model.showsMore = false; model.page = p }
    const entry = (p: typeof places[number]) => <span key={p.page} class={p.atBottom ? 'at-bottom' : undefined} data-place={p.page}>
        <ActionStyle token={tokenOf(p.page)} title={p.title} letters={p.title.length > 9 ? 10 : 12} {...(p === on ? { isCurrent: true } : {})} work={() => go(p.page)} /></span>

    return <div ref={root} class="shell" data-layout={layout} data-rail={rail || undefined} data-page={on.page} data-open={panel ? 'panel' : undefined} data-hand={model.hand ? '' : undefined} style={{ '--side': `${bar.side}px` } as CSSProperties}>
        <div ref={safe} class="shell-safe" /><h1 class="unseen" tabIndex={-1}>{on.title}</h1>
        <nav class="shell-places" aria-label="Places">{shown.map(entry)}
            {rest.length > 0 && <span class="more" data-place="more"><ActionStyle token="more" title="More" letters={12} {...(rest.includes(on) ? { isCurrent: true } : {})} work={() => { model.showsMore = !model.showsMore }} /></span>}</nav>
        <div class="shell-field">{field}</div>
        {top && <div class="shell-top">{top}</div>}
        {actions && <div class="shell-actions" data-covers="bottom">{actions}</div>}
        {page && <main key={on.page} class="shell-page">{page}</main>}
        {panel && <div class="shell-panel">{panel}</div>}
        <div ref={low} class="shell-low"><Notice />{foot && <div class="shell-foot" data-covers="bottom">{foot}</div>}{model.troubles[0] !== undefined && <TroubleBar text={model.troubles[0]} close={() => model.closeTrouble()} help={model.isTouch ? 'Close' : 'Close (O)'} />}</div>
        {showsMore && <><div class="shell-veil" onClick={() => { model.showsMore = false }} /><div ref={more} class="shell-more" role="group" aria-label="More places"><Board>{rest.map(entry)}</Board></div></>}
    </div>
}

/** Sets `--letters` to the system's size of letters. Android's WebView enlarges the letters by itself, which is taken back out of it. */
function useLetters(): void {
    useLayoutEffect(() => {
        const probe = (size: string) => { const e = document.createElement('span'); e.className = 'probe'; e.style.fontSize = size; document.body.append(e); return e }
        const rem = probe('1rem'), fixed = probe('16px')
        const look = () => { const zoom = fixed.offsetHeight / 160 || 1; document.documentElement.style.setProperty('--letters', String(Math.round(lettersOf(rem.offsetHeight / 160) / zoom * 100) / 100)) }
        const see = new ResizeObserver(() => requestAnimationFrame(look))
        see.observe(rem); see.observe(fixed); look()
        return () => { see.disconnect(); rem.remove(); fixed.remove() }
    }, [])
}

/** What happened, for four seconds. */
export function Notice() { const { notice } = useModel(); return <div role="status" class="notice">{notice !== undefined && <Board>{notice}</Board>}</div> }
/** Something about saved files that the user must know. */
export function TroubleBar({ text, close, help = 'Close' }: { text: string; close: () => void; help?: string }) {
    return <div role="alert" class="trouble"><Board><Glyph kind="warning" size={20} /><p>{text}</p><GameButton rank="primary" help={help} work={close}>OK</GameButton></Board></div>
}
/** A place in a corner of the field. The lower ones stay above the foot. */
export function Corner({ at, children }: { at: 'upper-left' | 'upper' | 'upper-right' | 'lower-left'; children?: ComponentChildren }) { return <div class={`corner ${at}`} data-covers={at === 'lower-left' ? undefined : 'top'}>{children}</div> }
/** Zoom buttons for the corner of the field. Two fingers do the same, so phones show only what fingers do not. */
export function ZoomButtons({ field }: { field: FieldView }) {
    const one = (name: string, glyph: GlyphKind, work: () => void, more?: string) => <RoundButton label={name} work={work} {...(more ? { class: more } : {})}><Glyph kind={glyph} /></RoundButton>
    return <div class="zoom" role="group" aria-label="View">{one('Larger', 'plus', () => field.zoom(1.3), 'by-fingers')}{one('Smaller', 'minus', () => field.zoom(1 / 1.3), 'by-fingers')}{one('Show everything', 'wide', () => field.fit())}
        <span class="gap" />{one('Turn left', 'left', () => field.onTurn?.(-1))}{one('Turn right', 'right', () => field.onTurn?.(1))}</div>
}

/** Scrolls up and down by finger, wheel and keys, and shows that there is more. What was at its upper edge stays there when its width changes. */
export function SteadyScroll({ name, class: more, children }: { /** For those who listen. */ name: string; class?: string; children?: ComponentChildren }) {
    const box = useRef<HTMLDivElement>(null), inner = useRef<HTMLDivElement>(null)
    useLayoutEffect(() => {
        const b = box.current!, i = inner.current!
        let anchor: { e: Element; part: number } | undefined, width = b.clientWidth, placed = -1
        const mark = () => {
            const most = b.scrollHeight - b.clientHeight, frame = b.parentElement!
            frame.toggleAttribute('data-above', b.scrollTop > 2); frame.toggleAttribute('data-below', b.scrollTop < most - 2)
            if (most > 2) b.tabIndex = 0; else if (document.activeElement !== b) b.removeAttribute('tabindex')
        }
        const keep = () => {
            mark()
            // Not the user's doing: a new width moved it
            if (b.clientWidth !== width || b.scrollTop === placed) return
            placed = -1
            const y = b.getBoundingClientRect().top
            anchor = undefined
            if (b.scrollTop <= 2) return
            for (let e: Element | undefined = i; e;) {
                const r: DOMRect = e.getBoundingClientRect()
                if (e !== i) anchor = { e, part: (y - r.top) / Math.max(1, r.height) }
                e = r.height > b.clientHeight / 3 ? [...e.children].find(c => c.getBoundingClientRect().bottom > y + 1) : undefined
            }
        }
        const see = new ResizeObserver(() => {
            if (b.clientWidth !== width) {
                width = b.clientWidth
                if (anchor?.e.isConnected) { const r = anchor.e.getBoundingClientRect(); b.scrollTop += r.top + r.height * anchor.part - b.getBoundingClientRect().top }
                placed = b.scrollTop
            }
            mark()
        })
        see.observe(b); see.observe(i); b.addEventListener('scroll', keep, { passive: true }); mark()
        return () => { see.disconnect(); b.removeEventListener('scroll', keep) }
    }, [])
    return <div class={`scroll${more ? ` ${more}` : ''}`}><div ref={box} class="scroll-box" role="group" aria-label={name}><div ref={inner} class="scroll-inner">{children}</div></div></div>
}

const map = { width: 132, height: 75 }
/** A live overview of the field, with the part that the window shows. A press or a drag in it goes there. It is there only where the field is large. */
export function FieldCompass({ base, view, turn, go }: { base: Base; /** In the scene, y down. */ view: Sight; turn: Turn; go: (x: number, y: number) => void }) {
    const pad = useRef<HTMLCanvasElement>(null), s = Math.min(map.width / 64, map.height / 32) * 0.92 * 32 / base.grid.side, cx = map.width / 2, cy = map.height / 2
    useEffect(() => {
        const e = pad.current!, c = e.getContext('2d')!, sharp = Math.max(1, devicePixelRatio)
        e.width = map.width * sharp; e.height = map.height * sharp; c.scale(sharp, sharp)
        const p = (a: number, b: number): [number, number] => { const [x, y] = turn.point(a, b); return [cx + (x - y) * s, cy + (x + y - 32) * s / 2] }
        const print = (x: number, y: number, n: number, fill: string, line?: string, width = 1) => {
            c.beginPath(); c.moveTo(...p(x, y)); c.lineTo(...p(x + n, y)); c.lineTo(...p(x + n, y + n)); c.lineTo(...p(x, y + n)); c.closePath(); c.fillStyle = fill; c.fill()
            if (line) { c.strokeStyle = line; c.lineWidth = width; c.stroke() }
        }
        const { low: a, high: b } = base.land
        print(a, a, b - a, '#3b6642', 'rgb(255 255 255 / .45)')
        for (const [key, g] of base.ground) { const q = Spot.of(key); print(q.x - 0.05, q.y - 0.05, 1.1, g === 'water' ? '#59ade6' : Ground.isRail(g) ? '#595959' : '#ccad7a') }
        for (const key of base.walls) { const q = Spot.of(key); print(q.x, q.y, 1, base.live.has(key) ? '#5ac8fa' : 'rgb(255 255 255 / .55)') }
        for (const q of base.buildings) print(q.at.x, q.at.y, Kind.size(q.kind), q.kind === 'keep' ? '#ffd60a' : Kind.isDefence(q.kind) ? '#ff9f0a' : '#63e6e2', 'rgb(0 0 0 / .5)', 0.7)
        const north = p(a, a), from = p(b, b), long = Math.hypot(north[0] - from[0], north[1] - from[1])
        c.fillStyle = '#ffe2a0'; c.font = '900 10px system-ui, sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'
        c.fillText('N', north[0] + (from[0] - north[0]) / long * 9, north[1] + (from[1] - north[1]) / long * 9)
        // The scene is counted from the corner of the field, 32 points a square to each side
        const k = s / 32, x0 = Math.max(1, cx + view.x * k), y0 = Math.max(1, cy + view.y * k - 16 * s), x1 = Math.min(map.width - 1, cx + (view.x + view.width) * k), y1 = Math.min(map.height - 1, cy + (view.y + view.height) * k - 16 * s)
        if (view.width > 0 && x1 > x0 && y1 > y0) { c.strokeStyle = 'rgb(255 255 255 / .9)'; c.lineWidth = 1.2; c.beginPath(); c.roundRect(x0, y0, x1 - x0, y1 - y0, 2); c.stroke() }
    })
    const move = (e: PointerEvent) => { const r = pad.current!.getBoundingClientRect(), a = (e.clientX - r.left - cx) / s, b = (e.clientY - r.top - cy) / s * 2 + 32, [x, y] = turn.back.point((a + b) / 2, (b - a) / 2); go(x, y) }
    return <div class="compass" aria-hidden="true"><Carved stuff="dark" corner={15} isGilded><span>FIELD MAP</span>
        <canvas ref={pad} title="Press or drag to go there" onPointerDown={e => { e.currentTarget.setPointerCapture(e.pointerId); move(e) }} onPointerMove={e => { if (e.currentTarget.hasPointerCapture(e.pointerId)) move(e) }} /></Carved></div>
}

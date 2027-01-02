// `FightPage.swift`: a battle on the screen. `fightSlots` fills the frame (`GameShell`): the bar above, the troops or the line of time beside the field, and the cards over it.
import type { ComponentChildren, JSX } from 'preact'
import { useEffect, useId, useRef, useState } from 'preact/hooks'
import { Campaign } from '../core/Campaign.ts'
import { Lesson } from '../core/Lesson.ts'
import { Realm, type Report, type Target } from '../core/Realm.ts'
import { Rules } from '../core/Rules.ts'
import type { AppModel } from './AppModel.ts'
import { BattleBar } from './BattleBar.tsx'
import { Board, carved, Coin, GameButton, GameDialog, GamePanel, Glyph, LevelShield, RoundButton, TokenArt } from './GameUI.tsx'
import { useModel } from './observe.ts'
import type { Fight, FightKind } from './Ports.ts'
import { Corner, ZoomButtons, type ShellSlots } from './Shell.tsx'
import { GoodsLine } from './Thumbs.tsx'
import { ShieldShape } from './Tokens.ts'
import './raids.css'

/** `field` is the picture itself; it stays the same element as in the village. */
export const fightSlots = (m: AppModel, f: Fight, field: ComponentChildren): ShellSlots => ({
    top: <><FightBar fight={f} /><Told fight={f} /></>,
    actions: f.kind.is === 'replay' ? <Timeline fight={f} /> : f.isLive ? <BattleBar fight={f} /> : <i class="no-bar" />,
    field: <>{field}<Corner at="lower-left"><ZoomButtons field={m.field} /></Corner><Corner at="upper-right"><Loot fight={f} /></Corner><Cards fight={f} /></>,
})
export const clock = (s: number): string => `${Math.trunc(s / 60)}:${String(s % 60).padStart(2, '0')}`
const word = (k: FightKind): string => ({ raid: 'Raid', practice: 'Your troops against your village. It costs nothing.', defence: 'Your village defends itself.', lesson: 'Lesson', replay: 'Seen again' })[k.is]
const isAtHome = (k: FightKind): boolean => k.is === 'defence' || k.is === 'replay' && k.entry.target.is === 'home'

// Signs that only a battle needs
const signs = {
    play: <path class="body" stroke-width="12" d="M28 16 82 50 28 84Z" />, pause: <path class="line" d="M32 18V82M68 18V82" />, leave: <path class="line" stroke-width="18" d="M88 50H16M44 20 14 50 44 80" />,
    flag: <><path class="line" stroke-width="11" d="M22 8V94" /><path class="body" stroke-width="8" d="M26 14H86L70 34 86 56H26Z" /></>, end: <><path class="body" stroke-width="8" d="M12 20 52 50 12 80ZM46 20 82 50 46 80Z" /><path class="line" stroke-width="11" d="M90 18V82" /></>,
    keep: <path class="body" stroke-width="8" d="M50 12 92 50H80V88H58V62H42V88H20V50H8Z" />, defences: <path class="body" stroke-width="8" d={ShieldShape(12, 6, 76, 88)} />, all: <path class="body" stroke-width="8" d="M12 12H42V42H12ZM58 12H88V42H58ZM12 58H42V88H12ZM58 58H88V88H58Z" />,
} satisfies Record<string, JSX.Element>
const Sign = ({ kind, size = 13 }: { kind: keyof typeof signs; size?: number }) => <svg class="glyph" width={size} height={size} viewBox="0 0 100 100" aria-hidden="true">{signs[kind]}</svg>

function FightBar({ fight: f }: { fight: Fight }) {
    const m = useModel(), s = f.status, isDefence = f.kind.is === 'defence', isLeaving = f.kind.is === 'replay' || !f.isBegun
    useEffect(() => {
        const key = (e: KeyboardEvent) => { if (e.key === ' ' && !e.defaultPrevented && !(e.target as Element).closest?.('button, input, dialog') && m.canPause) { e.preventDefault(); m.pause() } }
        addEventListener('keydown', key)
        return () => removeEventListener('keydown', key)
    }, [m])
    const leave = isLeaving ? 'Leave' : isDefence ? 'Skip to the end' : 'Call home', go = f.isPaused ? 'Go on' : 'Pause'
    return <div class={`fight-bar ${carved('dark', true)}`}><div class="fight-bar-in">
        <div class="fight-title"><strong class="inked">{f.title}</strong><span>{f.isBegun ? word(f.kind) : 'Look round. The time begins with the first troop.'}</span></div>
        <div class="fight-marks"><Mark sign="keep" isWon={s.outcome.keep} name="The Keep" /><Mark sign="defences" isWon={s.outcome.defences} name="All defences" /><Mark sign="all" isWon={s.outcome.all} name="Everything" /></div>
        <ShareBar share={s.outcome.share} />
        <div class={`fight-time${s.seconds <= 20 ? ' hurry' : ''}`} role="img" aria-label={`${s.seconds} seconds left`}><TokenArt token="time" size={22} />{clock(s.seconds)}</div>
        <SpeedSwitch speed={f.speed} set={n => m.setSpeed(n)} />
        <div class="fight-tools">
            <GameButton rank={f.isPaused ? 'primary' : 'secondary'} isDisabled={!m.canPause} label={go} help={m.isTouch ? go : 'Pause or go on (Space)'} work={() => m.pause()}><Sign kind={f.isPaused ? 'play' : 'pause'} /><span class="tool-word">{go}</span></GameButton>
            <GameButton rank={isLeaving || isDefence ? 'secondary' : 'danger'} isDisabled={f.isDone || !!m.question} label={leave} help={f.isBegun && f.isLive ? 'End the battle. Everybody still standing comes home' : 'Back'} work={() => m.callHome()}><Sign kind={isLeaving ? 'leave' : isDefence ? 'end' : 'flag'} /><span class="tool-word">{leave}</span></GameButton>
        </div>
    </div></div>
}
/** One of the three things a star is won for, on a small shield. */
function Mark({ sign, isWon, name }: { sign: keyof typeof signs; isWon: boolean; name: string }) {
    const id = useId()
    return <span class={`mark${isWon ? ' won' : ''}`} role="img" aria-label={`${name}: ${isWon ? 'star won' : 'still standing'}`} title={`Star for: ${name}`}>
        <svg viewBox="0 0 32 37" aria-hidden="true"><defs><linearGradient id={id} x2="0" y2="1"><stop stop-color={isWon ? '#ffe08a' : '#3b2213'} /><stop offset="1" stop-color={isWon ? '#ef9f22' : '#24130a'} /></linearGradient></defs>
            <path d={ShieldShape(0, 0, 32, 37)} fill="#24140b" /><path d={ShieldShape(1.5, 1.5, 29, 34)} fill="#edb23c" opacity={isWon ? 1 : 0.55} /><path d={ShieldShape(3.5, 3.5, 25, 30)} fill={`url(#${id})`} /></svg>
        <Sign kind={sign} />{isWon && <span class="mark-star"><Glyph kind="star" size={13} /></span>}</span>
}
/** How much of the village is down. */
export const ShareBar = ({ share }: { share: number }) => <div class="share" role="img" aria-label={`${share} percent of the buildings`} style={{ '--part': Math.min(100, share) / 100 }}>{share > 0 && <i />}<span class="inked">{share} %</span></div>
/** Three speeds in one groove. Where there is no room for three, one button goes round. */
export function SpeedSwitch({ speed, set }: { speed: number; set: (n: number) => void }) {
    return <><div class="speeds" role="group" aria-label="Speed">{[1, 2, 4].map(n => <button type="button" key={n} aria-pressed={speed === n} onClick={() => set(n)}><span>{n}×</span></button>)}</div>
        <button type="button" class="speed-one" aria-label={`Speed ${speed}×`} onClick={() => set(speed === 1 ? 2 : speed === 2 ? 4 : 1)}><span>{speed}×</span></button></>
}
function Loot({ fight: f }: { fight: Fight }) {
    const l = f.status.outcome.loot
    return <>{(f.kind.is === 'raid' && f.isBegun || f.kind.is === 'replay' && !isAtHome(f.kind)) && !f.isDone && <div class="loot" role="group" aria-label="Loot"><GoodsLine stone={l.stone} honey={l.honey} size={14} /></div>}</>
}

/** The words of a lesson, or what is known of a village before the first troop lands. On a phone they can be folded away. */
function Told({ fight: f }: { fight: Fight }) {
    const m = useModel(), [isFolded, fold] = useState(false), k = f.kind, lesson = k.is === 'lesson' ? Lesson.all.find(l => l.id === k.n) : undefined
    const has = !f.isDone && (lesson || k.is === 'raid' && !f.isBegun)
    return <>{has && <div class={`told${lesson ? ' lesson' : ''}${isFolded ? ' folded' : ''}`}>
        {isFolded ? <RoundButton work={() => fold(false)} label="Show the words"><Glyph kind="bulb" size={18} /></RoundButton> : <Board>
            {lesson ? <div class="lesson-words"><Glyph kind="bulb" size={18} /><div>{lesson.words.map(w => <p key={w}>{m.worded(w)}</p>)}</div></div> : k.is === 'raid' && <Scouting title={f.title} target={k.target} />}
            <RoundButton class="fold" stuff="clay" size={28} work={() => fold(true)} label="Fold the words away"><Glyph kind="cross" size={12} /></RoundButton></Board>}
    </div>}{m.hover && !m.isTouch && !f.isDone && <div class="hovered" aria-hidden="true"><Board corner={13}>{m.hover}</Board></div>}</>
}
function Scouting({ title, target: t }: { title: string; target: Target }) {
    const r = useModel().realm, loot = Realm.loot(t), stone = r.stoneRoom - r.stone, honey = r.honeyRoom - r.honey, v = t.is === 'village' ? Campaign.villages[t.n - 1] : undefined
    const level = v?.level ?? (t.is === 'endless' ? t.strength : r.level), about = v ? `Can be won with Keep level ${level}` : t.is === 'endless' ? `Strength ${level}` : `Keep level ${level}`
    return <div class="scouting">
        <div class="scouted"><LevelShield level={level} tones={['#c24a2c', '#7a2414']} /><div><h2 class="inked">{title}</h2><p class="about">{about}</p>{v && <p class="word">{v.word}</p>}</div></div>
        <div class="to-win"><span>To win here:</span><GoodsLine stone={loot.stone} honey={loot.honey} size={14} /></div>
        {(stone < loot.stone || honey < loot.honey) && <p class="warned">{Math.max(stone, honey) <= 0 ? 'Your stores are full, so loot finds no room. Stars still count.' : `Your stores have room for ${Math.max(0, stone).toLocaleString('en')} stone and ${Math.max(0, honey).toLocaleString('en')} honey.`}</p>}
    </div>
}

function Timeline({ fight: f }: { fight: Fight }) {
    // Going back plays the battle from its beginning: once a frame is enough for a finger
    const m = useModel(), held = useRef<number | undefined>(undefined), frame = useRef(0), now = held.current ?? Math.min(f.length, f.status.step)
    useEffect(() => () => cancelAnimationFrame(frame.current), [])
    const seek = (to: number) => {
        if (held.current === undefined) frame.current = requestAnimationFrame(() => { const step = held.current!; held.current = undefined; m.seek(step) })
        held.current = Math.max(0, Math.min(f.length, Math.trunc(to)))
    }
    const key = (e: KeyboardEvent) => { const by = { ArrowLeft: -1, ArrowDown: -1, ArrowRight: 1, ArrowUp: 1 }[e.key]; if (by) { e.preventDefault(); seek((held.current ?? f.status.step) + by * Rules.second) } }
    return <div class={`timeline ${carved('dark', true)}`}><span>{clock(Math.trunc(now / Rules.second))}</span>
        <input type="range" min={0} max={f.length} step={1} value={now} style={{ '--part': now / f.length }} aria-label="Time in the battle" aria-valuetext={clock(Math.trunc(now / Rules.second))} onInput={e => seek(Number(e.currentTarget.value))} onKeyDown={key} />
        <span>{clock(Math.trunc(f.length / Rules.second))}</span></div>
}

// Cards

/** The likely answer has the focus, so that Enter gives it. */
const First = ({ children }: { children: ComponentChildren }) => { const at = useRef<HTMLSpanElement>(null); useEffect(() => { at.current!.querySelector('button')?.focus({ preventScroll: true }) }, []); return <span ref={at} class="first">{children}</span> }
function Cards({ fight: f }: { fight: Fight }) {
    const m = useModel(), stay = () => { m.question = undefined; m.pause() }
    return <>
        {f.isPaused && !f.isDone && !m.question && <div class="over paused"><GamePanel title="Paused"><First><GameButton rank="primary" size={16} work={() => m.pause()}>Go on</GameButton></First></GamePanel></div>}
        {m.question?.is === 'callHome' && <GameDialog title="Call everybody home?" text="The raid ends here. You keep the stars and the loot so far, and all troops that still stand or have not landed." token="troops" escape={stay}>
            <GameButton size={14} work={stay}>Go on fighting</GameButton><First><GameButton rank="danger" size={14} work={() => m.callHome(true)}>End the raid</GameButton></First></GameDialog>}
        {f.isDone && <EndCard fight={f} />}
    </>
}
export function EndCard({ fight: f }: { fight: Fight }) {
    const o = f.battle.outcome, k = f.kind, isHome = isAtHome(k), r = f.report
    const title = isHome ? o.keep ? 'The Keep has fallen' : 'Your village held' : o.stars === 3 ? 'Everything has fallen' : o.isWin ? 'Won' : 'Not this time'
    const fact = (name: string, isDown: boolean) => <span class="chip">{name}<span class={isDown ? 'down' : undefined}><Glyph kind={isDown ? 'check' : 'minus'} size={11} /></span></span>
    return <div class="over end" role="dialog" aria-label={title}><GamePanel title={title} stuff={(isHome ? o.keep : !o.isWin) ? 'brick' : 'sea'}><div class="end-body" data-two={r ? '' : undefined}>
        <div class="end-stars">{isHome ? <div class="end-home"><Coin token="defence" size={56} /><p>The raiders brought down {o.share} percent.</p></div>
            : <><BigStars count={o.stars} /><div class="chips" role="img" aria-label={`Keep ${o.keep ? '✓' : '–'}   All defences ${o.defences ? '✓' : '–'}   ${o.share} %`}>{fact('Keep', o.keep)}{fact('All defences', o.defences)}<span class="chip">{o.share} %</span></div></>}</div>
        {r && <Told2 r={r} of={f.battle.setup.army.count} />}
        {k.is === 'lesson' && <p class="end-words">{o.isWin ? Lesson.all[k.n - 1]!.done : 'It did not work out. Read the words again and try another way.'}</p>}
        <EndButtons fight={f} />
    </div></GamePanel></div>
}
function Told2({ r, of }: { r: Report; of: number }) {
    const row = (t: string, v: ComponentChildren) => <div><span>{t}</span>{v}</div>, goods = (g: { stone: number; honey: number }) => <GoodsLine stone={g.stone} honey={g.honey} size={14} />, has = (g: { stone: number; honey: number }) => g.stone > 0 || g.honey > 0
    return <div class="report">{r.isDefence ? <>{has(r.lost) && row('They took', goods(r.lost))}{has(r.gift) && row('The clan gives you', goods(r.gift))}<p>All buildings stand again.</p></>
        : <>{row('Loot', goods(r.won))}{has(r.left) && row('No room for', goods(r.left))}{r.newStars > 0 && row(r.newStars === 1 ? 'Gift for a new star' : `Gift for ${r.newStars} new stars`, goods(r.gift))}{row('Troops back home', <b>{r.home.count} of {of}</b>)}</>}</div>
}
function EndButtons({ fight: f }: { fight: Fight }) {
    const m = useModel(), k = f.kind, b = (words: string, work: () => void) => <GameButton size={14} work={work}>{words}</GameButton>, best = (words: string, work: () => void) => <First><GameButton rank="primary" size={14} work={work}>{words}</GameButton></First>
    const home = () => { m.close(); m.page = 'village' }
    return <div class="choices">{k.is === 'lesson' ? <>{b('Again', () => m.tryAgain())}{k.n < Lesson.all.length ? f.battle.outcome.isWin ? best('Next lesson', () => m.startLesson(k.n + 1)) : <GameButton rank="primary" size={14} work={() => m.startLesson(k.n + 1)}>Next lesson</GameButton> : best('To your village', home)}</>
        : k.is === 'replay' ? <>{b('Watch again', () => m.watchAgain())}{best('Back', () => m.close())}</> : k.is === 'practice' ? <>{b('Again', () => m.tryAgain())}{best('Back to the village', () => m.close())}</>
        : k.is === 'defence' ? <>{b('Watch it again', () => m.watchAgain())}{best('Back to the village', () => m.close())}</> : <>{b('Watch it again', () => m.watchAgain())}{b('Other raids', () => m.close())}{best('To your village', () => { home(); m.panel = 'army' })}</>}</div>
}
/** Three stars, the middle one higher. Those not won are hollows in the wood. */
export const BigStars = ({ count }: { count: number }) => <div class="big-stars" role="img" aria-label={`${count} of 3 stars`}>{[0, 1, 2].map(n => <span key={n} class={n < count ? 'won' : undefined}><Glyph kind="star" size={n === 1 ? 54 : 44} /></span>)}</div>

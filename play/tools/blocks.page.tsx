// All blocks of `GameUI.tsx` on one page, for `tools/blocks.ts`. `#dialog` shows the question over them.
import { render } from 'preact'
import './blocks.page.css'
import { ActionStyle, Board, Carved, Coin, GameButton, GameDialog, GamePanel, Glyph, LevelShield, NamePlaque, Niche, PicturePlate, ResourceBar, RoundButton, TokenArt, WorkBar, type GlyphKind } from '../src/ui/GameUI.tsx'
import { tokens, type Token } from '../src/ui/Tokens.ts'

const no = () => {}, places: [Token, string][] = [['village', 'Village'], ['trade', 'Trade'], ['country', 'Country'], ['raids', 'Raids'], ['battles', 'Battles'], ['learn', 'How to Play'], ['festival', 'Festival'], ['settings', 'Settings']]
const signs: GlyphKind[] = ['plus', 'minus', 'cross', 'wide', 'left', 'right', 'check', 'star', 'starOutline', 'warning', 'bulb', 'lock', 'circle', 'circleCheck', 'square', 'squareCheck']
render(<><div class="all">
    <div class="row">{places.map(([t, n]) => <ActionStyle key={t} token={t} title={n} letters={12} isCurrent={t === 'village'} work={no} />)}<ActionStyle token="troops" title="Troops" count="0/24" isOn work={no} /><ActionStyle token="land" title="Land" isDisabled work={no} /></div>
    <ResourceBar token="crews" have={2} room={2} colors={['#62d6c4', '#1b8f83']} label="Free crews" /><ResourceBar token="stone" have={1180} room={2400} colors={['#dcd5c8', '#948b7d']} label="Stone" /><ResourceBar token="honey" have={1234567} room={2345678} colors={['#ffd25e', '#e08a12']} label="Honey" />
    <NamePlaque land="HOME" name="Birch Vale" line="Keep level 8" level={8} /><LevelShield level={16} tones={['#ec8362', '#98301e']} />
    <Board>Your crews are back from the quarry.</Board>
    <GamePanel title="Build" close={no}><Niche title="Materials"><div class="row"><PicturePlate stuff="clay"><TokenArt token="defence" /></PicturePlate><PicturePlate stuff="teal"><TokenArt token="build" /></PicturePlate><PicturePlate stuff="honey"><TokenArt token="honey" /></PicturePlate></div>
        <WorkBar part={0.45} /><div class="row"><GameButton rank="primary" work={no}>Raise to level 3</GameButton><GameButton work={no}>Move</GameButton><GameButton rank="danger" work={no}>Take down</GameButton><GameButton isDisabled work={no}>Not now</GameButton></div></Niche></GamePanel>
    <Carved class="board"><div class="row">{signs.map(s => <RoundButton key={s} work={no} label={s}><Glyph kind={s} /></RoundButton>)}<RoundButton stuff="clay" work={no} isDisabled><Glyph kind="plus" /></RoundButton></div></Carved>
    <div class="row">{tokens.map(t => <Coin key={t} token={t} size={44} />)}</div>
</div>{location.hash === '#dialog' && <GameDialog title="Enlarge the land?" text="The land grows by two squares on every side. It costs 4,000 stone and cannot be undone." token="land" escape={no}><GameButton rank="primary" work={no}>Enlarge for 4,000</GameButton><GameButton work={no}>Not now</GameButton></GameDialog>}</>, document.getElementById('page')!)
Object.assign(window, { cut: () => {
    // What reaches over the page, or words wider or higher than their place
    const out: string[] = []
    if (document.documentElement.scrollWidth > innerWidth) out.push(`page ${document.documentElement.scrollWidth} > ${innerWidth}`)
    for (const e of document.querySelectorAll<HTMLElement>('button, h2, .inside, .numbers, .words, .said, .title')) if (e.scrollWidth > e.clientWidth + 1 && !e.matches('button.action')) out.push(`${e.className || e.tagName} "${e.textContent}" ${e.scrollWidth} > ${e.clientWidth}`)
    const hand = parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--hand'))
    for (const b of document.querySelectorAll('button')) { const r = b.getBoundingClientRect(); if (r.width < hand - 0.5 || r.height < hand - 0.5) out.push(`small ${b.className} ${r.width} x ${r.height}`) }
    return out
} })

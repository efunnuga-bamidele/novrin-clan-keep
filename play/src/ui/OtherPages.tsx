// Battles to see again, How to Play, and the settings (`OtherPages.swift`).
import type { ComponentChildren } from 'preact'
import { useState } from 'preact/hooks'
import { Lesson } from '../core/Lesson.ts'
import { Help, Kind, Troop } from '../core/Rules.ts'
import type { Entry, Settings } from '../core/Settings.ts'
import { AppModel } from './AppModel.ts'
import { Carved, Coin, Craft, GameButton, GamePage, Niche, PicturePlate, TokenArt, type Stuff } from './GameUI.tsx'
import { keyLines } from './Keys.ts'
import { useModel } from './observe.ts'
import './pages.css'
import { SteadyScroll } from './Shell.tsx'
import { Stars, Thumb, Thumbs, type Wish } from './Thumbs.tsx'
import { CarryQuestion } from './VillagePage.tsx'

/** Battles that can be seen again. */
export function BattlesPage() {
    const m = useModel(), all = m.chronicle.entries
    if (all.length === 0) return <GamePage title="Battles"><SteadyScroll name="Battles"><div class="niche pg-nothing"><Coin token="battles" /><div>
        <h3 class="inked" style={Craft.font(20)}>Every raid is kept, to be seen again.</h3>
        {['Your last twenty battles', 'At one, two or four times the speed', 'Raiders at home, too'].map(t => <p key={t} class="pg-line" style={Craft.font(15, 'semibold')}><TokenArt token="star" size={24} /><span>{t}</span></p>)}
        <GameButton rank="primary" size={16} work={() => { m.page = 'raids' }}>To the raids</GameButton></div></div></SteadyScroll></GamePage>
    return <GamePage title="Battles" note="Your last battles, the newest first."><SteadyScroll name="Battles"><div class="pg-column">{all.map(e => <Row key={e.id} e={e} />)}</div></SteadyScroll></GamePage>
}
/** The day and the hour in the order of the device's region, the words in English as everywhere in the game. */
const region = () => navigator.language.startsWith('en') ? navigator.language : 'en-GB'
const when = (seconds: number) => new Date(seconds * 1000).toLocaleString(region(), { dateStyle: 'medium', timeStyle: 'short' })
function Row({ e }: { e: Entry }) {
    const m = useModel(), title = AppModel.titleOf(e.target), share = e.outcome.share
    return <div class="niche pg-battle" role="group" aria-label={title}>
        <Carved corner={11} lip={3} isGilded class="pg-framed"><Thumb image={Thumbs.village(e.replay.setup.base, AppModel.landOf(e.target), m.isLight, 236)} width="100%" /></Carved>
        <div class="pg-grow"><strong class="inked" style={Craft.font(17)}>{title}</strong><p class="pg-small">{when(e.date)} · {e.replay.setup.army.count} troops</p></div>
        {e.target.is === 'home' ? <span class="pg-held" style={Craft.font(14)}><TokenArt token="defence" size={24} />{e.outcome.keep ? 'The Keep fell' : 'Held'}</span> : <Stars count={e.outcome.stars} size={19} />}
        <div class="pg-share" role="img" aria-label={`${share} percent brought down`}><span style={{ width: `${share}%` }} /><b class="inked">{share} %</b></div>
        <GameButton isDisabled={!e.replay.isCurrent} label={`Watch ${title}`} help={e.replay.isCurrent ? 'See it again' : 'Fought by older rules'} work={() => m.watch(e)}>Watch</GameButton>
    </div>
}

const rules = ['Troops land on the grass outside the white line.', 'They choose their target themselves: the nearest building, or what they like best.', 'Walkers go round walls when the way round is short. Otherwise they break through.', 'A star each for the Keep, for all defences and for everything. One star is a win.', 'It lasts at most two and a half minutes. Whoever still stands comes home.', 'Leave in the middle, and the raid waits for you.']
const village = ['Quarries bring stone, hives bring honey, also while the app is closed, for up to eight hours.', 'Raids bring more. What finds no room in your stores is left there.', 'Two crews raise buildings. In Settings, waiting can be switched off.', 'Build as many of a kind as you can pay for. Beyond what your Keep provides for, each one costs more.', 'Selling brings back half the plain price, a wall all of it. “Land” buys more room.', 'Moving costs nothing. “Plan” lets you try a whole layout first.', 'Raiders come only while you play, and only from Keep level 2.', 'Nothing is ever lost because you were away.']
const life = (isTouch: boolean) => ['Houses bring people. People do the work, eat and like it pleasant: food of many kinds, water, parks, a school and a hospital.', 'Glad people work faster, and so do power, tools and schooling. Nobody starves and nobody leaves.', 'Materials go from one place to the next: clay to bricks, iron and coal to steel, wool to cloth.', 'With enough people and the right buildings your fortress becomes a village, a town, a city and a country. Each age brings coins and room for one more law.', `${isTouch ? 'The bar with people, joy and coins' : 'V'} shows life in your village: what is missing, and your laws.`]
const trade = (isTouch: boolean) => [`Draw water, roads and rails with ${isTouch ? 'your finger' : 'the mouse'}: Build, Water and roads. Over water a road becomes a bridge.`, 'A Depot, a Harbour and a Station need their way to the edge of the land. An Airfield needs none.', 'At the Market you sell and buy for coins. The more at once, the worse the price.', 'Send carts, boats, trains or aircraft to villages you have beaten: they pay well for what they lack.', 'On the Country page you found six more places. Joined to your village, they send what they make.']
/** With fingers what `Hands` does; else the mouse, and every key of the table. */
export const waysToPlay = (isTouch: boolean, kind: 'desktop' | 'android' = 'desktop'): readonly (readonly [string, string])[] => isTouch
    ? [['One finger', 'Moves the field. With a building or a wall in your hand it drags or draws'], ['Two fingers', 'Apart and together: larger, smaller. Turned: the view turns, to see what stands behind'], ['Tap', 'Chooses a building, puts it down, lands a troop']]
    : [['Mouse', 'Drag to move the field, click to choose, put or land'], ['Wheel', 'Larger, smaller. On a touchpad two fingers move the field, a pinch makes it larger'],
        ...keyLines.filter(l => !l.isDesktop || kind === 'desktop').map(l => [l.name ?? l.caps.map(c => c.cap).join(', '), l.what] as const)]
const ofDefence = [...Kind.allCases.filter(Kind.isDefence), ...(['wall', 'fence', 'mine'] as const).filter(k => !Kind.isDefence(k))]

/** Four small battles, and everything there is to know about buildings and troops. */
export function LearnPage() {
    const m = useModel()
    return <GamePage title="How to Play" note="Four short battles show everything. They cost nothing."><SteadyScroll name="How to Play"><div class="pg-column" style={{ maxWidth: '1120px' }}>
        <div class="pg-lessons">{Lesson.all.map(l => <button key={l.id} type="button" class="carved timber gilded pg-lesson" aria-label={`Lesson ${l.id}: ${l.title}`} onClick={() => m.startLesson(l.id)}>
            <span><Thumb image={Thumbs.village(l.setup.base, 'shore', m.isLight, 420)} width="100%" /><span class="pg-title" style={Craft.font(13.5)}><i>{l.id}</i><span>{l.title}</span></span></span></button>)}</div>
        <div class="pg-two"><Lines title="Rules of a battle" all={rules} /><Lines title="Your village" all={village} /><Lines title="People and materials" all={life(m.isTouch)} /><Lines title="Ways, trade and country" all={trade(m.isTouch)} /></div>
        <Niche title="Troops"><div class="pg-two">{Troop.allCases.map(t => <Fact key={t} image={Thumbs.troop(t)} stuff={Craft.ofTroop(t)} name={Troop.name(t)} all={[`Goes for: ${Troop.goesFor(t)}. ${Troop.strong(t)}`, `Weak: ${Troop.weak(t)}`]} isNear />)}</div></Niche>
        <Niche title="Helps"><div class="pg-two">{Help.allCases.map(h => <Fact key={h} image={Thumbs.help(h)} stuff="honey" name={Help.name(h)} all={[Help.about(h)]} />)}</div></Niche>
        <Niche title="Defences"><div class="pg-two">{ofDefence.map(k => <Fact key={k} image={Thumbs.building(k, 3)} stuff={Craft.ofKind(k)} name={Kind.name(k)} all={[Kind.about(k)]} />)}</div></Niche>
        <Niche title={m.isTouch ? 'Your fingers' : 'Mouse and keys'}>{waysToPlay(m.isTouch, m.shell.kind).map(([k, what]) => <div key={k} class="pg-key"><Carved stuff="stone" corner={8} lip={3}><b style={Craft.font(12)}>{k}</b></Carved><span style={Craft.font(13, 'semibold')}>{what}</span></div>)}</Niche>
    </div></SteadyScroll></GamePage>
}
const Lines = ({ title, all }: { title: string; all: readonly string[] }) => <Niche title={title}>{all.map(t => <p key={t} class="pg-line" style={Craft.font(13, 'semibold')}><TokenArt token="star" size={16} /><span>{t}</span></p>)}</Niche>
const Fact = ({ image, stuff, name, all, isNear }: { image: Wish; stuff: Stuff; name: string; all: readonly string[]; isNear?: boolean }) =>
    <div class="pg-fact"><div class={isNear ? 'pg-plate near' : 'pg-plate'}><PicturePlate stuff={stuff}><Thumb image={image} height={46} width={52} /></PicturePlate></div><div><strong style={Craft.font(14.5)}>{name}</strong>{all.map(t => <p key={t} class="pg-small">{t}</p>)}</div></div>

type Flag = { [K in keyof Settings]: Settings[K] extends boolean ? K : never }[keyof Settings]
export function SettingsPage() {
    const m = useModel(), s = m.settings
    const flag = (key: Flag, name: string, note?: string) => <Setting name={name} {...(note ? { note } : {})}><button type="button" class="pg-switch" role="switch" aria-checked={s[key]} aria-label={name} onClick={() => m.change(x => { x[key] = !x[key] })}><span /></button></Setting>
    return <GamePage title="Settings"><SteadyScroll name="Settings"><div class="pg-column" style={{ maxWidth: '820px' }}>
        <Niche title="Game">
            {flag('hasTimes', 'Building takes time', 'Some seconds, two and a half minutes at most. Off: everything is ready at once.')}
            {flag('hasRaiders', 'Raiders come by themselves', 'Now and then, only while you play. You may always send them away.')}
            {flag('showsElder', 'The Elder’s advice', 'One sensible next step, below the village.')}
            {flag('hasLife', 'Life in the streets', 'People, animals and carts go about. Off: the village stands still and the device rests.')}
            {flag('showsReach', 'Show how far defences reach', 'During the whole battle, not only before it.')}
        </Niche>
        <Niche title="Light"><Setting name="Day or evening" note="In the evening the windows are lit."><div class="pg-choice" role="radiogroup" aria-label="Light">
            {([['system', 'As the device'], ['light', 'Day'], ['dark', 'Evening']] as const).map(([v, name]) => <label key={v}><input type="radio" name="light" checked={s.light === v} onChange={() => m.change(x => { x.light = v })} /><span>{name}</span></label>)}</div></Setting></Niche>
        <Niche title="Sound">{flag('hasSound', 'Sounds')}<Setting name="Volume"><input class="pg-volume" type="range" min="0" max="1" step="0.05" aria-label="Volume" disabled={!s.hasSound} value={s.volume} onInput={e => { const v = Number(e.currentTarget.value); m.change(x => { x.volume = v }) }} onChange={() => m.sound('build')} /></Setting></Niche>
        <Niche title="Your village">
            <Setting name="Carry it to another device" note="Export writes your village, its battles and these settings into a file. Import reads such a file, and asks before it takes the place of your village here."><div class="pg-buttons"><GameButton isDisabled={m.isCarrying} work={() => { void m.exportVillage() }}>Export village</GameButton><GameButton isDisabled={m.isCarrying} work={() => { void m.importVillage() }}>Import village</GameButton></div></Setting>
            <p class="pg-small pg-mac">From a Mac: close the game there first. In the Finder choose Go, Go to Folder, and open “~/Library/Application Support/Novrin Clan Keep”. Copy the file “village.json” to this device, never move it, and import it here as it is.</p>
        </Niche>
        <About />
        <CarryQuestion />
    </div></SteadyScroll></GamePage>
}
function About() {
    const m = useModel(), [text, setText] = useState('')
    const show = async () => { if (text) { setText(''); return } const r = await fetch('/licences.txt'); setText(r.ok ? await r.text() : 'The list could not be read.') }
    return <Niche title="About"><Setting name={`Novrin Clan Keep ${m.shell.version}`} note="The game sends nothing to anybody, and plays without the internet. The drawing and the pages use open-source parts of others."><GameButton work={() => void show()}>{text ? 'Close the list' : 'Show their licences'}</GameButton></Setting>
        {text && <pre class="pg-licences" tabIndex={0}>{text}</pre>}</Niche>
}
const Setting = ({ name, note, children }: { name: string; note?: string; children: ComponentChildren }) => <div class="pg-setting"><div class="pg-grow"><strong style={Craft.font(14)}>{name}</strong>{note && <p class="pg-small">{note}</p>}</div>{children}</div>

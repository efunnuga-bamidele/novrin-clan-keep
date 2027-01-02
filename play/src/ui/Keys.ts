// Every key in one table: the page does what it says, and How to Play is written from it. The Mac has the same keys in its menu; Windows shows none.
import type { Help } from '../core/Rules.ts'
import { type AppModel, menu, type Panel, sameBase } from './AppModel.ts'
import { Slots } from './Lists.ts'

/** `cap`: as it is written on the key. `keys`: as `pressed` names them. */
export interface Cap {
    readonly cap: string
    readonly keys: readonly string[]
    readonly can?: (m: AppModel, key: string) => boolean
    /** Without: the field takes the key itself (`FieldView`, `AppModel.key`), Esc the page (`Shell`), F11 the window. */
    readonly work?: (m: AppModel, key: string) => void
    /** It goes on while the key is held. */
    readonly repeats?: boolean
}
/** One line of How to Play. `name`: where the caps are not simply put in a row. */
export interface KeyLine { readonly caps: readonly Cap[]; readonly what: string; readonly name?: string; readonly isDesktop?: boolean }

const isHome = (m: AppModel): boolean => m.page === 'village' && !m.shownBattle && !m.plan && !m.areRaidersNear
const isPlan = (m: AppModel): boolean => m.page === 'village' && !m.shownBattle && m.plan !== undefined
const isField = (m: AppModel): boolean => m.page === 'village' || m.shownBattle !== undefined
const isGoing = (m: AppModel): boolean => m.shownBattle?.isDone === false
const list = (cap: string, p: Panel, can = isHome): Cap => ({ cap, keys: [cap.toLowerCase()], can, work: m => { m.panel = m.panel === p ? undefined : p } })
const help = (cap: string, h: Help): Cap => ({ cap, keys: [cap.toLowerCase()], can: m => isGoing(m) && m.shownBattle!.isLive && m.shownBattle!.battle.setup.army.get(h) > 0, work: m => m.chooseFighter({ is: 'help', help: h }) })
const fighter = (cap: string, keys: readonly string[]): Cap => ({ cap, keys, can: (m, k) => isGoing(m) && m.shownBattle!.isLive && slot(m, k) !== undefined, work: (m, k) => { const c = slot(m, k); if (c) m.chooseFighter(c) } })
const slot = (m: AppModel, k: string) => Slots.choice('1234567890-'.indexOf(k) + 1, m.shownBattle!.battle.setup.army)
const zoom = (cap: string, keys: readonly string[], by: number): Cap => ({ cap, keys, can: isField, work: m => m.field.zoom(by), repeats: true })
const turn = (cap: string, by: number): Cap => ({ cap, keys: [cap], can: isField, work: m => m.turnView(by) })
const village = (cap: string, key: string, by: number): Cap => ({ cap, keys: [key], can: m => m.page === 'raids' && !m.shownBattle, work: m => m.nextTarget(by) })
const pages = menu.map(p => ({ key: `ctrl+${p.key}`, page: p.page, name: p.name })), go = (m: AppModel, k: string): void => { const p = pages.find(p => p.key === k); if (p) m.page = p.page }
const numbered = pages.filter(p => /\d$/.test(p.key)).map(p => p.key)

/** In the order of the Mac's page; then what there stands in the menu only. */
export const keyLines: readonly KeyLine[] = [
    { caps: [{ cap: 'Arrows', keys: ['arrowleft', 'arrowright', 'arrowup', 'arrowdown'] }, { cap: 'Enter', keys: ['enter'] }], what: 'Move a place over the field; choose, put or land there' },
    { caps: [{ cap: 'Tab', keys: ['tab'] }], what: 'The next building' },
    { caps: [fighter('1 to 9', [...'123456789']), fighter('0', ['0']), fighter('-', ['-'])], what: 'Choose a troop, in the order of the bar' },
    { caps: [help('D', 'balm'), help('F', 'ward'), help('G', 'roots')], what: 'Choose Balm, Ward, Roots' },
    { caps: [{ cap: 'Space', keys: [' ', 'p'], can: m => m.canPause, work: m => m.pause() }, { cap: 'X', keys: ['x'], can: isGoing, work: m => { const s = m.shownBattle!.speed; m.setSpeed(s === 4 ? 1 : s * 2) } }, { cap: 'H', keys: ['h'], can: isGoing, work: m => m.callHome() }], name: 'Space or P, X, H', what: 'Pause and go on; speed; call home' },
    { caps: [list('B', 'build'), list('T', 'army'), list('S', 'smithy', m => isHome(m) && m.realm.levelOf('smithy') > 0), list('V', 'life'), { cap: 'L', keys: ['l'], can: isHome, work: m => m.startPlan() }], what: 'Build, troops, Smithy, village life, plan. In a list: arrows, Enter, Delete' },
    { caps: [{ cap: 'R', keys: ['r'], can: m => isHome(m) && m.picked !== undefined, work: m => m.raisePicked() }, { cap: 'M', keys: ['m'], can: m => isHome(m) && m.pickedBuilding !== undefined, work: m => m.movePicked() }, { cap: 'Delete', keys: ['delete', 'backspace'], can: m => isHome(m) && m.picked !== undefined, work: m => m.sellPicked() }], what: 'Raise, move or sell the chosen building' },
    { caps: [{ cap: 'N', keys: ['n'], can: isHome, work: m => m.askLand() }], what: 'More land' },
    { caps: [{ cap: 'E', keys: ['e'], can: m => isHome(m) && m.realm.advice.what.is !== 'wait', work: m => m.follow(m.realm.advice.what) }], what: 'Follow the Elder’s advice' },
    { caps: [zoom('+', ['+', '='], 1.25), zoom('_', ['_'], 0.8)], what: 'Larger, smaller' },
    { caps: [turn(',', -1), turn('.', 1)], name: ', and .', what: 'Turn the view, to see what stands behind' },
    { caps: [{ cap: 'Esc', keys: ['escape'] }], what: 'Put away, close, leave' },
    { caps: [{ cap: 'A', keys: ['a'], can: m => isHome(m) && !m.realm.last.isEmpty && !m.isRaidOn, work: m => m.trainAgain() }], what: 'Same army as last time' },
    { caps: [{ cap: 'W', keys: ['w'], can: isPlan, work: m => m.planWalls(!m.plan!.isWalls) }, { cap: 'K', keys: ['k'], can: m => isPlan(m) && m.plan!.base.walls.size > 0, work: m => m.planTakeAllWalls() }, { cap: 'U', keys: ['u'], can: m => isPlan(m) && !sameBase(m.plan!.base, m.plan!.start), work: m => m.endPlan(true) }], what: 'In a plan: buildings or walls; take up all walls; use it' },
    { caps: [{ cap: 'Ctrl+Z', keys: ['ctrl+z'], can: m => isPlan(m) && m.plan!.undo.length > 0, work: m => m.planUndo() }], what: 'In a plan: one step back' },
    { caps: [{ cap: 'Ctrl+Shift+Z', keys: ['ctrl+shift+z'], can: m => isPlan(m) && m.plan!.redo.length > 0, work: m => m.planRedo() }], what: 'In a plan: one step forth' },
    { caps: [{ cap: 'O', keys: ['o'], can: m => m.troubles.length > 0, work: m => m.closeTrouble() }], what: 'Close the message' },
    { caps: [{ cap: `Ctrl+1 to ${numbered.length}`, keys: numbered, work: go }], what: pages.filter(p => numbered.includes(p.key)).map(p => p.name).join(', ') },
    { caps: [{ cap: 'Ctrl+,', keys: ['ctrl+,'], work: go }], what: 'Settings' },
    { caps: [village('Ctrl+Left', 'ctrl+arrowleft', -1)], what: 'On the page Raids: the previous village' },
    { caps: [village('Ctrl+Right', 'ctrl+arrowright', 1)], what: 'On the page Raids: the next village' },
    { caps: [zoom('Ctrl++', ['ctrl++', 'ctrl+='], 1.3), zoom('Ctrl+-', ['ctrl+-'], 1 / 1.3)], what: 'Larger, smaller' },
    { caps: [{ cap: 'Ctrl+0', keys: ['ctrl+0'], can: isField, work: m => m.field.fit() }], what: 'Show everything' },
    { caps: [{ cap: 'F11', keys: ['f11'] }], what: 'Full screen', isDesktop: true },
]
const caps = new Map(keyLines.flatMap(l => l.caps.flatMap(c => c.keys.map(k => [k, c] as const))))

/** Shift belongs to the name only with letters: + and _ need it on most keyboards. */
function pressed(e: KeyboardEvent): string {
    const k = e.key.toLowerCase()
    return `${e.ctrlKey || e.metaKey ? 'ctrl+' : ''}${e.shiftKey && /^\p{L}$/u.test(k) ? 'shift+' : ''}${k}`
}
/** True: the key did something. */
export function pressKey(m: AppModel, e: KeyboardEvent): boolean {
    if (e.defaultPrevented || e.altKey || m.question) return false
    const k = pressed(e), c = caps.get(k), on = e.target as Element | null
    if (!c?.work || (e.repeat && !c.repeats)) return false
    // While somebody types, keys belong to the text; Space presses the button that has the focus
    if (on?.closest?.(`input:not([type="range"], [type="radio"]), textarea, dialog${k === ' ' ? ', button, input' : ''}`)) return false
    if (c.can && !c.can(m, k)) return false
    c.work(m, k)
    return true
}

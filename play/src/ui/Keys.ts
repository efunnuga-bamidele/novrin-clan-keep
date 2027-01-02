import type { AppModel, Panel } from './AppModel.ts'

/** The Mac's menu, as far as the hints on the buttons name its keys: Windows and Android show no menu. The field, the battle bar and the raids page take theirs themselves. True: the key did something. */
export function menuKey(m: AppModel, e: KeyboardEvent): boolean {
    if (e.defaultPrevented || e.repeat || e.altKey || m.question || m.page !== 'village' || m.shownBattle) return false
    // While somebody types, letters belong to the text
    if ((e.target as Element | null)?.closest?.('input, textarea, dialog')) return false
    const k = e.key.toLowerCase(), plan = m.plan, when = (is: boolean, work: () => void) => { if (is) work(); return is }
    if (e.ctrlKey || e.metaKey) return k === 'z' && plan !== undefined && (e.shiftKey ? when(plan.redo.length > 0, () => m.planRedo()) : when(plan.undo.length > 0, () => m.planUndo()))
    if (e.shiftKey) return false
    if (plan) return k === 'k' && when(plan.base.walls.size > 0, () => m.planTakeAllWalls())
    if (m.areRaidersNear) return false
    const r = m.realm, list = (p: Panel) => { m.panel = m.panel === p ? undefined : p; return true }
    switch (k) {
        case 'b': return list('build')
        case 't': return list('army')
        case 's': return r.levelOf('smithy') > 0 && list('smithy')
        case 'a': return when(!r.last.isEmpty && !m.isRaidOn, () => m.trainAgain())
        case 'r': return when(m.picked !== undefined, () => m.raisePicked())
        case 'm': return when(m.picked?.is === 'building', () => m.movePicked())
        case 'delete': case 'backspace': return when(m.picked !== undefined, () => m.sellPicked())
        case 'n': m.askLand(); return true
        case 'l': m.startPlan(); return true
        case 'e': return when(r.advice.what.is !== 'wait', () => m.follow(r.advice.what))
    }
    return false
}

// Which shape the window gets. No page is needed, so tests can read it.
import type { Room, Sides } from '../view/Camera.ts'

/** `wide` is the Mac's. `open` is an unfolded phone or a tablet, `lying` and `narrow` a phone. */
export type Layout = 'wide' | 'open' | 'lying' | 'narrow'
/** For the points that nothing covers: without camera hole and gesture bar. */
export function layoutOf(width: number, height: number): Layout {
    // An unfolded phone on its side is over 900 wide, but nearly square
    if (width >= 900 && height >= 480 && !(width < 1100 && width < height * 1.25)) return 'wide'
    if (Math.min(width, height) >= 600) return 'open'
    return width > height ? 'lying' : 'narrow'
}
/** The places stand at the left edge; otherwise below. */
export const hasRail = (l: Layout, width: number, height: number): boolean => l === 'wide' || l === 'lying' || l === 'open' && width > height

export interface Bar { /** The side of a button. */ side: number; /** How many places stand in the bar; the others are behind "More", which takes one more button. */ shown: number }
/** The buttons of `count` places along an edge of `length` points. */
export function barOf(l: Layout, length: number, count: number): Bar {
    const gap = l === 'wide' ? 7 : 6, rest = length - 12, sides = (n: number) => Math.floor((rest - gap * (n - 1)) / n), [least, most] = l === 'wide' ? [52, 66] : l === 'open' ? [56, 64] : [48, 62]
    // A thumb wants few and large ones
    const limit = l === 'narrow' || l === 'lying' ? 5 : count
    if (count <= limit && sides(count) >= least) return { side: Math.min(most, sides(count)), shown: count }
    const buttons = Math.max(2, Math.min(limit, Math.floor((rest + gap) / (least + gap))))
    return { side: Math.max(44, Math.min(most, sides(buttons))), shown: buttons - 1 }
}
/** How large letters are drawn when the system asks for `asked` times their size. */
export const lettersOf = (asked: number): number => Number.isFinite(asked) && asked > 0 ? Math.round(Math.min(1.3, Math.max(0.9, asked)) * 100) / 100 : 1

export interface Box { left: number; top: number; right: number; bottom: number }
/** What the things over the field leave free of it. Each belongs to one edge. The land is a diamond twice as wide as high, so what stands far from the middle of its edge takes less of it. */
export function roomOf(field: Box, covers: readonly { side: keyof Sides; box: Box }[]): Room {
    const whole: Sides = { top: 0, right: 0, bottom: 0, left: 0 }, one = { ...whole }, mid = { x: (field.left + field.right) / 2, y: (field.top + field.bottom) / 2 }
    for (const { side, box: b } of covers) {
        if (b.right <= b.left || b.bottom <= b.top || b.right <= field.left || b.left >= field.right || b.bottom <= field.top || b.top >= field.bottom) continue
        const isLevel = side === 'top' || side === 'bottom', far = isLevel ? Math.max(0, b.left - mid.x, mid.x - b.right) / 2 : Math.max(0, b.top - mid.y, mid.y - b.bottom) * 2
        const deep = side === 'top' ? b.bottom - field.top : side === 'bottom' ? field.bottom - b.top : side === 'left' ? b.right - field.left : field.right - b.left
        one[side] = Math.max(one[side], deep); whole[side] = Math.max(whole[side], deep - far)
    }
    return { whole, one }
}

// Which shape the window gets. No page is needed, so tests can read it.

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

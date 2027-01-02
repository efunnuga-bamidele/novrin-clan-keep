// How pictures are cut out of their sheets, and how large they are then. Needs no PixiJS, so the kitchen's worker can use it.
import type { Sprite } from './types.ts'

/** In points round the zero point of the drawing; y goes down. */
export interface Box { x: number; y: number; width: number; height: number }
/** 1: as rendered, 3 pixels to a point; 2 and 4: the half and the quarter of it. */
export type Shrink = 1 | 2 | 4
/** The smallest copy that is as good as the whole one at this sharpness (pixels of the screen to a point): what a smaller one shows is what the graphics card takes from the larger one's smaller copies. */
export const shrinkFor = (sharpness: number): Shrink => sharpness <= 0.75 ? 4 : sharpness <= 1.5 ? 2 : 1
/** Where a sprite lies in its cut-out. Its place in the sheet is kept within blocks of four, so that halves are made of the same pixels as in the sheet's smaller copies. */
export function cutOf(s: Sprite, shrink: Shrink): { left: number; top: number; width: number; height: number; frame: Box } {
    const left = s.x % 4, top = s.y % 4, up = (n: number) => Math.ceil(n / 4) * 4 / shrink
    return { left, top, width: up(left + s.w), height: up(top + s.h), frame: { x: left / shrink, y: top / shrink, width: s.w / shrink, height: s.h / shrink } }
}
/** Graphics memory of a cut-out with its smaller copies. */
export const bytesOf = (s: Sprite, shrink: Shrink): number => { const c = cutOf(s, shrink); return Math.round(c.width * c.height * 4 * 4 / 3) }

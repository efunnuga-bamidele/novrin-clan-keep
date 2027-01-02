// The few names that the pictures and the ground need of the core; the same names and cases as in Swift, so the core's own types fit.
export type Land = 'shore' | 'vale' | 'moor' | 'cliffs' | 'fells'

/** Where one picture lies in its sheet, in pixels from the upper left. `ax`, `ay`: the zero point of the field's drawing, from the lower left of the picture. */
export interface Sprite { sheet: number; x: number; y: number; w: number; h: number; ax: number; ay: number; /** Squares along one side; 0 for what stands on a point. */ size: number }
export interface ArtIndex {
    /** Pixels to a point of the drawings. */
    scale: number
    sheets: string[]
    sprites: Record<string, Sprite>
    /** The light of lamps and windows in the evening, at a third of the size. */
    glows: Record<string, Sprite>
    /** What other lands change: red is grass, green the plot, blue the shadow that only the plot throws. */
    turfs?: Record<string, Sprite>
}

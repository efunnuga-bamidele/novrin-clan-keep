// Stands in for `src/ui/Thumbs.tsx` until that is merged: `rootDirs` in `tsconfig.json` and `tools/pages.ts` take the real file as soon as it is there. Then this folder can go.
import type { Base } from '../../src/core/Base.ts'
import type { Help, Kind, Troop } from '../../src/core/Rules.ts'
import type { Land } from '../../src/core/Campaign.ts'
import { Glyph, TokenArt } from '../../src/ui/GameUI.tsx'
export interface Wish { readonly key: string; readonly width: number; readonly height: number }
const one = (key: string, width = 66, height = 60): Wish => ({ key, width, height })
export const Thumbs = { building: (k: Kind, level: number) => one(`b ${k} ${level}`), troop: (t: Troop) => one(`t ${t}`), help: (h: Help) => one(`h ${h}`), village: (_b: Base, land: Land, isLight: boolean, width = 520) => one(`v ${land} ${isLight}`, width, width * 0.58) }
export const Thumb = ({ image, width, height }: { image: Wish; width?: number | string; height?: number | string }) => <span class="thumb" aria-hidden="true" style={{ display: 'block', background: '#7fb043', borderRadius: 6, width: width ?? image.width, height: height ?? 'auto', aspectRatio: `${image.width} / ${image.height}` }} />
export const Stars = ({ count, size = 13 }: { count: number; size?: number }) => <span class="stars" role="img" aria-label={`${count} of 3 stars`} style={{ display: 'inline-flex' }}>{[0, 1, 2].map(n => <Glyph key={n} kind={n < count ? 'star' : 'starOutline'} size={size} />)}</span>
export const GoodsLine = ({ stone, honey, size = 13 }: { stone?: number; honey?: number; size?: number }) => <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: `calc(${size}px * var(--letters))` }}><TokenArt token="stone" size={size * 1.3} />{stone}<TokenArt token="honey" size={size * 1.3} />{honey}</span>

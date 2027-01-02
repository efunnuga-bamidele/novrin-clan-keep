// The small pictures in the pages, stars and prices (`Thumbs.swift`). `Thumbs.begin` comes once before the first page.
// A canvas and not an `<img>` with a blob: nothing has to be packed in the worker and unpacked again, and a picture that is kept stands there in the same frame.
import type { ComponentChildren, CSSProperties } from 'preact'
import { useLayoutEffect, useRef } from 'preact/hooks'
import type { Price } from '../core/Rules.ts'
import type { Realm } from '../core/Realm.ts'
import { Glyph, TokenArt, type Token } from './GameUI.tsx'
import type { Wish } from './ThumbStore.ts'
import { Thumbs, time as timeText } from './Wishes.ts'
import './thumbs.css'

export { Thumbs, time } from './Wishes.ts'
export type { Wish } from './ThumbStore.ts'

/**
 * The place of a small picture, as large before it comes as after: in its own size but never wider than what is round it, or in `width` and `height` (points or CSS lengths), where it fits whole.
 * `alt`: what it shows, for those who listen; leave it out where the words stand beside it.
 */
export function Thumb({ image, alt, width, height, class: more, style }: { image: Wish; alt?: string; width?: number | string; height?: number | string; class?: string; style?: CSSProperties }) {
    const place = useRef<HTMLCanvasElement>(null)
    useLayoutEffect(() => {
        const c = place.current!, g = c.getContext('2d')!, size = (w: number, h: number) => { c.width = w; c.height = h }
        let isThere = false
        const leave = Thumbs.store.want(image, i => { isThere = true; size(i.width, i.height); g.drawImage(i, 0, 0) })
        if (!isThere) { size(image.width * 2, image.height * 2); if (image.ground) { g.fillStyle = `rgb(${image.ground.map(v => v * 255).join(' ')})`; g.fillRect(0, 0, c.width, c.height) } }
        return leave
    }, [image.key])
    return <canvas ref={place} class={more ? `thumb ${more}` : 'thumb'} {...(alt ? { role: 'img', 'aria-label': alt } : { 'aria-hidden': true })}
        style={{ width: css(width ?? (height === undefined ? image.width : 'auto')), height: css(height ?? 'auto'), aspectRatio: `${image.width} / ${image.height}`, ...style }} />
}

/** Preact 11 writes numbers as they are, without `px`. */
function css(v: number | string): string { return typeof v === 'number' ? `${v}px` : v }

/** Stars that were won and those that were not: filled or only drawn round. */
export function Stars({ count, size = 13 }: { count: number; size?: number }) {
    return <span class="stars" role="img" aria-label={`${count} of 3 stars`} style={{ gap: css(size * 0.18) }}>{[0, 1, 2].map(n => <span key={n} class={n < count ? 'won' : undefined}><Glyph kind={n < count ? 'star' : 'starOutline'} size={size} /></span>)}</span>
}
/** Stone, honey and seconds with their signs. What is short is yellow and underlined. */
export function GoodsLine({ stone, honey, time, isShort, size = 13 }: { stone?: number; honey?: number; time?: number; isShort?: { stone?: boolean; honey?: boolean }; size?: number }) {
    const one = (token: Token, words: string, text: ComponentChildren, isShort = false) => <span role="img" aria-label={words}><TokenArt token={token} /><span class={isShort ? 'short' : undefined}>{text}</span></span>
    return <span class="goods-line" style={{ fontSize: `calc(${size}px * var(--letters))` }}>
        {stone !== undefined && one('stone', `${stone} stone`, stone.toLocaleString('en'), isShort?.stone)}
        {honey !== undefined && one('honey', `${honey} honey`, honey.toLocaleString('en'), isShort?.honey)}
        {time !== undefined && time > 0 && one('time', `${time} seconds`, timeText(time))}
    </span>
}
/** What something costs, and what of it is missing (`Kind.Price.view`). Other goods have their own line on the cards. */
export const price = (p: Price, r: Pick<Realm, 'stone' | 'honey'>, hasTimes = true, size = 13) =>
    <GoodsLine stone={p.stone > 0 ? p.stone : undefined} honey={p.honey > 0 ? p.honey : undefined} time={hasTimes ? p.time : undefined} isShort={{ stone: r.stone < p.stone, honey: r.honey < p.honey }} size={size} />

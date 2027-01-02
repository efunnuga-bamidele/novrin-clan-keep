// `FieldView` of `Field.swift`: the field in the page with its camera, pointers, keys and the elements for TalkBack and Narrator. What a tap means is the page's business.
import 'pixi.js/unsafe-eval'
import { Application, Container, Graphics, GraphicsContext, RenderTexture, Sprite } from 'pixi.js'
import { share, type Art } from './Art.ts'
import { Awake } from './Awake.ts'
import { Camera, type Room } from './Camera.ts'
import { Field, type FieldLook } from './Field.ts'
import { Hands, wheel } from './Hands.ts'
import { Pace } from './Pace.ts'
import { drawnBy, isDrawnSoftly, isSoft, softPour } from './Soft.ts'
import type { Point } from './View.ts'
import type { Grounds } from './ground/Grounds.ts'
import type { Land } from './types.ts'

/** A place a screen reader can go to and press. */
export interface FieldPlace { id: string; words: string; x: number; y: number; size: number; isOn?: boolean }
export type FieldKey = { arrow: [number, number] } | { tab: number } | { number: number } | 'enter' | 'space' | 'escape' | 'delete'
const now = (): number => performance.now() / 1000

/**
 * Has the two programs built that draw everything: one for pictures and small shapes, one for large shapes such as the circles of a battle.
 * Without a graphics card each takes seconds, and the second came due only in the midst of the first battle.
 */
function prepare(app: Application): void {
    const all = new Container(), large = new GraphicsContext().rect(0, 0, 1, 1).fill(0xffffff)
    large.batchMode = 'no-batch'
    all.addChild(new Graphics().rect(0, 0, 1, 1).fill(0xffffff), new Graphics(large))
    app.renderer.render({ container: all }); all.destroy({ children: true }); large.destroy()
}
export class FieldView {
    readonly field: Field
    readonly camera = new Camera()
    /** Squares of the land. `press` must not build yet: `onDrop` may follow instead of `onRelease`, and then nothing may be left of what was begun. */
    onPress: (x: number, y: number) => 'pan' | 'hold' = () => 'pan'
    onDrag: (x: number, y: number) => void = () => {}
    onRelease: (x: number, y: number, isTap: boolean) => void = () => {}
    onDrop: () => void = () => {}
    onHover: (x: number, y: number) => void = () => {}
    /** True: it was used. */
    onKey: (key: FieldKey) => boolean = () => false
    /** A quarter turn is wanted: 1 clockwise, -1 the other way. */
    onTurn: (quarters: number) => void = () => {}
    onSight: (sight: Camera['sight']) => void = () => {}
    /** Arrows move through cards or time just now, not over the field. */
    takesRows: () => boolean = () => false
    places: () => FieldPlace[] = () => []
    onPlace: (id: string) => void = () => {}
    title: () => string = () => 'Field'
    isCalm: () => boolean = () => matchMedia('(prefers-reduced-motion: reduce)').matches
    /** How many frames were drawn, for tests. */
    frames = 0

    readonly #app: Application; readonly #host: HTMLElement; readonly #list = document.createElement('div'); readonly #buttons = new Map<string, HTMLButtonElement>()
    readonly #hands: Hands; readonly #end = new AbortController(); readonly #sizes: ResizeObserver
    #isBusy = false; readonly #awake = new Awake(); #asked = 0; #last = 0
    #awaited: FieldLook | null = null; #isLate = false; #waiting = 0
    /** Graphics memory for everything together, and what the screen itself takes of it for a pixel. */
    readonly #bound: number; readonly #screen: number; #finest: number; readonly #pace = new Pace(); #focused = 0
    #cover: { sprite: Sprite; since: number } | null = null; #telling = 0

    /** `host` needs a size; the canvas fills it. */
    static async create(host: HTMLElement, art: Art, grounds: Grounds): Promise<FieldView> {
        const app = new Application(), isTouch = matchMedia('(pointer: coarse)').matches, isSlow = isSoft()
        // The page around it is painted by the same processor then
        document.documentElement.classList.toggle('plain', isSlow)
        // The processor takes six times as long for four pixels to a point with smoothed edges
        const finest = isSlow ? 1 : isTouch ? 2 : 4
        await app.init({ width: host.clientWidth || 1, height: host.clientHeight || 1, resolution: Math.min(devicePixelRatio, finest), autoDensity: true, antialias: !isTouch && !isSlow, autoStart: false, sharedTicker: false, preference: 'webgl' })
        prepare(app)
        return new FieldView(host, app, new Field(art, grounds), isTouch, finest)
    }
    private constructor(host: HTMLElement, app: Application, field: Field, isTouch: boolean, finest: number) {
        this.#host = host; this.#app = app; this.field = field
        app.stage.addChild(field.world)
        // The picture on the screen, the one being drawn, and its depth; four of each where edges are smoothed
        this.#bound = isTouch ? 300e6 : 600e6; this.#screen = isTouch ? 12 : 40; this.#finest = finest
        field.art.upload = s => { app.renderer.texture.initSource(s) }; field.art.onWaiting = () => this.wake()
        app.stage.eventMode = 'none'
        const c = app.canvas, signal = this.#end.signal
        c.tabIndex = 0; c.style.touchAction = 'none'; c.style.display = 'block'; c.style.outline = 'none'
        c.setAttribute('role', 'application')
        Object.assign(this.#list.style, { position: 'absolute', inset: '0', overflow: 'hidden', pointerEvents: 'none' }); this.#list.setAttribute('role', 'group')
        host.append(c, this.#list)
        field.onDrawn = () => this.wake()
        field.onTurnable = () => { if (this.#awaited) this.show(this.#awaited) }
        this.#hands = new Hands({
            press: p => this.onPress(...this.camera.ground(p)), drag: p => { this.onDrag(...this.camera.ground(p)); this.wake() }, release: (p, isTap) => this.onRelease(...this.camera.ground(p), isTap),
            drop: () => this.onDrop(), pan: (x, y) => this.#move(() => this.camera.pan(x, y)), zoom: (f, at) => this.zoom(f, at), turn: n => this.onTurn(n),
        })
        const at = (e: MouseEvent): Point => { const r = c.getBoundingClientRect(); return { x: e.clientX - r.left, y: e.clientY - r.top } }
        c.addEventListener('pointerdown', e => { c.focus({ preventScroll: true }); try { c.setPointerCapture(e.pointerId) } catch { /* it is gone already */ } this.#hands.down({ id: e.pointerId, isTouch: e.pointerType === 'touch', button: e.button, at: at(e), time: e.timeStamp / 1000 }) }, { signal })
        c.addEventListener('pointermove', e => { if (this.#hands.isIdle) { if (e.pointerType !== 'touch') this.onHover(...this.camera.ground(at(e))) } else this.#hands.move(e.pointerId, at(e)) }, { signal })
        c.addEventListener('pointerup', e => this.#hands.up(e.pointerId, at(e), e.timeStamp / 1000), { signal })
        c.addEventListener('pointercancel', e => this.#hands.cancel(e.pointerId), { signal })
        c.addEventListener('contextmenu', e => e.preventDefault(), { signal })
        c.addEventListener('wheel', e => { e.preventDefault(); const w = wheel(e); if ('zoom' in w) this.zoom(w.zoom, at(e)); else this.#move(() => this.camera.pan(w.pan.x, w.pan.y)) }, { signal, passive: false })
        c.addEventListener('keydown', e => this.#key(e), { signal })
        c.addEventListener('webglcontextlost', () => field.art.blank(), { signal })
        c.addEventListener('webglcontextrestored', () => { this.#uncover(); field.art.restock(); setTimeout(() => this.wake()) }, { signal })
        document.addEventListener('visibilitychange', () => { if (document.hidden) { cancelAnimationFrame(this.#asked); this.#asked = 0; this.#hands.lose() } else this.wake() }, { signal })
        this.#sizes = new ResizeObserver(() => this.#resize())
        this.#sizes.observe(host)
        this.#watchDensity()
        this.#resize()
    }
    close(): void { this.#end.abort(); this.field.art.upload = null; this.#sizes.disconnect(); cancelAnimationFrame(this.#asked); clearTimeout(this.#waiting); clearTimeout(this.#telling); this.#uncover(); this.#list.remove(); this.#app.destroy({ removeView: true }, { children: true }) }

    // Rest

    /** Something moves, so frames are needed all the time. */
    get isBusy(): boolean { return this.#isBusy }
    set isBusy(v: boolean) { this.#isBusy = v; if (v) this.wake() }
    /** People walk about: frames all the time, but only half as many. */
    get isAlive(): boolean { return this.field.isAlive }
    set isAlive(v: boolean) { this.field.isAlive = v; this.wake() }
    /** Draws for a moment. After that nothing is drawn until the next change. */
    wake(seconds = 0.25): void {
        this.#awake.wake(now(), seconds)
        if (this.#asked === 0 && !document.hidden) { this.#last = 0; this.#asked = requestAnimationFrame(t => this.#frame(t / 1000)) }
    }
    #before = 0
    get isResting(): boolean { return this.#asked === 0 }
    #frame(t: number): void {
        const isQuick = this.#awake.takes(now()) || this.#isBusy || this.#cover !== null
        if (!isQuick && !this.isAlive) { this.#asked = 0; this.#focus(); return }
        this.#asked = requestAnimationFrame(t => this.#frame(t / 1000))
        if (!isQuick && this.#last > 0 && t - this.#last < 1 / 33) return
        const gap = this.#last > 0 ? Math.max(0, t - this.#last) : 0, seconds = Math.min(0.25, gap)
        // A weak computer that does not say so by its name: a picture of one pixel to a point is drawn in a quarter of the time
        if (isQuick && this.#pace.isTooSlow(gap) && this.#finest > 1) { this.#finest = 1; this.#resize() }
        this.#last = t; this.frames++
        // While something is dragged near the edge, the view goes on that way
        const held = this.#hands.held, d = held && this.camera.edge(held)
        if (held && d && (d.x !== 0 || d.y !== 0)) { this.#move(() => this.camera.pan(-d.x * 540 * seconds, -d.y * 540 * seconds)); this.onDrag(...this.camera.ground(held)) }
        // Where a frame takes long anyway, a few milliseconds of it would bring one picture each: two slow ones in a row, and the work gets a share
        const ms = share(Math.min(gap, this.#before, 2)); this.#before = gap
        this.field.frame(seconds, ms)
        if (t - this.#focused > 0.2) { this.#focused = t; this.#focus() }
        this.field.art.pour(ms, isDrawnSoftly ? softPour : Infinity)
        this.#draw(t)
    }
    /** What is in sight gets as sharp as the screen shows it, as far as the memory goes. */
    #focus(): void {
        const { camera: c, field: f } = this, { canvas, resolution } = this.#app.renderer, w = c.width / c.zoom, h = c.height / c.zoom
        f.art.bound = this.#bound - f.bytes - canvas.width * canvas.height * this.#screen
        f.focus(c.zoom * resolution * 0.98, { x: c.middle.x - w / 2, y: c.middle.y - h / 2, width: w, height: h })
    }
    #draw(t: number): void {
        const { camera: c, field: { world } } = this
        world.scale.set(c.zoom); world.position.set(c.width / 2 - c.middle.x * c.zoom, c.height / 2 - c.middle.y * c.zoom)
        if (this.#cover) { const a = 1 - (t - this.#cover.since) / 0.2; if (a <= 0) this.#uncover(); else this.#cover.sprite.alpha = Math.min(1, a) }
        this.#app.renderer.background.color = this.field.background
        const from = performance.now()
        this.#app.render()
        const took = performance.now() - from
        this.#drawing += took; this.#longest = Math.max(this.#longest, took)
    }

    // Size and sharpness

    get #sharp(): number { return Camera.sharpness(this.camera.zoom, this.#app.renderer.resolution) }
    #resize(): void {
        const w = this.#host.clientWidth, h = this.#host.clientHeight
        if (w === 0 || h === 0) return
        this.#app.renderer.resize(w, h, Math.min(devicePixelRatio, this.#finest)); this.#uncover()
        this.#move(() => this.camera.resize(w, h))
    }
    /** Another screen of a folding phone, or another monitor, may have another density and the same size in points. */
    #watchDensity(): void {
        matchMedia(`(resolution: ${devicePixelRatio}dppx)`).addEventListener('change', () => { this.#resize(); this.#watchDensity() }, { once: true, signal: this.#end.signal })
    }
    /** For tests: what is wrong with the size of the picture on the screen, or nothing. */
    get misfit(): string {
        const { canvas: c, resolution } = this.#app.renderer, r = this.#app.canvas.getBoundingClientRect(), h = this.#host.getBoundingClientRect(), k = Math.min(devicePixelRatio, this.#finest), near = (a: number, b: number) => Math.abs(a - b) <= 1.5
        const is = near(r.left, h.left) && near(r.top, h.top) && near(r.width, h.width) && near(r.height, h.height) && near(c.width, h.width * k) && near(c.height, h.height * k) && near(this.camera.width, h.width) && near(this.camera.height, h.height)
        return is ? '' : `place ${h.width}x${h.height} at ${devicePixelRatio}, canvas ${r.width}x${r.height} with ${c.width}x${c.height} pixels at ${resolution}, camera ${this.camera.width}x${this.camera.height}`
    }
    /** For tests: what draws, how sharp, and how much is still to come. */
    get drawing(): string { return `${drawnBy}, ${this.#app.renderer.resolution} pixels to a point, ${this.frames} frames, ${this.field.waiting} pictures to come, ${this.field.art.progress}, a frame draws for ${(this.#drawing / Math.max(1, this.frames)).toFixed(0)} ms, ${this.#longest.toFixed(0)} at most` }
    #drawing = 0; #longest = 0
    #move(change: () => void): void { change(); this.#settled() }
    #settled(): void {
        this.field.zoom = this.camera.zoom
        if (this.field.sharpness !== 0 && this.#sharp !== this.field.sharpness) this.field.show(this.field.look, this.#sharp)
        this.onSight(this.camera.sight); this.tell(); this.wake()
    }
    set isWide(v: boolean) { if (v !== this.camera.isWide) { this.camera.isWide = v; this.fit() } }
    fit(): void { this.#move(() => this.camera.fit()) }
    zoom(f: number, at?: Point): void { this.#move(() => this.camera.zoomBy(f, at)) }
    /** Brings a place of the land to the middle. */
    lookAt(x: number, y: number): void { this.#move(() => this.camera.look(x, y)) }
    reveal(s: Point, size = 1): void { this.#move(() => this.camera.reveal(s, size)) }
    /** What lies over the field. A view that the player did not choose takes the room that is left, unless `isQuiet`. */
    give(room: Room, isQuiet = false): void { this.#move(() => { this.camera.room = room; if (!isQuiet && !this.camera.hasOwnView) this.camera.fit() }) }
    /** Draws the ground of a battle that may come next, as sharp as the whole field needs it. */
    drawAhead(land: Land): void { this.field.drawAhead(land, Camera.sharpness(this.camera.fitZoom(true, 0), this.#app.renderer.resolution)) }
    /** Shows this from now on. Another turn is shown when all its pictures are there, or after half a second. */
    show(look: FieldLook): void {
        const f = this.field
        this.#awaited = null
        if (look.turn.n === f.look.turn.n) { clearTimeout(this.#waiting); this.#waiting = 0; this.#isLate = false }
        else if (!this.#isLate && !f.canTurn(look, this.#sharp)) {
            this.#awaited = look
            if (this.#waiting === 0) this.#waiting = setTimeout(() => { this.#waiting = 0; if (this.#awaited) { this.#isLate = true; this.show(this.#awaited) } }, Field.patience * 1000) as unknown as number
            look = { ...look, turn: f.look.turn }
        } else { clearTimeout(this.#waiting); this.#waiting = 0; this.#isLate = false; if (f.sharpness !== 0 && !this.isCalm()) this.#fade() }
        const isGrown = look.base.grown !== this.camera.grown
        this.camera.grown = look.base.grown
        if (look.turn.n !== this.camera.turn.n) this.camera.turnTo(look.turn)
        if (isGrown) this.camera.fit()
        f.zoom = this.camera.zoom
        f.show(look, this.#sharp)
        this.onSight(this.camera.sight); this.tell(); this.wake()
    }
    /** What was seen before lies over the field for a moment and goes. */
    #fade(): void {
        this.#uncover()
        const { renderer: r, stage } = this.#app, target = RenderTexture.create({ width: r.screen.width, height: r.screen.height, resolution: r.resolution })
        r.render({ container: stage, target, clearColor: this.field.background })
        const sprite = new Sprite(target)
        stage.addChild(sprite); this.#cover = { sprite, since: now() }
    }
    #uncover(): void { this.#cover?.sprite.destroy({ texture: true, textureSource: true }); this.#cover = null }

    // Keys

    #key(e: KeyboardEvent): void {
        if (e.ctrlKey || e.metaKey || e.altKey) return
        const arrows: Record<string, [number, number]> = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowDown: [0, 1], ArrowUp: [0, -1] }, others: Record<string, FieldKey> = { Enter: 'enter', ' ': 'space', Escape: 'escape', Backspace: 'delete', Delete: 'delete', Tab: { tab: e.shiftKey ? -1 : 1 }, 0: { number: 10 }, '-': { number: 11 } }
        if (e.key === '+' || e.key === '=' || e.key === '_') { this.zoom(e.key === '_' ? 0.8 : 1.25); e.preventDefault(); return }
        const a = arrows[e.key]
        // Arrows go over the screen
        const key: FieldKey | undefined = a ? { arrow: this.takesRows() ? a : this.field.look.turn.back.direction(...a) } : /^[1-9]$/.test(e.key) ? { number: Number(e.key) } : others[e.key]
        if (key && this.onKey(key)) { e.preventDefault(); e.stopPropagation() }
    }

    // Screen readers

    /** Places or words changed. Calls close together are one. */
    tell(): void { if (this.#telling === 0) this.#telling = setTimeout(() => { this.#telling = 0; this.#label() }, 200) as unknown as number }
    #label(): void {
        const all = this.places(), ids = new Set(all.map(p => p.id)), z = this.camera.zoom
        this.#list.setAttribute('aria-label', this.title()); this.#app.canvas.setAttribute('aria-label', this.title())
        for (const [id, b] of this.#buttons) if (!ids.has(id)) { b.remove(); this.#buttons.delete(id) }
        for (const p of all) {
            let b = this.#buttons.get(p.id)
            if (!b) {
                b = document.createElement('button'); b.tabIndex = -1
                Object.assign(b.style, { position: 'absolute', opacity: '0', padding: '0', border: '0' })
                b.addEventListener('click', () => this.onPlace(p.id))
                this.#buttons.set(p.id, b); this.#list.append(b)
            }
            const m = this.camera.view(p.x, p.y), w = p.size * 64 * z, h = w / 2 + 20 * z
            b.setAttribute('aria-label', p.words); b.disabled = p.isOn === false
            Object.assign(b.style, { left: `${m.x - w / 2}px`, top: `${m.y + w / 4 - h}px`, width: `${w}px`, height: `${h}px` })
        }
    }
}

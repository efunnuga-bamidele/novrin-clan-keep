// The worker round `Painter`. The first message is the address of the sheets; each `[number, Wish]` is answered with an `Answer`, one after another.
import { first, queued, type Answer, type Wish } from './Grounds.ts'
import { Painter, type Picture } from './Painter.ts'

const here = self as unknown as DedicatedWorkerGlobalScope
let painter: Painter | undefined, waiting: { n: number; wish: Wish }[] = [], isBusy = false
const answer = (n: number, picture: Picture | null, fault?: string) => here.postMessage([n, picture, fault] satisfies Answer, picture ? [picture.bitmap] : [])
// Lets messages in between two pictures, without the 4 ms a timer would take
const gate = new MessageChannel()
gate.port1.onmessage = () => void next()

here.onmessage = (e: MessageEvent<string | [number, Wish]>) => {
    if (typeof e.data === 'string') { painter = new Painter(e.data); return }
    const { kept, needless } = queued(waiting, { n: e.data[0], wish: e.data[1] })
    waiting = kept
    for (const w of needless) answer(w.n, null)
    if (!isBusy) { isBusy = true; gate.port2.postMessage(0) }
}
async function next(): Promise<void> {
    const now = first(waiting)
    if (!now || !painter) { isBusy = false; return }
    waiting = waiting.filter(w => w !== now)
    try { const w = now.wish; answer(now.n, w.lane === 'ground' ? await painter.ground(...w.of) : w.lane === 'coarse' ? await painter.coarse(...w.of) : w.lane === 'paths' ? painter.paths(...w.of) : painter.water(...w.of)) } catch (e) { answer(now.n, null, String(e)) }
    gate.port2.postMessage(0)
}

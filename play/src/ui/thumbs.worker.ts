// The worker round `ThumbKitchen`. The first message is the address of the sheets; each `[number, Order, ratio]` is answered with `[number, ImageBitmap | null, fault?]`, one after another.
import { nearest, ThumbKitchen, type Order } from './ThumbKitchen.ts'

const here = self as unknown as DedicatedWorkerGlobalScope
let kitchen: ThumbKitchen | undefined, waiting: { n: number; order: Order; ratio: number }[] = [], isBusy = false, rest = 0
here.onmessage = (e: MessageEvent<string | [number, Order, number]>) => {
    if (typeof e.data === 'string') { kitchen = new ThumbKitchen(e.data); return }
    const [n, order, ratio] = e.data
    waiting.push({ n, order, ratio })
    if (!isBusy) { isBusy = true; clearTimeout(rest); setTimeout(next) }
}
async function next(): Promise<void> {
    const k = kitchen, now = k && nearest(waiting, s => k.isOpen(s))
    // The sheets are large; who looks at a page for a while needs none
    if (!now) { isBusy = false; rest = setTimeout(() => k?.rest(), 4000) as unknown as number; return }
    waiting = waiting.filter(w => w !== now)
    try { const image = await k!.make(now.order, now.ratio); here.postMessage([now.n, image], [image]) } catch (e) { here.postMessage([now.n, null, String(e)]) }
    // Lets new wishes in before the next is chosen
    setTimeout(next)
}

// The worker round `Kitchen`. A message `[number, Order]` is answered with `[number, ImageBitmap | null]`.
import { Kitchen, type Order } from './Kitchen.ts'

const kitchen = new Kitchen(), here = self as unknown as DedicatedWorkerGlobalScope
here.onmessage = async (e: MessageEvent<[number, Order]>) => {
    const [n, order] = e.data, image = await kitchen.make(order).catch(() => null)
    here.postMessage([n, image], image ? [image] : [])
}

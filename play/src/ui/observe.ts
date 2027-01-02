import { createContext } from "preact"
import { useContext, useLayoutEffect, useState } from "preact/hooks"
import type { AppModel } from "./AppModel.ts"

const nextFrame = (work: () => void): void => { if (typeof requestAnimationFrame === "function") requestAnimationFrame(work); else setTimeout(work, 16) }

/** Counts its changes and tells them, at most once per frame. */
export class Observed {
    #version = 0
    #isTold = false
    readonly #listeners = new Set<() => void>()
    get version(): number { return this.#version }
    changed(): void {
        this.#version += 1
        if (this.#isTold || this.#listeners.size === 0) return
        this.#isTold = true
        nextFrame(() => { this.#isTold = false; for (const l of [...this.#listeners]) l() })
    }
    /** The answer ends it. */
    listen(l: () => void): () => void { this.#listeners.add(l); return () => { this.#listeners.delete(l) } }
}
/** From now on, giving one of these fields another value is a change. What happens inside a value must be told with `changed()`. */
export function watch<O extends Observed>(o: O, fields: readonly (keyof O)[]): void {
    for (const f of fields) {
        let value = o[f]
        Object.defineProperty(o, f, { enumerable: true, get: () => value, set: (v: O[typeof f]) => { if (v === value) return; value = v; o.changed() } })
    }
}

export const ModelContext = createContext<AppModel | undefined>(undefined)
/** The model, in every component that reads from it. The component is drawn again in the frame after any change. */
export function useModel(): AppModel {
    const model = useContext(ModelContext)
    if (!model) throw new Error("There is no ModelContext.Provider around this")
    const draw = useState(0)[1], drawn = model.version
    useLayoutEffect(() => {
        const end = model.listen(() => draw(n => n + 1))
        // What changed between drawing and listening
        if (model.version !== drawn) draw(n => n + 1)
        return end
    }, [model])
    return model
}

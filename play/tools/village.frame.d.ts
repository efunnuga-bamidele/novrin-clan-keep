/** The frame (`src/ui/Shell.tsx`), until it is merged: `village.ts` takes it from the branch `play-ui`. */
declare module 'novrin-frame' {
    import type { ComponentChildren, VNode } from 'preact'
    import type { VillageParts } from '../src/ui/VillagePage.tsx'
    export const GameShell: (slots: { top?: ComponentChildren; actions?: ComponentChildren; field?: ComponentChildren; panel?: ComponentChildren; page?: ComponentChildren; foot?: ComponentChildren }) => VNode
    export const SteadyScroll: VillageParts['SteadyScroll'], Corner: VillageParts['Corner'], ZoomButtons: VillageParts['ZoomButtons']
}

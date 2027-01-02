// Whether the processor draws instead of a graphics card, as on remote desktops and virtual machines.

/** By the name that WebGL gives of what draws. */
export const isSoftName = (name: string): boolean => /swiftshader|llvmpipe|softpipe|basic render/i.test(name)
/** The name of what draws, as it was found. */
export let drawnBy = 'unknown'
/** Bytes of pictures that one frame brings in where the processor draws. */
export const softPour = 1e6
/** What `isSoft` found last; false in tests and workers. */
export let isDrawnSoftly = false
export function isSoft(): boolean {
    const g = document.createElement('canvas').getContext('webgl2'), names = g?.getExtension('WEBGL_debug_renderer_info')
    if (g && names) drawnBy = String(g.getParameter(names.UNMASKED_RENDERER_WEBGL))
    const is = isDrawnSoftly = isSoftName(drawnBy)
    g?.getExtension('WEBGL_lose_context')?.loseContext()
    return is
}

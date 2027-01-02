// Whether the processor draws instead of a graphics card, as on remote desktops and virtual machines.

/** By the name that WebGL gives of what draws. */
export const isSoftName = (name: string): boolean => /swiftshader|llvmpipe|softpipe|basic render/i.test(name)
/** The name of what draws, as it was found. */
export let drawnBy = 'unknown'
export function isSoft(): boolean {
    const g = document.createElement('canvas').getContext('webgl2'), names = g?.getExtension('WEBGL_debug_renderer_info')
    if (g && names) drawnBy = String(g.getParameter(names.UNMASKED_RENDERER_WEBGL))
    const is = isSoftName(drawnBy)
    g?.getExtension('WEBGL_lose_context')?.loseContext()
    return is
}

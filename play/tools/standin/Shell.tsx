// Stands in for `SteadyScroll` of `src/ui/Shell.tsx` until that is merged.
import type { ComponentChildren } from 'preact'
export const SteadyScroll = ({ name, children }: { name: string; class?: string; children?: ComponentChildren }) => <div role="region" aria-label={name} tabIndex={0} style={{ flex: '0 1 auto', minHeight: 0, overflow: 'hidden auto', padding: '4px 10px 16px' }}>{children}</div>

import { tint, type Box, type F3 } from './Noise.ts'
import type { Land } from '../types.ts'

/** The plain colours of a land (`GroundArt.look`), for the background and for small pictures. */
export interface Look { ground: F3; spot: F3; field: F3; around: F3; wave: F3; isWater: boolean }
const row = (ground: number, spot: number, field: number, around: number, wave: number, isWater: boolean): Look => ({ ground: tint(ground), spot: tint(spot), field: tint(field), around: tint(around), wave: tint(wave), isWater })
const looks: Record<Land, Look> = {
    shore: row(0xD9CB9A, 0xCDBB82, 0xC3C878, 0x2C8CA6, 0x7FC3CB, true), vale: row(0x93BE5C, 0x86B252, 0xA2CB69, 0x46702E, 0x5C8838, false), moor: row(0xB98C68, 0xA97D64, 0xB3B874, 0x6E5A50, 0x9A6B66, false),
    cliffs: row(0xD8D6C4, 0xC8CCB4, 0xC3D0A2, 0x4B86A8, 0x6FA6C2, true), fells: row(0xE6ECF2, 0xD6E0EA, 0xDCE4DC, 0xB7C8D8, 0xC8D6E3, false) }
export const look = (l: Land): Look => looks[l]
/** What a ground shows. `grown`: how often the land of the player's village was enlarged. */
export const groundBox = (grown: number): Box => ({ x: -1500 - 128 * grown, y: -1420 - 64 * grown, width: 3000 + 256 * grown, height: 1820 + 128 * grown })
export const pathBox = (grown: number): Box => ({ x: -1030 - 128 * grown, y: -1030 - 64 * grown, width: 2060 + 256 * grown, height: 1036 + 128 * grown })

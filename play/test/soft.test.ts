import assert from 'node:assert/strict'
import { test } from 'node:test'
import { isSoftName } from '../src/view/Soft.ts'

test('the processor is told from graphics cards by the name of what draws', () => {
    for (const n of ['ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (LLVM 10.0.0) (0x0000C0DE)), SwiftShader driver)', 'Mesa/X.org, llvmpipe (LLVM 15.0.7, 256 bits)', 'ANGLE (Microsoft, Microsoft Basic Render Driver Direct3D11 vs_5_0 ps_5_0, D3D11)']) assert.equal(isSoftName(n), true, n)
    for (const n of ['ANGLE (Apple, ANGLE Metal Renderer: Apple M1 Max, Unspecified Version)', 'ANGLE (Intel, Intel(R) UHD Graphics Direct3D11 vs_5_0 ps_5_0, D3D11)', 'Adreno (TM) 830', 'WebKit WebGL', '']) assert.equal(isSoftName(n), false, n)
})

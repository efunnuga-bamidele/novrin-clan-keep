import simd

/// The Keep, the camp, and where stone, honey and troops come from.
enum Economy {
    static var all: [Look] { [Look("hive3", squares: 2, up: 60, model: hive)] }

    static func hive() -> Model {
        let m = Model()
        Kit.yard(m, 2, Mat(color: rgb(0x8DB748), stuff: .leaf))
        func skep(_ x: Float, _ y: Float, _ r: Float, _ rows: Int) {
            Kit.block(m, V(x, y, 0.02), r * 0.92, 0.2, rows: 1, across: 2, Kit.dark)
            m.lathe(V(x, y, 0.22), [SIMD2(0, 0), SIMD2(r * 1.12, 0), SIMD2(r * 1.12, 0.05), SIMD2(0, 0.05)], Kit.pale, r: 0.025)
            m.melt(0.025) { for i in 0..<rows { let f = Float(i) / Float(rows), q = r * max(0.05, 1 - pow(f, 2.3)).squareRoot(); m.ring(V(x, y, 0.33 + f * r * 2.1), q * 0.84, 0.088, Kit.tone(Kit.honey, i % 2 == 0 ? 1.06 : 0.9)); m.ball(V(x, y, 0.33 + f * r * 2.1), V(q * 0.84, q * 0.84, 0.1), Kit.honey) } }
            let a: Float = 0.72, d = V(a, a, 0) * r
            m.ball(V(x, y, 0.4) + d * 0.99, V(0.085, 0.085, 0.085), Kit.tone(Kit.oak, 0.35)); m.lamps.append(Lamp(at: V(x, y, 0.42) + d * 1.4, color: V(1.6, 0.9, 0.3), reach: 0.6))
        }
        skep(0.62, 0.6, 0.42, 9); skep(1.42, 0.58, 0.31, 7); skep(0.56, 1.42, 0.31, 7); skep(1.38, 1.36, 0.36, 8)
        // A full jar with drops down its side
        m.lathe(V(1.74, 1.0, 0.04), [SIMD2(0, 0), SIMD2(0.1, 0), SIMD2(0.14, 0.1), SIMD2(0.12, 0.22), SIMD2(0, 0.22)], Mat(color: rgb(0xC4642E), shine: 0.5)); m.ball(V(1.74, 1.0, 0.27), V(0.12, 0.12, 0.05), Mat(color: rgb(0xFFB61E), shine: 1))
        return m
    }
}

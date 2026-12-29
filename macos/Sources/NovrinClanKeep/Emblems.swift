import NovrinUI

extension Emblem {
    private static func dot(_ x: Int, _ y: Int, _ r: Int) -> String { "M\(x) \(y - r)a\(r) \(r) 0 1 0 .1 0Z" }
    /// The Keep on its hill, with a flag.
    static let keep = Emblem(light: 0xFFD98A, middle: 0x1FA59A, dark: 0x0B4650, body: dome, marks: [
        Mark("M72 158v-44h96v44ZM84 108l36-30 36 30Z"), Mark("M120 78V46", stroke: 7), Mark("M123 46h28l-8 9 8 9h-28Z"), Mark("M110 158v-22a10 10 0 0 1 20 0v22Z", opacity: 0.35),
    ])
    static let raids = Emblem(light: 0xFFC98A, middle: 0xD26A1D, dark: 0x5E2109, body: diamond, marks: [
        Mark("M84 156l66-72M156 156l-66-72", stroke: 11), Mark("M142 78l22-10-6 24ZM98 78l-22-10 6 24Z"), Mark(dot(84, 158, 9) + dot(156, 158, 9)),
    ])
    static let battles = Emblem(light: 0x9FDCFF, middle: 0x2A7FDC, dark: 0x122A73, body: circle, marks: [Mark("M78 96a48 48 0 1 1-4 36", stroke: 11), Mark("M62 88l14 24 20-18Z"), Mark("M108 94l40 24-40 24Z")])
    static let learn = Emblem(light: 0xFF9CCB, middle: 0xC0286F, dark: 0x560B37, body: folded, marks: [Mark("M120 84C104 70 82 68 64 72v82c18-4 40-2 56 12 16-14 38-16 56-12V72c-18-4-40-2-56 12ZM120 84v82", stroke: 10)])
}

import NovrinUI

extension Emblem {
    private static func dot(_ x: Int, _ y: Int, _ r: Int) -> String { "M\(x) \(y - r)a\(r) \(r) 0 1 0 .1 0Z" }
    /// The Keep on its hill, with a flag.
    static let keep = Emblem(light: 0xFFD98A, middle: 0x1FA59A, dark: 0x0B4650, body: dome, marks: [
        // Below: walls with an open door under a wide roof. Above: a small storey with its own roof and the flag
        Mark("M80 168V138H160V168H133V157A13 13 0 0 0 107 157V168Z"), Mark("M62 134L92 110H148L178 134Z"), Mark("M101 107V92H139V107Z", opacity: 0.8), Mark("M88 89L120 64 152 89Z"),
        Mark("M120 66V42", stroke: 6), Mark("M123 41h25l-7 8 7 8h-25Z"),
    ])
    static let raids = Emblem(light: 0xFFC98A, middle: 0xD26A1D, dark: 0x5E2109, body: diamond, marks: [
        Mark("M84 156l66-72M156 156l-66-72", stroke: 11), Mark("M142 78l22-10-6 24ZM98 78l-22-10 6 24Z"), Mark(dot(84, 158, 9) + dot(156, 158, 9)),
    ])
    static let battles = Emblem(light: 0x9FDCFF, middle: 0x2A7FDC, dark: 0x122A73, body: circle, marks: [Mark("M78 96a48 48 0 1 1-4 36", stroke: 11), Mark("M62 88l14 24 20-18Z"), Mark("M108 94l40 24-40 24Z")])
    /// Two arrows round a coin: goods out, money in.
    static let trade = Emblem(light: 0xFFE6A0, middle: 0xD08A1E, dark: 0x5A3208, body: circle, marks: [
        Mark("M66 92h84M174 148H90", stroke: 11), Mark("M148 72l28 20-28 20ZM92 128l-28 20 28 20Z"), Mark(dot(120, 120, 13)),
    ])
    /// A flag between hills and a river.
    static let country = Emblem(light: 0xC8F0A8, middle: 0x3F9A4A, dark: 0x123F2A, body: dome, marks: [
        Mark("M58 148l38-46 24 28 20-22 42 40Z"), Mark("M60 164q30-14 60 0t60 0", stroke: 8), Mark("M96 100V62", stroke: 6), Mark("M99 60h28l-8 9 8 9h-28Z"),
    ])
    /// A garland of pennants over a star.
    static let festival = Emblem(light: 0xFFE08A, middle: 0xC8508A, dark: 0x4A1240, body: circle, marks: [
        Mark("M62 82q58 40 116 0", stroke: 6), Mark("M70 92l24 8-15 20ZM107 104h26l-13 24ZM146 100l24-8-9 28Z"), Mark("M120 134l7 14 16 2-12 11 3 16-14-8-14 8 3-16-12-11 16-2Z"),
    ])
    static let learn = Emblem(light: 0xFF9CCB, middle: 0xC0286F, dark: 0x560B37, body: folded, marks: [Mark("M120 84C104 70 82 68 64 72v82c18-4 40-2 56 12 16-14 38-16 56-12V72c-18-4-40-2-56 12ZM120 84v82", stroke: 10)])
}

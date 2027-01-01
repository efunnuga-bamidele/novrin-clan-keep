import CoreGraphics
import Foundation
import KeepCore
import KeepView
import Testing
@testable import NovrinClanKeep

/// The rendered pictures stand on the same squares as the drawn ones.
struct ArtTests {
    @Test func picturesStandOnTheirSquares() throws {
        #expect(Art.indexes.values.reduce(0) { $0 + $1.sprites.count } >= 19)
        let sizes = Dictionary(uniqueKeysWithValues: Kind.allCases.map { ($0.rawValue, $0.size) })
        for index in Art.indexes.values { for (name, s) in index.sprites where s.size > 0 {
            let kind = String(name.prefix { !$0.isNumber }), n = Double(s.size), k = Double(index.scale)
            #expect(sizes[kind] == s.size, "\(name)")
            let p = try #require(Art.picture(name, scale: k, isNight: false)), w = p.image.width, h = p.image.height
            #expect(w == s.w && h == s.h && abs(p.anchor.x * Double(w) - Double(s.ax)) < 0.01 && abs(p.anchor.y * Double(h) - Double(s.ay)) < 0.01, "\(name)")
            let px = try #require(p.image.dataProvider?.data) as Data, row = p.image.bytesPerRow
            var onSquares = 0, squares = 0, outside = 0, lowest = Double.infinity
            for y in 0..<h { for x in 0..<w {
                // Only the lower half: higher up it may hide what is behind it
                let q = CGPoint(x: (Double(x) + 0.5 - Double(s.ax)) / k, y: (Double(h - 1 - y) + 0.5 - Double(s.ay)) / k), g = Iso.ground(q)
                guard q.y < -n * Iso.quarter else { continue }
                let isSolid = px[y * row + x * 4 + 3] > 240, isIn = g.x <= n && g.y <= n
                if isIn { squares += 1; if isSolid { onSquares += 1 } } else if isSolid, max(g.x, g.y) > n + 0.06 { outside += 1 }
                if isSolid { lowest = min(lowest, q.y) }
            } }
            #expect(outside == 0, "\(name) stands beyond its squares")
            // A wall fills the front only where it goes on to both of its front neighbours
            let mask = kind == "wall" ? Int(name.split(separator: ".").last!)! : 15
            if mask & 10 == 10 { #expect(Double(onSquares) > Double(squares) * (kind == "wall" ? 0.3 : 0.6), "\(name) does not fill its squares") }
            // Its foremost corner lies at the front of its squares
            #expect(lowest < Iso.point(n, n).y + 10, "\(name)")
        } }
    }
    /// All that grows in the vale is rendered, high trees leave the field free, and the other lands keep their drawn plants.
    @Test func valeIsRendered() {
        let all = GroundArt.places(.vale, 1)
        #expect(all.outside.count > 80 && !all.inside.isEmpty)
        for p in all.outside + all.inside { #expect(Art.indexes["lands"]?.sprites["vale.\(p.thing)\(p.kind)"] != nil, "\(p.thing) \(p.kind)") }
        #expect(!all.outside.contains { ($0.thing == .oak || $0.thing == .birch) && $0.x > -3 && $0.y > -3 && $0.x < 35 && $0.y < 35 })
        #expect(Art.picture("moor.oak0", scale: 1, isNight: false) == nil)
    }
    /// One set can be rendered anew without a change to another: no file and no name belongs to two.
    @Test func setsAreIndependent() throws {
        let all = Art.indexes, names = all.values.flatMap(\.sprites.keys), sheets = all.values.flatMap(\.sheets)
        #expect(all["defences"]?.sprites["nest3"] != nil && all["economy"]?.sprites["hive3"] != nil)
        #expect(Set(names).count == names.count && Set(sheets).count == sheets.count)
        for (set, index) in all {
            #expect(index.sheets.allSatisfy { $0.hasPrefix(set) }, "\(set)")
            #expect((Array(index.sprites.values) + index.glows.values).allSatisfy { index.sheets.indices.contains($0.sheet) } && Set(index.glows.keys).isSubset(of: index.sprites.keys), "\(set)")
        }
        // Nothing is left over from an earlier time
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Sources/NovrinClanKeep/Art")
        #expect(Set(try FileManager.default.contentsOfDirectory(atPath: folder.path)) == Set(sheets + all.keys.map { "\($0).json" }))
    }
}

/// In the evening only light is added: where there is neither building nor light, the field shows through.
@Test func eveningLightHasNoBackground() throws {
    for name in Art.indexes.values.flatMap(\.glows.keys) {
        let p = try #require(Art.picture(name, scale: 1, isNight: true)), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
        // Night itself is blue, so black that covers the field can only be the background of a lamp's light
        var black = 0
        for y in 0..<h { for x in 0..<w { let i = y * p.image.bytesPerRow + x * 4; if px[i + 3] > 200, px[i + 2] < 20, px[i] < 20 { black += 1 } } }
        #expect(black < 20, "\(name)")
    }
}

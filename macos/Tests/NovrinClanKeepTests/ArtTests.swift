import CoreGraphics
import Foundation
import KeepCore
import KeepView
import Testing
@testable import NovrinClanKeep

/// The rendered pictures stand on the same squares as the drawn ones.
struct ArtTests {
    @Test func picturesStandOnTheirSquares() throws {
        let index = try #require(Art.index)
        #expect(index.sprites.count >= 19)
        let sizes = Dictionary(uniqueKeysWithValues: Kind.allCases.map { ($0.rawValue, $0.size) })
        for (name, s) in index.sprites where s.size > 0 {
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
        }
    }
}

/// In the evening only light is added: where there is neither building nor light, the field shows through.
@Test func eveningLightHasNoBackground() throws {
    for name in try #require(Art.index).glows.keys {
        let p = try #require(Art.picture(name, scale: 1, isNight: true)), px = try #require(p.image.dataProvider?.data) as Data, w = p.image.width, h = p.image.height
        // Night itself is blue, so black that covers the field can only be the background of a lamp's light
        var black = 0
        for y in 0..<h { for x in 0..<w { let i = y * p.image.bytesPerRow + x * 4; if px[i + 3] > 200, px[i + 2] < 20, px[i] < 20 { black += 1 } } }
        #expect(black < 20, "\(name)")
    }
}

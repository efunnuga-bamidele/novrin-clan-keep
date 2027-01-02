import AppKit
import KeepCore
import Testing
@testable import NovrinClanKeep

/// For the version in `play/`: `NOVRIN_GOLDEN=<folder> swift test --filter GoldenGround` writes what its ground must match, `ground.json` and pictures. Otherwise it does nothing.
@MainActor struct GoldenGround {
    nonisolated private static let folder = ProcessInfo.processInfo.environment["NOVRIN_GOLDEN"]
    private func text(_ v: Double) -> String { String(format: "%.4f", v) }
    private func save(_ i: CGImage, _ name: String) throws { try #require(NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: "\(Self.folder!)/\(name).png")) }

    @Test(.enabled(if: folder != nil)) func write() throws {
        func list(_ p: [GroundArt.Place]) -> [String] { p.map { "\($0.thing) \($0.kind) \(text($0.x)) \(text($0.y)) \(text($0.size))" } }
        var out: [String: Any] = [:]
        var all: [String: Any] = [:], stones: [String: Any] = [:]
        for l in Land.allCases {
            let p = GroundArt.places(l, 1)
            all[l.rawValue] = ["outside": list(p.outside), "inside": list(p.inside)]
            let s = l == .vale ? ValeGround.stones(grown: 4, turn: Turn(1)) : LandGround.stones(l, turn: Turn(3))
            stones[l.rawValue] = s.map { "\($0.kind) \(text($0.at.x)) \(text($0.at.y)) \(text($0.size))" }
        }
        out["places"] = all; out["stones"] = stones
        out["grown"] = list(GroundArt.places(.vale, 1, grown: 4).outside.enumerated().filter { $0.offset % 7 == 0 }.map(\.element))
        out["country"] = ["count": GroundArt.country.count, "some": list(GroundArt.country.enumerated().filter { $0.offset % 50 == 0 }.map(\.element))]
        out["cracks"] = LandGround.cracks(turn: Turn(1)).map { "\(text($0.1)) \(text($0.0.last!.x)) \(text($0.0.last!.y))" }
        // A bent river with a road and rails over it
        var laid: [Spot: Ground] = [:]
        for (x, y) in [(0, 2), (1, 2), (2, 2), (3, 2), (3, 3), (4, 3), (4, 4), (4, 5), (4, 6), (5, 6), (6, 6), (7, 6), (8, 7), (7, 7), (1, 3), (2, 3)] { laid[Spot(x, y)] = .water }
        for y in 0..<9 { laid[Spot(1, y)] = laid[Spot(1, y)] == .water ? .bridge : .road }
        for x in 2..<5 { laid[Spot(x, 8)] = .road }
        for x in 2..<9 { laid[Spot(x, 5)] = laid[Spot(x, 5)] == .water ? .railBridge : .rail }
        for y in 2..<5 { laid[Spot(8, y)] = .rail }
        let order = laid.keys.sorted { ($0.x + $0.y, $0.x) < ($1.x + $1.y, $1.x) }
        func key(_ s: Spot, _ land: Land, _ tier: Int, _ isNight: Bool) -> Waterways.Key {
            let g = laid[s]!, m = Waterways.mask(s) { n in laid[n].map { g.isWater ? $0.isWater : g == .road ? $0.isRoad : $0.isRail } ?? false }
            return .init(g, s, mask: m, land: land, tier: g.isRoad ? tier : 0, isNight: isNight)
        }
        out["river"] = order.map { [$0.x, $0.y, laid[$0]!.rawValue, key($0, .vale, 0, false).mask] }
        out["squares"] = try order.enumerated().map { n, s in
            let k = key(s, [.vale, .shore, .moor][n % 3], n % 3, n % 4 == 3), data = try #require(Waterways.picture(k, scale: 3).image.dataProvider?.data) as Data
            return ["x": s.x, "y": s.y, "land": k.land.rawValue, "tier": k.tier, "night": k.isNight, "name": k.name, "some": stride(from: 0, to: data.count / 4, by: 331).flatMap { i in (0..<4).map { Int(data[data.startIndex + i * 4 + $0]) } }] as [String: Any]
        }
        let base = Demo.modern().base, centers = VillagePaths.centers(base), served = VillagePaths.served(base)
        let links = VillagePaths.links(centers), trodden = VillagePaths.trodden(centers, served: served)
        func flat(_ l: VillagePaths.Link) -> [Double] { [l.from.x, l.from.y, l.control.x, l.control.y, l.to.x, l.to.y, l.length] }
        let buildings: [[Int]] = base.buildings.map { b in [b.id, b.kind == .keep ? 1 : 0, b.at.x, b.at.y, b.kind.size] }
        let roads: [[Int]] = base.ground.filter { $0.value.isRoad }.keys.map { [$0.x, $0.y] }.sorted { $0.lexicographicallyPrecedes($1) }
        let village: [String: Any] = ["buildings": buildings, "roads": roads, "served": served.count, "links": links.map(flat), "trodden": trodden.map(flat)]
        out["village"] = village
        try JSONSerialization.data(withJSONObject: out, options: .sortedKeys).write(to: URL(fileURLWithPath: "\(Self.folder!)/ground.json"))

        for l in Land.allCases { for night in [false, true] { try save(GroundArt.ground(l, scale: 1.25, isNight: night).image, "\(l.rawValue)-\(night ? "night" : "day")-0-0") } }
        try save(GroundArt.ground(.vale, grown: 4, scale: 1.25 * 3000 / 4024, isNight: false).image, "vale-day-4-0")
        try save(GroundArt.ground(.moor, turn: Turn(1), scale: 1.25, isNight: false).image, "moor-day-0-1")
        for night in [false, true] {
            try save(#require(VillagePaths.picture(links, land: .vale, grown: 0, light: !night)), "vale-\(night ? "night" : "day")-paths")
            let p = NovrinClanKeep.Picture.draw(CGRect(x: -320, y: -320, width: 640, height: 340), scale: 3, isNight: night) { g in
                g.c.setFillColor(g.color(GroundArt.look(.vale).field)); g.c.fill(CGRect(x: -320, y: -320, width: 640, height: 340))
                for s in order { let i = Waterways.picture(key(s, .vale, night ? 2 : 1, night), scale: 3), q = Iso.point(Double(s.x), Double(s.y)); g.c.draw(i.image, in: CGRect(x: q.x - i.anchor.x * i.size.width, y: q.y - i.anchor.y * i.size.height, width: i.size.width, height: i.size.height)) }
            }
            try save(p.image, "vale-\(night ? "night" : "day")-river")
        }
    }
}

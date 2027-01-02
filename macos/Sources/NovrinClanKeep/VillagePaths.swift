import AppKit
import KeepCore
import SpriteKit

/// Ground decoration connecting the village buildings.
@MainActor enum VillagePaths {
    /// The middle of the Keep, then of all others. Walls lie across the paths, and a building in the hand has none.
    static func centers(_ base: Base, without id: Int? = nil) -> [CGPoint] {
        guard let keep = base.buildings.first(where: { $0.kind == .keep }) else { return [] }
        return ([keep] + base.buildings.filter { $0.id != keep.id && $0.id != id }).map {
            CGPoint(x: Double($0.at.x) + Double($0.kind.size) / 2, y: Double($0.at.y) + Double($0.kind.size) / 2)
        }
    }
    /// The middles of the buildings that stand on a street. Between two of them nobody treads a path of their own.
    static func served(_ base: Base) -> [CGPoint] {
        let roads = Set(base.ground.filter { $0.value.isRoad }.keys)
        guard !roads.isEmpty else { return [] }
        return base.buildings.filter { b in
            let n = b.kind.size
            return (0..<n).contains { i in [Spot(b.at.x + i, b.at.y - 1), Spot(b.at.x + i, b.at.y + n), Spot(b.at.x - 1, b.at.y + i), Spot(b.at.x + n, b.at.y + i)].contains(where: roads.contains) }
        }.map { CGPoint(x: Double($0.at.x) + Double($0.kind.size) / 2, y: Double($0.at.y) + Double($0.kind.size) / 2) }
    }
    struct Link: Equatable { let from: CGPoint, control: CGPoint, to: CGPoint, length: Double }
    /// Each building is joined to the nearest one that is joined already. Every step looks at each place once.
    static func links(_ centers: [CGPoint]) -> [Link] {
        guard let keep = centers.first else { return [] }
        func far(_ a: CGPoint, _ b: CGPoint) -> Double { abs(a.x - b.x) + abs(a.y - b.y) }
        var rest = centers.dropFirst().map { (to: $0, from: keep, far: far($0, keep)) }, out: [Link] = []
        while let n = rest.indices.min(by: { rest[$0].far < rest[$1].far }) {
            let (to, from, _) = rest.remove(at: n)
            for i in rest.indices { let d = far(rest[i].to, to); if d < rest[i].far { rest[i].from = to; rest[i].far = d } }
            let dx = to.x - from.x, dy = to.y - from.y, length = hypot(dx, dy)
            // The side of the bend belongs to the place, so moving one building leaves the other paths alone
            let bend = min(1.1, length * 0.17) * (Int(to.x * 2 + to.y * 2) % 2 == 0 ? 1.0 : -1.0)
            out.append(Link(from: from, control: CGPoint(x: (from.x + to.x) / 2 - dy / max(1, length) * bend, y: (from.y + to.y) / 2 + dx / max(1, length) * bend), to: to, length: length))
        }
        return out
    }
    static func draw(_ centers: [CGPoint], served: [CGPoint] = [], land: Land, grown: Int = 0, light: Bool) -> SKNode {
        let group = SKNode()
        group.zPosition = -1000
        guard !centers.isEmpty else { return group }
        func screen(_ p: CGPoint) -> CGPoint { Iso.point(p.x, p.y) }
        let path = CGMutablePath()
        for link in links(centers) where !(served.contains(link.from) && served.contains(link.to)) {
            path.move(to: screen(link.from)); path.addQuadCurve(to: screen(link.to), control: screen(link.control))
        }
        let node = SKSpriteNode(texture: SKTexture(cgImage: ValeGround.paths(path, land, grown: grown, isNight: !light)), size: ValeGround.pathBox(grown).size)
        node.anchorPoint = .zero; node.position = ValeGround.pathBox(grown).origin
        group.addChild(node)
        return group
    }
}

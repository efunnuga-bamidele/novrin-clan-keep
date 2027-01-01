import AppKit
import KeepCore
import SpriteKit

/// Ground decoration connecting the village buildings.
@MainActor enum VillagePaths {
    static func draw(_ base: Base, land: Land, light: Bool) -> SKNode {
        let group = SKNode()
        group.zPosition = -120
        guard let keep = base.buildings.first(where: { $0.kind == .keep }) else { return group }
        func center(_ b: Building) -> CGPoint {
            CGPoint(x: Double(b.at.x) + Double(b.kind.size) / 2,
                    y: Double(b.at.y) + Double(b.kind.size) / 2)
        }
        func screen(_ p: CGPoint) -> CGPoint { Iso.point(p.x, p.y) }
        func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> NSColor {
            let dim: CGFloat = light ? 1 : 0.54
            return NSColor(srgbRed: r * dim, green: g * dim, blue: b * dim, alpha: a)
        }
        let path = CGMutablePath(), stones = CGMutablePath(), glints = CGMutablePath()
        var linked = [center(keep)]
        var remaining = base.buildings.filter { $0.id != keep.id }.map(center)
        while !remaining.isEmpty {
            var best = Double.infinity, from = linked[0], index = 0
            for (i, to) in remaining.enumerated() {
                for a in linked {
                    let d = abs(a.x - to.x) + abs(a.y - to.y)
                    if d < best { best = d; from = a; index = i }
                }
            }
            let to = remaining.remove(at: index)
            let dx = to.x - from.x, dy = to.y - from.y
            let length = hypot(dx, dy)
            let bend = min(1.1, length * 0.17) * (index % 2 == 0 ? 1.0 : -1.0)
            let control = CGPoint(x: (from.x + to.x) / 2 - dy / max(1, length) * bend,
                                  y: (from.y + to.y) / 2 + dx / max(1, length) * bend)
            path.move(to: screen(from)); path.addQuadCurve(to: screen(to), control: screen(control))
            let count = max(1, Int(length * 1.8))
            for j in 0..<count {
                let f = (Double(j) + 0.5) / Double(count), v = 1 - f
                let x = v*v*from.x + 2*v*f*control.x + f*f*to.x + Double((j % 3) - 1) * 0.08
                let y = v*v*from.y + 2*v*f*control.y + f*f*to.y + Double((j % 4) - 2) * 0.045
                let q = Iso.point(x, y)
                stones.addEllipse(in: CGRect(x: q.x - 3.6, y: q.y - 1.7, width: 7.2, height: 3.4))
                glints.addEllipse(in: CGRect(x: q.x - 2.7, y: q.y + 0.1, width: 4.5, height: 1.1))
            }
            linked.append(to)
        }
        if land == .vale {
            let node = SKSpriteNode(texture: SKTexture(cgImage: ValeGround.paths(path, isNight: !light)), size: ValeGround.pathBox.size)
            node.anchorPoint = .zero; node.position = ValeGround.pathBox.origin
            group.addChild(node)
            return group
        }
        let earth: (CGFloat, CGFloat, CGFloat) = land == .fells ? (0.56, 0.57, 0.59) : (0.55, 0.42, 0.28)
        for (width, tint, z) in [(21.0, color(0.20, 0.18, 0.14, 0.26), 0.0),
                                 (16.0, color(earth.0, earth.1, earth.2, 0.72), 1.0),
                                 (10.0, color(0.76, 0.66, 0.48, 0.28), 2.0)] {
            let node = SKShapeNode(path: path)
            node.strokeColor = tint; node.lineWidth = width; node.lineCap = .round
            node.lineJoin = .round; node.zPosition = z
            group.addChild(node)
        }
        for (shape, tint, z) in [(stones, color(0.35, 0.28, 0.20, 0.65), 3.0),
                                  (glints, color(0.91, 0.81, 0.62, 0.65), 4.0)] {
            let node = SKShapeNode(path: shape)
            node.fillColor = tint; node.strokeColor = .clear; node.zPosition = z
            group.addChild(node)
        }
        return group
    }
}

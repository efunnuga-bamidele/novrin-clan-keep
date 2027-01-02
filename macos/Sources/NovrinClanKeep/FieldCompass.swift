import KeepCore
import KeepView
import NovrinUI
import SwiftUI

/// A live overview of the field, with the part that the window shows. A click or a drag in it goes there.
struct FieldCompass: View {
    let base: Base
    /// In the scene.
    var view = CGRect.zero
    var turn = Turn()
    var go: (Double, Double) -> Void = { _, _ in }
    private static let size = CGSize(width: 132, height: 75)
    private var unit: Double { min(Self.size.width / 64, Self.size.height / 32) * 0.92 * 32 / Double(base.grid.side) }
    /// In a small window it would hide buildings.
    static func hasRoom(_ field: CGSize) -> Bool { field.width >= 900 && field.height >= 480 }
    var body: some View {
            VStack(spacing: 3) {
                Text("FIELD MAP").font(Craft.font(9.5)).tracking(1.4).foregroundStyle(Color(hex: 0xFFE2A0)).allowsHitTesting(false)
                Canvas { c, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let s = unit
                    func p(_ a: Double, _ b: Double) -> CGPoint {
                        let (x, y) = turn.point(a, b)
                        return CGPoint(x: center.x + (x - y) * s, y: center.y + (x + y - 32) * s / 2)
                    }
                    func footprint(_ x: Double, _ y: Double, _ n: Double) -> Path {
                        Path { q in
                            q.move(to: p(x, y)); q.addLine(to: p(x + n, y))
                            q.addLine(to: p(x + n, y + n)); q.addLine(to: p(x, y + n)); q.closeSubpath()
                        }
                    }
                    let low = Double(base.land.lowerBound), land = footprint(low, low, Double(base.land.count))
                    c.fill(land, with: .color(Color(red: 0.23, green: 0.40, blue: 0.26)))
                    c.stroke(land, with: .color(.white.opacity(0.45)), lineWidth: 1)
                    for (s, g) in base.ground {
                        c.fill(footprint(Double(s.x) - 0.05, Double(s.y) - 0.05, 1.1), with: .color(g == .water ? Color(red: 0.35, green: 0.68, blue: 0.9) : g.isRail ? Color(white: 0.35) : Color(red: 0.8, green: 0.68, blue: 0.48)))
                    }
                    for wall in base.walls {
                        c.fill(footprint(Double(wall.x), Double(wall.y), 1), with: .color(base.live.contains(wall) ? .cyan : .white.opacity(0.55)))
                    }
                    for b in base.buildings {
                        let tint: Color = b.kind == .keep ? .yellow : b.kind.isDefence ? .orange : .mint
                        let shape = footprint(Double(b.at.x), Double(b.at.y), Double(b.kind.size))
                        c.fill(shape, with: .color(tint))
                        c.stroke(shape, with: .color(.black.opacity(0.5)), lineWidth: 0.7)
                    }
                    let high = Double(base.land.upperBound), north = p(low, low), from = p(high, high), long = hypot(north.x - from.x, north.y - from.y)
                    c.draw(Text("N").font(.system(size: 10, weight: .black)).foregroundStyle(Color(hex: 0xFFE2A0)), at: CGPoint(x: north.x + (from.x - north.x) / long * 9, y: north.y + (from.y - north.y) / long * 9))
                    // The scene is counted from the corner of the field, 32 points a square to each side
                    let k = s / 32, seen = CGRect(x: center.x + view.minX * k, y: center.y - view.maxY * k - 16 * s, width: view.width * k, height: view.height * k)
                    if !view.isEmpty { c.stroke(Path(roundedRect: seen.intersection(CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)), cornerRadius: 2), with: .color(.white.opacity(0.9)), lineWidth: 1.2) }
                }
                .frame(width: Self.size.width, height: Self.size.height).allowsHitTesting(false)
                .overlay(MapPad { p in
                    let a = (p.x - Self.size.width / 2) / unit, b = (p.y - Self.size.height / 2) / unit * 2 + 32
                    let g = turn.back.point((a + b) / 2, (b - a) / 2)
                    go(g.0, g.1)
                }.help("Click or drag to go there"))
            }
            .padding(.horizontal, 12).padding(.top, 9).padding(.bottom, 12).background(Carved(stuff: .dark, corner: 15, isGilded: true).allowsHitTesting(false))
            .accessibilityHidden(true)
    }
}

/// Takes clicks and drags on the map, from the upper left.
struct MapPad: NSViewRepresentable {
    let work: (CGPoint) -> Void
    final class Pad: NSView {
        var work: (CGPoint) -> Void = { _ in }
        override var isFlipped: Bool { true }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with e: NSEvent) { work(convert(e.locationInWindow, from: nil)) }
        override func mouseDragged(with e: NSEvent) { work(convert(e.locationInWindow, from: nil)) }
    }
    func makeNSView(context: Context) -> Pad { let p = Pad(); p.work = work; return p }
    func updateNSView(_ p: Pad, context: Context) { p.work = work }
}

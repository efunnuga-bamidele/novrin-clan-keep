import KeepCore
import NovrinUI
import SwiftUI

/// A live overview of the field. Only a picture: what lies beneath it can still be clicked.
struct FieldCompass: View {
    let base: Base
    /// In a small window it would hide buildings.
    static func hasRoom(_ field: CGSize) -> Bool { field.width >= 900 && field.height >= 480 }
    var body: some View {
            VStack(spacing: 3) {
                Text("FIELD MAP").font(Craft.font(9.5)).tracking(1.4).foregroundStyle(Color(hex: 0xFFE2A0))
                Canvas { c, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let s = min(size.width / 64, size.height / 32) * 0.92 * 32 / Double(base.grid.side)
                    func p(_ x: Double, _ y: Double) -> CGPoint {
                        CGPoint(x: center.x + (x - y) * s, y: center.y + (x + y - 32) * s / 2)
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
                    for wall in base.walls {
                        c.fill(footprint(Double(wall.x), Double(wall.y), 1), with: .color(.white.opacity(0.55)))
                    }
                    for b in base.buildings {
                        let tint: Color = b.kind == .keep ? .yellow : b.kind.isDefence ? .orange : .mint
                        let shape = footprint(Double(b.at.x), Double(b.at.y), Double(b.kind.size))
                        c.fill(shape, with: .color(tint))
                        c.stroke(shape, with: .color(.black.opacity(0.5)), lineWidth: 0.7)
                    }
                }.frame(width: 132, height: 75)
            }
            .padding(.horizontal, 12).padding(.top, 9).padding(.bottom, 12).background(Carved(stuff: .dark, corner: 15, isGilded: true))
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

import KeepCore
import SwiftUI

/// A live overview of the field. Only a picture: what lies beneath it can still be clicked.
struct FieldCompass: View {
    let base: Base
    /// In a small window it would hide buildings.
    static func hasRoom(_ field: CGSize) -> Bool { field.width >= 900 && field.height >= 480 }
    var body: some View {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Image(systemName: "map")
                    Text("FIELD MAP").tracking(1.2)
                    Spacer()
                }.font(.system(size: 9, weight: .bold))
                Canvas { c, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let s = min(size.width / 64, size.height / 32) * 0.92
                    func p(_ x: Double, _ y: Double) -> CGPoint {
                        CGPoint(x: center.x + (x - y) * s, y: center.y + (x + y - 32) * s / 2)
                    }
                    func footprint(_ x: Double, _ y: Double, _ n: Double) -> Path {
                        Path { q in
                            q.move(to: p(x, y)); q.addLine(to: p(x + n, y))
                            q.addLine(to: p(x + n, y + n)); q.addLine(to: p(x, y + n)); q.closeSubpath()
                        }
                    }
                    let land = footprint(3, 3, 26)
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
            .frame(width: 132)
            .foregroundStyle(.white.opacity(0.92)).padding(10)
            .background(Color(red: 0.06, green: 0.13, blue: 0.16).opacity(0.93), in: .rect(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(.white.opacity(0.25)))
            .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

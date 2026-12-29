#if DEBUG
import AppKit
import KeepCore

/// `NOVRIN_SHEET=<file>` draws all buildings, troops and lands on one picture and ends. For looking at the drawings.
enum Sheet {
    static func runIfAsked() {
        guard let path = ProcessInfo.processInfo.environment["NOVRIN_SHEET"] else { return }
        let s = 1.6
        for isNight in [false, true] {
            let p = Picture.draw(CGRect(x: 0, y: 0, width: 1500, height: 1180), scale: s, isNight: isNight) { g in
                g.c.setFillColor(g.color(rgb(0xA2CB69))); g.c.fill(CGRect(x: 0, y: 0, width: 1500, height: 1180))
                func put(_ p: Picture, _ x: Double, _ y: Double) { g.c.draw(p.image, in: CGRect(x: x - p.anchor.x * p.size.width, y: y - p.anchor.y * p.size.height, width: p.size.width, height: p.size.height)) }
                for (n, k) in Kind.buildings.enumerated() {
                    for (m, l) in [1, 3, 5, 8].enumerated() where k != .keep { let i = n - 1; put(BuildingArt.picture(k, level: l, scale: s, isNight: isNight), 105 + Double(m) * 180 + (i >= 7 ? 740 : 0), 1090 - Double(i % 7) * 128) }
                    if k == .keep { for (m, l) in [1, 3, 5, 7].enumerated() { put(BuildingArt.picture(k, level: l, scale: s, isNight: isNight), 160 + Double(m) * 300, 160) } }
                }
                for (n, t) in Troop.allCases.enumerated() { for pose in TroopArt.Pose.allCases { put(TroopArt.picture(t, pose, isFoe: n % 2 == 1, scale: s, isNight: isNight), 800 + Double(n) * 82 + Double(pose.rawValue) * 0, 290 - Double(pose.rawValue) * 62) } }
                for (n, h) in Help.allCases.enumerated() { g.c.saveGState(); g.c.translateBy(x: 1440, y: 160 + Double(n) * 60); TroopArt.draw(g, h); g.c.restoreGState() }
                for (n, l) in [1, 2, 3, 5, 8].enumerated() { for i in 0..<4 { let q = Iso.point(Double(i), 0); put(BuildingArt.wall(l, 0b0011, scale: s, isNight: isNight), 800 + Double(n) * 120 + q.x, 400 + q.y) }; let q = Iso.point(3, 1); put(BuildingArt.wall(l, 0b1100, scale: s, isNight: isNight), 800 + Double(n) * 120 + q.x, 400 + q.y) }
            }
            try? NSBitmapImageRep(cgImage: p.image).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path + (isNight ? "-night.png" : "-day.png")))
        }
        exit(0)
    }
}
#endif

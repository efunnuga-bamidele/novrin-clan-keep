import AppKit
@testable import KeepCore
@testable import NovrinClanKeep
import SwiftUI
import Testing

/// What the drawings must show, measured in their pixels.
@MainActor @Suite struct LookTests {
    /// Red, green, blue and cover of each pixel, upper row first.
    private func pixels(_ i: CGImage) -> [[Int]] {
        var d = [UInt8](repeating: 0, count: i.width * i.height * 4)
        CGContext(data: &d, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            .draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
        return stride(from: 0, to: d.count, by: 4).map { n in (0..<4).map { Int(d[n + $0]) } }
    }
    /// The pixel that shows this point of the game; nil beyond the picture.
    private func spot(_ p: NovrinClanKeep.Picture, _ x: Double, _ y: Double) -> Int? {
        let c = Int((x + p.anchor.x * p.size.width) * 2), r = p.image.height - 1 - Int((y + p.anchor.y * p.size.height) * 2)
        return (0..<p.image.width).contains(c) && (0..<p.image.height).contains(r) ? r * p.image.width + c : nil
    }
    private func shape(_ t: Troop, _ p: TroopArt.Pose) -> [Bool] { pixels(TroopArt.picture(t, p, isFoe: false, scale: 2, isNight: false).image).map { $0[3] > 128 } }
    /// The share of both shapes that only one of them covers.
    private func apart(_ a: [Bool], _ b: [Bool]) -> Double { Double(zip(a, b).count { $0 != $1 }) / Double(max(1, zip(a, b).count { $0 || $1 })) }

    /// Every troop has its own rendered art; none stands in for another. `shapesDiffer` in ArtTests tells all of them apart.
    @Test func everyTroopHasItsOwnArt() { #expect(Art.troops == Set(Troop.allCases + [.car])) }
    @Test func aBlowIsSeen() {
        // Legs and sleeves alone give less. The herbalist strikes nobody; a glow shows the healing
        for (t, least) in [(Troop.spear, 0.25), (.slinger, 0.25), (.storm, 0.22), (.magpie, 0.2), (.bull, 0.15)] { let d = apart(shape(t, .stand), shape(t, .strike)); #expect(d > least, "\(t): \(d)") }
    }
    @Test func bullhidesHaveHorns() {
        // Near the top two tips stand apart, with nothing between
        let i = TroopArt.picture(.bull, .stand, isFoe: false, scale: 2, isNight: false).image, a = pixels(i).map { $0[3] > 128 }
        let rows = (0..<i.height).map { Array(a[$0 * i.width..<($0 + 1) * i.width]) }, top = rows.firstIndex { $0.contains(true) }!
        let gap = rows[top..<top + i.height / 5].map { row in
            guard let l = row.firstIndex(of: true), let r = row.lastIndex(of: true) else { return 0 }
            return row[l...r].split(separator: true).map(\.count).max() ?? 0
        }
        #expect(gap.count { $0 >= 12 } >= 4, "\(gap)")
    }
    /// Tiles are many edges between light and dark; cloth is smooth.
    @Test func tentsAreOfCloth() {
        func steps(_ isCloth: Bool) -> Int {
            let i = Picture.draw(CGRect(x: -50, y: -60, width: 110, height: 110), scale: 2, isNight: false) { $0.gable(0, 0, 0, 1, 1, 0.8, rgb(0xE8DCC0), end: rgb(0xA09070), over: 0.02, isCloth: isCloth) }.image, a = pixels(i)
            return a.indices.dropFirst(i.width).count { a[$0][3] == 255 && a[$0 - i.width][3] == 255 && abs(a[$0][0] - a[$0 - i.width][0]) > 12 }
        }
        #expect(steps(true) * 2 < steps(false), "\(steps(true)) \(steps(false))")
        // The great tent of a camp is striped in the cloth of the clan and cream
        let a = pixels(BuildingArt.picture(.green, level: 5, scale: 2, isNight: false).image).filter { $0[3] == 255 }
        func share(_ isSo: ([Int]) -> Bool) -> Double { Double(a.count(where: isSo)) / Double(a.count) }
        let teal = share { $0[1] > $0[0] + 50 && $0[2] > $0[0] + 40 }, cream = share { $0[0] > 190 && $0[1] > 180 && $0[2] > 140 && $0[0] >= $0[2] }
        #expect(teal > 0.1 && cream > 0.1, "\(teal) \(cream)")
    }
    /// What a building brings along belongs to its land: along the front edges of its plot, and all over a camp and a cellar, nothing keeps the green of the meadow.
    @Test(arguments: Kind.buildings) func campsBringNoMeadowAlong(_ k: Kind) throws {
        let planted: Set<Kind> = [.well, .monument, .ironmine, .woodcutter]
        let n = Double(k.size)
        func green(_ p: NovrinClanKeep.Picture, on field: RGB) throws -> Int {
            let w = p.image.width, h = p.image.height, row = p.image.bytesPerRow, d = try #require(p.image.dataProvider?.data) as Data
            return d.withUnsafeBytes { (px: UnsafeRawBufferPointer) in
                var all = 0
                for y in 0..<h { for x in 0..<w {
                    let q = CGPoint(x: (Double(x) + 0.5) / 2 - p.anchor.x * p.size.width, y: (Double(h - y) - 0.5) / 2 - p.anchor.y * p.size.height), e = Iso.ground(q), i = y * row + x * 4
                    guard k == .green || k == .cellar || (q.y < -n * Iso.quarter && max(e.x, e.y) > n - 0.22) else { continue }
                    // As it is seen: what is see-through shows the land
                    let gone = Double(255 - px[i + 3]), r = Double(px[i]) + field.x * gone, g = Double(px[i + 1]) + field.y * gone, b = Double(px[i + 2]) + field.z * gone
                    if g > 60, g - b > g * 0.5, g - r > g * 0.15 { all += 1 }
                } }
                return all
            }
        }
        for level in [1, 3, 5, 8] {
            let meadow = try green(BuildingArt.picture(k, level: level, scale: 2, isNight: false), on: RGB(1, 1, 1))
            #expect(meadow > (k == .fishery ? 5 : 30), "\(k) \(level): \(meadow)")
            for land in Land.allCases where land != .vale {
                let there = try green(BuildingArt.picture(k, level: level, land: land, scale: 2, isNight: false), on: GroundArt.look(land).field)
                // Bushes that were planted stay green everywhere; the grass of the vale goes. The Beast Yard has one small bush at the front corner
                #expect(planted.contains(k) ? there * 5 <= meadow * 4 : k == .beastyard ? there * 6 <= meadow : there * 20 <= meadow, "\(k) \(level), \(land): \(there) of \(meadow)")
            }
        }
    }

    // MARK: Paths

    @Test func pathsFollowTheVillage() throws {
        let m = FieldScene(); var l = FieldLook(); l.base = Demo.realm(5).base
        m.show(l, sharpness: 1)
        let first = m.paths
        l.base.walls.remove(try #require(l.base.walls.min())); m.show(l, sharpness: 1)
        #expect(m.paths === first, "walls do not change the paths")
        let b = try #require(l.base.buildings.last)
        l.ghost = .init(kind: b.kind, level: b.level, at: b.at, isGood: true, id: b.id); m.show(l, sharpness: 1)
        #expect(m.paths !== first && first.parent == nil)
        let c = VillagePaths.centers(l.base)
        #expect(VillagePaths.centers(l.base, without: b.id).count == c.count - 1)
        #expect(VillagePaths.links(c).count == c.count - 1)
    }
    /// Who stands on a street needs no path of its own beside it.
    @Test func aStreetServesItsHouses() throws {
        var b = Demo.realm(5).base
        #expect(VillagePaths.served(b).isEmpty)
        let h = try #require(b.buildings.first { $0.kind != .keep && b.isLand(Spot($0.at.x - 1, $0.at.y)) })
        b.ground[Spot(h.at.x - 1, h.at.y)] = .road
        #expect(VillagePaths.served(b).contains(CGPoint(x: Double(h.at.x) + Double(h.kind.size) / 2, y: Double(h.at.y) + Double(h.kind.size) / 2)))
        b.ground[Spot(h.at.x - 1, h.at.y)] = .water
        #expect(VillagePaths.served(b).isEmpty)
    }
    @Test func pathsStayOnLand() {
        for v in Campaign.villages { for l in VillagePaths.links(VillagePaths.centers(v.base)) { for p in [l.from, l.control, l.to] { #expect((1...31).contains(p.x) && (1...31).contains(p.y)) } } }
    }

    // MARK: Over the field

    /// Wherever the village lies, a click reaches it, also through the wood round the field map. The map itself takes its clicks, to go there. Only the corner with the three zoom buttons and the Elder's line at the bottom are others'.
    @Test(arguments: [CGSize(width: 1400, height: 820), CGSize(width: 760, height: 540)]) func clicksGoThroughTheMap(_ size: CGSize) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-look-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true; m.set(Demo.realm(5)); m.settings.showsElder = false
        let w = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false), h = NSHostingView(rootView: VillagePage(model: m))
        w.isReleasedWhenClosed = false; w.contentView = h; h.frame = CGRect(origin: .zero, size: size)
        for _ in 0..<5 { h.layoutSubtreeIfNeeded(); try await Task.sleep(for: .milliseconds(30)) }
        #expect(m.field.window === w && m.field.bounds.width > 400)
        let f = m.field.bounds
        func pads(_ v: NSView) -> [NSView] { (v is MapPad.Pad ? [v] : []) + v.subviews.flatMap(pads) }
        let map = pads(h)
        #expect(map.count == (size.width > 900 ? 1 : 0))
        var onMap = 0, through = 0
        for x in stride(from: f.width - 170, to: f.width - 20, by: 15) { for y in stride(from: f.height - 120, to: f.height - 20, by: 15) {
            let at = m.field.convert(NSPoint(x: x, y: y), to: nil), hit = h.hitTest(h.superview!.convert(at, from: nil))
            if let p = map.first, p.bounds.contains(p.convert(at, from: nil)) { onMap += 1; #expect(hit === p, "\(x) \(y)") } else { through += 1; #expect(hit === m.field || hit?.isDescendant(of: m.field) == true, "\(x) \(y)") }
        } }
        #expect(through > 5 && (onMap > 5) == !map.isEmpty)
        #expect(!FieldCompass.hasRoom(CGSize(width: 760, height: 500)) && FieldCompass.hasRoom(CGSize(width: 1300, height: 740)))
    }

    /// In a battle too: the card takes only the clicks on itself, and the field ends above the battle bar.
    @Test(arguments: [CGSize(width: 926, height: 610), CGSize(width: 1486, height: 950)]) func clicksGoThroughTheMapRoundACard(_ size: CGSize) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-look-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false); m.hidesWelcome = true; m.set(Demo.realm(5, army: 0)); m.scout(.village(9)); Demo.lead(m, side: 6, seconds: 2); m.callHome()
        let w = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false), h = NSHostingView(rootView: FightPage(model: m, fight: try #require(m.fight)))
        w.isReleasedWhenClosed = false; w.contentView = h; h.frame = CGRect(origin: .zero, size: size)
        for _ in 0..<5 { h.layoutSubtreeIfNeeded(); try await Task.sleep(for: .milliseconds(30)) }
        #expect(m.question == .callHome && m.field.window === w)
        let f = m.field.bounds
        #expect(m.field.convert(f, to: nil).minY >= BattleBar.high && f.height > 300)
        func isField(_ x: Double, _ y: Double) -> Bool { let hit = h.hitTest(h.superview!.convert(m.field.convert(NSPoint(x: x, y: y), to: nil), from: nil)); return hit === m.field || hit?.isDescendant(of: m.field) == true }
        for x in stride(from: f.midX - 220, through: f.midX + 220, by: 40) { for y in [20, f.height - 20] { #expect(isField(x, y), "\(x) \(y)") } }
        for y in stride(from: 20, to: f.height - 20, by: 40) { for x in [f.midX - 250, f.midX + 250] { #expect(isField(x, y), "\(x) \(y)") } }
    }

    /// The coin jumps for a gift or a raid, not for what the quarries bring each second, nor when something is paid.
    @Test func onlyGreatGainsMakeTheCoinJump() {
        #expect(ResourceBar.isWorthAPulse(from: 100, to: 400, flow: 600) && ResourceBar.isWorthAPulse(from: 0, to: 30, flow: 0))
        #expect(!ResourceBar.isWorthAPulse(from: 100, to: 110, flow: 600) && !ResourceBar.isWorthAPulse(from: 400, to: 100, flow: 600))
    }

    // MARK: Pages

    @Test func everyPageHasItsKeyAndPicture() {
        let menu = AppModel.Page.menu
        #expect(Set(menu.map(\.1)) == Set(AppModel.Page.allCases) && Set(menu.map(\.2)).count == menu.count)
        #expect(menu.map { $0.1.rawValue } == RootView.sections.map(\.id) && menu.map(\.0) == RootView.sections.map(\.title))
        #expect(Set(RootView.sections.map { String(describing: $0.emblem) }).count == menu.count)
    }
}

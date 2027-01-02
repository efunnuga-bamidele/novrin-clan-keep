import Foundation
import KeepCore
import KeepView
import SpriteKit

/// People, animals, carts, boats, trains and aircraft of the own village. They only show what goes on: nothing in the rules depends on them.
@MainActor final class Crowd {
    /// Where somebody may go, made anew when the village changes.
    struct Map: Equatable {
        private(set) var free: Set<Spot> = [], roads: Set<Spot> = []
        init() {}
        init(_ b: Base) {
            let taken = Set(b.buildings.flatMap { h in (0..<h.kind.size).flatMap { x in (0..<h.kind.size).map { Spot(h.at.x + x, h.at.y + $0) } } })
            for y in b.land { for x in b.land {
                let s = Spot(x, y), g = b.ground[s]
                if g?.isRoad == true { roads.insert(s) }
                if !taken.contains(s), !b.walls.contains(s), g == nil || g!.isRoad { free.insert(s) }
            } }
        }
        static func beside(_ s: Spot) -> [Spot] { [Spot(s.x + 1, s.y), Spot(s.x - 1, s.y), Spot(s.x, s.y + 1), Spot(s.x, s.y - 1)] }
        /// The next square of a stroll: rather along a road and straight on than back.
        func next(_ s: Spot, from: Spot?, chance: Double) -> Spot? {
            let all = Self.beside(s).filter(free.contains).map { t in
                (t, t == from ? 0.15 : (roads.contains(t) ? 7.0 : 1) * (from.map { t.x - s.x == s.x - $0.x && t.y - s.y == s.y - $0.y } == true ? 4 : 1))
            }
            var left = chance * all.reduce(0) { $0 + $1.1 }
            for (t, w) in all { left -= w; if left <= 0 { return t } }
            return all.last?.0
        }
        /// Where no road leads out: to the far end of the roads.
        static func round(_ b: Base, _ h: Building) -> [Spot]? {
            let n = h.kind.size
            var line = (0..<n).flatMap { i in [Spot(h.at.x + i, h.at.y - 1), Spot(h.at.x + i, h.at.y + n), Spot(h.at.x - 1, h.at.y + i), Spot(h.at.x + n, h.at.y + i)] }.filter { b.ground[$0]?.isRoad == true }, from: [Spot: Spot] = [:], i = 0
            for s in line { from[s] = s }
            while i < line.count { let s = line[i]; i += 1; for t in beside(s) where b.ground[t]?.isRoad == true && from[t] == nil { from[t] = s; line.append(t) } }
            guard var at = line.last else { return nil }
            var way = [at]
            while let p = from[at], p != at { way.append(p); at = p }
            return way.count > 3 ? way.reversed() : nil
        }
        /// The shortest way from a building to the edge of the land, and some squares beyond it.
        static func way(_ b: Base, _ h: Building, _ lane: Lane) -> [Spot]? {
            func isOn(_ s: Spot) -> Bool { guard let g = b.ground[s] else { return false }; return switch lane { case .road: g.isRoad; case .rail: g.isRail; default: g.isWater } }
            let n = h.kind.size
            var from: [Spot: Spot] = [:], line = (0..<n).flatMap { i in [Spot(h.at.x + i, h.at.y - 1), Spot(h.at.x + i, h.at.y + n), Spot(h.at.x - 1, h.at.y + i), Spot(h.at.x + n, h.at.y + i)] }.filter(isOn), i = 0
            for s in line { from[s] = s }
            while i < line.count {
                let s = line[i]; i += 1
                if let out = beside(s).first(where: { !b.isLand($0) }) {
                    var way = [s], at = s
                    while let p = from[at], p != at { way.append(p); at = p }
                    way.reverse()
                    for k in 1...5 { way.append(Spot(s.x + (out.x - s.x) * k, s.y + (out.y - s.y) * k)) }
                    return way
                }
                for t in beside(s) where isOn(t) && from[t] == nil { from[t] = s; line.append(t) }
            }
            return nil
        }
    }
    private struct Walker {
        let name: String, home: Int?, node: SKSpriteNode, speed: Double, aside: CGPoint
        var at: Spot, to: Spot, from: Spot? = nil, part = 0.0, rest = 0.0, walked = 0.0, pose = "", face = (x: 1, y: 0)
    }
    private struct Ride {
        let id: Int, vehicle: Vehicle, nodes: [SKSpriteNode]
        var way: [Spot]
        /// The building it belongs to, and how many squares the way goes on over the land.
        let house: Building
        var edge: Double
        /// Squares from the building, and whether it is coming home.
        var gone = 0.0, isHome = false, wait = 0.0, poses: [String]
    }

    static let folk = 6
    let layer = SKNode()
    /// Dresses a node with a picture of the sheets.
    private let dress: (SKSpriteNode, String) -> Void, has: (String) -> Bool
    /// Whoever's picture is still being drawn keeps the one he has; without one he is not yet to be seen.
    private let isReady: (String) -> Bool
    private var map = Map(), base = Base(), people = 0, roads = 0, busy: Set<Int> = [], level: [Int: Int] = [:]
    private var walkers: [Walker] = [], rides: [Ride] = []
    private var dice: UInt64 = 7
    private(set) var clock = 0.0
    var count: (walkers: Int, rides: Int) { (walkers.count, rides.count) }
    /// For tests: where everybody stands.
    var places: [Spot] { walkers.flatMap { [$0.at, $0.to] } }

    /// For tests: the nodes of each vehicle, and where it is: squares from its building, and whether it waits there.
    var traffic: [(vehicle: Vehicle, nodes: [SKSpriteNode], gone: Double, edge: Double, waitsAtHome: Bool)] { rides.map { ($0.vehicle, $0.nodes, $0.gone, $0.edge, $0.wait > 0 && !$0.isHome) } }

    init(has: @escaping (String) -> Bool = Art.has, isReady: @escaping (String) -> Bool = { _ in true }, dress: @escaping (SKSpriteNode, String) -> Void) { self.has = has; self.isReady = isReady; self.dress = dress }

    private func chance() -> Double {
        dice &+= 0x9E3779B97F4A7C15
        var z = dice
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return Double((z ^ (z >> 31)) >> 11) / 9007199254740992
    }

    /// The village as it stands now. `isNew`: every picture has to be drawn anew.
    func show(_ b: Base, people n: Int, busy now: Set<Int>, roads tier: Int = 0, isNew: Bool) {
        if isNew { for i in walkers.indices { walkers[i].pose = "" }; for i in rides.indices { rides[i].poses = rides[i].poses.map { _ in "" } } }
        guard b != base || n != people || now != busy || tier != roads else { return }
        roads = tier
        if b != base { base = b; map = Map(b) }
        people = n; busy = now
        // Whoever stands where something was built goes somewhere else
        let gone = walkers.filter { !map.free.contains($0.at) || !map.free.contains($0.to) || ($0.home.map { id in !b.buildings.contains { $0.id == id } } ?? false) }
        gone.forEach { $0.node.removeFromParent() }
        walkers.removeAll { w in gone.contains { $0.node === w.node } }
        let wanted = n == 0 ? 0 : min(26, 3 + n / 9), here = walkers.count { $0.home == nil }
        if here < wanted { for k in here..<wanted { add("folk\(k % Self.folk)", home: nil, speed: 0.5 + chance() * 0.25) } } else if here > wanted {
            for _ in wanted..<here { if let i = walkers.lastIndex(where: { $0.home == nil }) { walkers.remove(at: i).node.removeFromParent() } }
        }
        for h in b.buildings {
            guard let (name, most) = Self.herd(h) else { continue }
            let here = walkers.count { $0.home == h.id }
            if here < most { for _ in here..<most { add(name, home: h.id, speed: name == "hen" ? 0.4 : 0.22) } }
        }
        let errands = errands(b, now)
        func vehicle(_ h: Building) -> Vehicle? { now.contains(h.id) ? Vehicle(h.kind, h.level) : errands.contains(h.id) ? [.cart, .wagon, .lorry][min(2, tier)] : nil }
        rides.removeAll { r in
            let h = b.building(r.id), stays = h.map { vehicle($0) == r.vehicle && way($0) == r.way } ?? false
            if !stays { r.nodes.forEach { $0.removeFromParent() } }
            return !stays
        }
        for h in b.buildings where (now.contains(h.id) || errands.contains(h.id)) && !rides.contains(where: { $0.id == h.id }) {
            guard let v = vehicle(h), has("\(v.rawValue)-front"), let w = way(h) else { continue }
            let nodes = (0..<(v == .train ? 4 : 1)).map { _ in SKSpriteNode() }
            nodes.forEach { $0.isHidden = true; layer.addChild($0) }
            rides.append(Ride(id: h.id, vehicle: v, nodes: nodes, way: w, house: h, edge: edge(w), wait: chance() * 3, poses: nodes.map { _ in "" }))
        }
    }
    /// People with a cart of their own, so that roads are never empty: a few houses spread over the village, a Depot and a Market first.
    private func errands(_ b: Base, _ now: Set<Int>) -> Set<Int> {
        guard map.roads.count > 8 else { return [] }
        let most = min(5, 1 + map.roads.count / 40) - b.buildings.count { now.contains($0.id) && $0.kind == .depot }
        let all = b.buildings.filter { h in !now.contains(h.id) && h.kind != .mine && (-1...h.kind.size).contains { i in [Spot(h.at.x + i, h.at.y - 1), Spot(h.at.x + i, h.at.y + h.kind.size), Spot(h.at.x - 1, h.at.y + i), Spot(h.at.x + h.kind.size, h.at.y + i)].contains(where: map.roads.contains) } }
        guard most > 0, !all.isEmpty else { return [] }
        let first = all.filter { $0.kind == .depot || $0.kind == .market }.prefix(most), rest = all.filter { h in !first.contains(h) }
        let spread = (0..<min(rest.count, most - first.count)).map { rest[(2 * $0 + 1) * rest.count / (2 * (most - first.count))] }
        return Set((first + spread).filter { Map.way(b, $0, .road) ?? Map.round(b, $0) != nil }.map(\.id))
    }
    /// The view was turned. An aircraft starts along the runway of its picture, which stays as it is; all others keep their way over the land.
    var turn = Turn() { didSet {
        guard turn != oldValue else { return }
        for i in rides.indices where rides[i].vehicle == .plane { if let w = way(rides[i].house) { rides[i].way = w; rides[i].edge = edge(w) } }
        move(0)
    } }
    private func edge(_ w: [Spot]) -> Double { Double(w.firstIndex { !base.isLand($0) } ?? w.count) - 0.5 }
    private func way(_ h: Building) -> [Spot]? {
        guard busy.contains(h.id), let l = h.kind.way else { return Map.way(base, h, .road) ?? Map.round(base, h) }
        // Over the roofs and away
        let at = turn.spot(h.at, size: h.kind.size)
        return l == .air ? (0...34).map { turn.back.spot(Spot(at.x + 1, at.y + 1 - $0)) } : Map.way(base, h, l)
    }
    /// The animals that graze round a building.
    private static func herd(_ h: Building) -> (String, Int)? {
        switch h.kind { case .henhouse: ("hen", 3 + h.level / 3); case .cowshed: ("cow", 2 + h.level / 4); case .sheepfold: ("sheep", 3 + h.level / 3); default: nil }
    }
    private func near(_ home: Int) -> [Spot] {
        guard let h = base.building(home) else { return [] }
        return (-2..<(h.kind.size + 2)).flatMap { y in (-2..<(h.kind.size + 2)).map { Spot(h.at.x + $0, h.at.y + y) } }.filter { map.free.contains($0) && !map.roads.contains($0) }
    }
    private func add(_ name: String, home: Int?, speed: Double) {
        guard has("\(name)-front-stand") else { return }
        let all = home.map(near) ?? (map.roads.count > 8 ? map.roads.filter(map.free.contains).sorted() : map.free.sorted())
        guard !all.isEmpty else { return }
        let s = all[Int(chance() * Double(all.count))], node = SKSpriteNode()
        layer.addChild(node)
        walkers.append(Walker(name: name, home: home, node: node, speed: speed, aside: CGPoint(x: 0.28 + chance() * 0.44, y: 0.28 + chance() * 0.44), at: s, to: s, rest: chance() * 4))
    }

    /// Everybody goes on for `t` seconds.
    func move(_ t: Double) {
        clock += t
        for i in walkers.indices { walk(i, t) }
        for i in rides.indices { ride(i, t) }
    }
    private func walk(_ i: Int, _ t: Double) {
        var w = walkers[i]
        defer { walkers[i] = w }
        if w.rest > 0 { w.rest -= t } else if w.at == w.to {
            let to: Spot? = if let h = w.home { Map.beside(w.at).filter(Set(near(h)).contains).randomElement(chance()) } else { map.next(w.at, from: w.from, chance: chance()) }
            if let to { w.to = to; w.part = 0 } else { w.rest = 3 }
        } else {
            w.part += t * w.speed; w.walked += t * w.speed
            if w.part >= 1 {
                w.from = w.at; w.at = w.to; w.part = 0
                if chance() < (w.home == nil ? 0.08 : 0.6) { w.rest = 1.5 + chance() * (w.home == nil ? 4 : 9) }
            }
        }
        let x = Double(w.at.x) + Double(w.to.x - w.at.x) * w.part + w.aside.x, y = Double(w.at.y) + Double(w.to.y - w.at.y) * w.part + w.aside.y
        let dx = w.to.x - w.at.x, dy = w.to.y - w.at.y, isStep = w.rest <= 0 && w.at != w.to
        if isStep { w.face = (dx, dy) }
        let face = turn.direction(w.face.x, w.face.y), isAway = face.0 + face.1 < 0, at = turn.point(x, y)
        w.node.xScale = face.0 - face.1 < 0 ? -1 : 1
        let frames = w.home == nil ? 8.0 : 4, pose = "\(w.name)-\(isAway ? "back" : "front")-\(isStep ? "walk\(Int(w.walked / (w.home == nil ? 0.5 : 0.4) * frames) % Int(frames))" : "stand")"
        if pose != w.pose, isReady(pose) { dress(w.node, pose); w.pose = pose }
        w.node.position = Iso.point(at.0, at.1)
        w.node.zPosition = 5 + (at.0 + at.1) * 10
    }
    private func ride(_ i: Int, _ t: Double) {
        var r = rides[i]
        defer { rides[i] = r }
        if r.wait > 0 { r.wait -= t; if r.wait > 0 { return } }
        let isAir = r.vehicle == .plane, end = Double(r.way.count - 1)
        // An aircraft is slow on the ground and quick above it
        let speed = (isAir ? 1.2 + min(6, r.gone * 0.7) : 0.55 + Double(r.vehicle.speed) / 170)
        r.gone += r.isHome ? -t * speed : t * speed
        // A train is home when its last waggon is
        if r.gone > end + 3 || (r.gone < -0.98 * Double(r.nodes.count - 1) && r.isHome) {
            r.gone = r.isHome ? 0 : end + 2.9
            r.isHome.toggle()
            r.wait = r.isHome ? 5 + chance() * 12 : 3 + chance() * 6
            if r.isHome || r.nodes.count > 1 { r.nodes.forEach { $0.isHidden = true } }
            return
        }
        for (k, n) in r.nodes.enumerated() {
            // The waggons come behind, whichever way it goes
            let d = r.gone - Double(k) * 0.98 * (r.isHome ? -1 : 1), a = min(end, max(0, d)), q = min(r.way.count - 2, Int(a)), f = a - Double(q), one = r.way[q], two = r.way[q + 1]
            n.isHidden = d < 0 || d > end
            guard !n.isHidden else { continue }
            let (x, y) = turn.point(Double(one.x) + Double(two.x - one.x) * f + 0.5, Double(one.y) + Double(two.y - one.y) * f + 0.5), s = r.isHome ? -1 : 1, (dx, dy) = turn.direction((two.x - one.x) * s, (two.y - one.y) * s)
            let high = isAir ? max(0, a - 4) * 0.42 : 0, pose = "\(k == 0 ? r.vehicle.rawValue : "waggon")-\(dx + dy < 0 ? "back" : "front")"
            if r.poses[k] != pose, isReady(pose) { dress(n, pose); r.poses[k] = pose }
            n.xScale = dx - dy < 0 ? -1 : 1
            n.position = Iso.point(x, y, high)
            var z = 6 + (x + y) * 10
            // The runway lies on the picture of its own airfield
            if isAir { z = high > 0 ? 4600 : max(z, FieldScene.z(r.house.kind, turn.spot(r.house.at, size: r.house.kind.size)) + 2) }
            // A boat goes through below a bridge, with its bow and stern too
            if r.vehicle == .boat || r.vehicle == .ship { for m in max(0, q - 1)...min(r.way.count - 1, q + 2) where abs(Double(m) - a) < 1.6 && [.bridge, .railBridge].contains(base.ground[r.way[m]]) { z = min(z, FieldScene.bridge(turn.spot(r.way[m])) - 0.5) } }
            n.zPosition = z
            // It comes out of the distance and goes into it: on the ground at the edge of the land, in the air beyond it
            n.alpha = min(1, max(0, isAir ? (r.edge + 4 - a) / 4 : (r.edge - a) / 2.5))
        }
    }
    func hide(_ on: Bool) { layer.isHidden = on }
}
private extension Array {
    func randomElement(_ chance: Double) -> Element? { isEmpty ? nil : self[Swift.min(count - 1, Int(chance * Double(count)))] }
}

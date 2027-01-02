// Roads by themselves: one net that joins all buildings, as somebody would plan it.

/// Where roads would lie. Nothing is removed or moved for them.
public struct RoadPlan: Equatable, Sendable {
    /// The new squares, from the Keep outwards: as many of them as can be paid for always hang together.
    public internal(set) var squares: [Spot] = []
    /// Buildings no road can reach.
    public internal(set) var missed: [Int] = []
    /// A way leads to the edge of the land, for carts and lorries.
    public internal(set) var leadsOut = false
    public init() {}
    public static func price(_ n: Int) -> Kind.Price { Kind.Price(stone: Ground.road.price.stone * n) }
    public var price: Kind.Price { Self.price(squares.count) }
}

extension Base {
    /// One net of roads over free squares that joins every building: first a street from the Keep (or its nearest neighbour, if closed walls stand round it) to the edge of the land, then straight streets with many buildings along them, then the shortest ways to the rest. What lies there already is used. Water is crossed by bridges; walls and rails are left alone, so a net goes out only where the walls have a gap. Mines need no road.
    public var plannedRoads: RoadPlan { var p = Planner(self); return p.plan() }
}

private struct Planner {
    private enum Square: UInt8 { case taken, free, water, road }
    private let base: Base, low: Int, side: Int
    private var squares: [Square], beside: [[Int]]
    private var net: [Bool], isServed: [Bool]
    private let steps: [Int]

    init(_ b: Base) {
        let land = b.land, w = land.count
        base = b; low = land.lowerBound; side = w
        func index(_ s: Spot) -> Int { (s.y - land.lowerBound) * w + s.x - land.lowerBound }
        var all = Array(repeating: Square.free, count: w * w), by = Array(repeating: [Int](), count: w * w)
        for (s, g) in b.ground { all[index(s)] = g.isRoad ? .road : g == .water ? .water : .taken }
        for s in b.walls { all[index(s)] = .taken }
        for h in b.buildings { for s in h.spots { all[index(s)] = .taken } }
        for (n, h) in b.buildings.enumerated() where h.kind != .mine {
            let k = h.kind.size
            for i in 0..<k { for s in [Spot(h.at.x + i, h.at.y - 1), Spot(h.at.x + i, h.at.y + k), Spot(h.at.x - 1, h.at.y + i), Spot(h.at.x + k, h.at.y + i)] where b.isLand(s) { by[index(s)].append(n) } }
        }
        squares = all; beside = by
        net = Array(repeating: false, count: w * w)
        isServed = b.buildings.map { $0.kind == .mine }
        steps = [1, w, -1, -w]
    }
    private func spot(_ i: Int) -> Spot { Spot(i % side + low, i / side + low) }
    private func isEdge(_ i: Int) -> Bool { let x = i % side, y = i / side; return x == 0 || y == 0 || x == side - 1 || y == side - 1 }
    /// The square beside this one where a road may lie.
    private func next(_ i: Int, _ d: Int) -> Int? {
        let x = i % side
        guard !(d == 0 && x == side - 1), !(d == 2 && x == 0) else { return nil }
        let t = i + steps[d]
        return t >= 0 && t < squares.count && squares[t] != .taken ? t : nil
    }
    private func isNet(_ i: Int, _ d: Int) -> Bool { next(i, d).map { net[$0] } ?? false }

    mutating func plan() -> RoadPlan {
        var out = RoadPlan()
        let doors = start()
        if !doors.isEmpty {
            // Out of the village, or at least past the Keep
            if let way = way(from: doors, to: { $0.isEdge($1) }) { add(way) } else if let way = way(from: doors, to: { !$0.beside[$1].isEmpty }) { add(way) }
            streets()
            join()
            prune()
            out.squares = order(doors)
            out.leadsOut = net.indices.contains { net[$0] && isEdge($0) }
        }
        let reached = Set(net.indices.filter { net[$0] }.flatMap { beside[$0] })
        out.missed = base.buildings.indices.filter { base.buildings[$0].kind != .mine && !reached.contains($0) }.map { base.buildings[$0].id }
        return out
    }

    /// Where most buildings can be reached: the squares round the Keep, or, if it is walled in, round the building nearest to it.
    private func start() -> [Int] {
        var area = Array(repeating: -1, count: squares.count), reach: [Set<Int>] = []
        for i in squares.indices where squares[i] != .taken && area[i] < 0 {
            var open = [i], all = Set<Int>()
            area[i] = reach.count
            while let s = open.popLast() {
                all.formUnion(beside[s])
                for d in 0..<4 { if let t = next(s, d), area[t] < 0 { area[t] = reach.count; open.append(t) } }
            }
            reach.append(all)
        }
        guard let a = reach.indices.max(by: { (reach[$0].count, $1) < (reach[$1].count, $0) }), let keep = base.buildings.first(where: { $0.kind == .keep }) else { return [] }
        // A Keep behind a closed wall of its own does not keep all others from having roads
        func far(_ n: Int) -> Int { abs(base.buildings[n].at.x - keep.at.x) + abs(base.buildings[n].at.y - keep.at.y) }
        guard let first = reach[a].min(by: { (far($0), $0) < (far($1), $1) }) else { return [] }
        return squares.indices.filter { area[$0] == a && beside[$0].contains(first) }
    }

    private mutating func add(_ way: [Int]) {
        var open = way
        while let i = open.popLast() {
            guard !net[i] else { continue }
            net[i] = true
            for n in beside[i] { isServed[n] = true }
            // Roads that hang on it belong to it
            for d in 0..<4 { if let t = next(i, d), squares[t] == .road, !net[t] { open.append(t) } }
        }
    }

    // MARK: Ways

    /// What a step costs: short ways, few bends, no second road right beside the first, bridges straight across.
    private func cost(_ i: Int, _ d: Int, from: Int, bends: Bool) -> Int {
        var c = switch squares[i] { case .road: 1; case .water: 45; default: 10 }
        if bends { c += 14; if squares[from] == .water { c += 400 } }
        if squares[i] != .road, !net[i], isNet(i, (d + 1) % 4) || isNet(i, (d + 3) % 4) { c += 12 }
        return c
    }
    private func way(from: [Int], to isThere: (Planner, Int) -> Bool) -> [Int]? {
        var s = Search(squares.count)
        for i in from { for d in 0..<4 { s.seed(i, d) } }
        while let (i, d) = s.pop() {
            if isThere(self, i) { return s.trace(i, d) }
            spread(&s, i, d)
        }
        return nil
    }
    private func spread(_ s: inout Search, _ i: Int, _ d: Int) {
        for e in 0..<4 where e != (d + 2) % 4 { if let t = next(i, e) { s.offer(t, e, from: i, d, cost(t, e, from: i, bends: e != d)) } }
    }
    /// The rest, each from wherever the net is nearest. The search goes on after each one, so every square is looked at only a few times.
    private mutating func join() {
        var s = Search(squares.count)
        for i in net.indices where net[i] { for d in 0..<4 { s.seed(i, d) } }
        while let (i, d) = s.pop() {
            if !net[i], beside[i].contains(where: { !isServed[$0] }) {
                let before = net
                add(s.trace(i, d))
                for n in net.indices where net[n] && !before[n] { for e in 0..<4 { s.seed(n, e) } }
            } else { spread(&s, i, d) }
        }
    }
    /// Straight streets off the net, the best first: many buildings along few squares.
    private mutating func streets() {
        var mark = Array(repeating: 0, count: isServed.count), turn = 0
        while true {
            var best: (worth: Int, way: [Int])? = nil
            for i in net.indices where net[i] && squares[i] != .water {
                for d in 0..<4 {
                    guard var t = next(i, d), !net[t] else { continue }
                    turn += 1
                    var way: [Int] = [], served = 0, worth = 0
                    while true {
                        way.append(t)
                        for n in beside[t] where !isServed[n] && mark[n] != turn { mark[n] = turn; served += 1 }
                        worth += squares[t] == .road ? 0 : squares[t] == .water ? -12 : -3
                        if served >= 3, squares[t] != .water, worth + served * 10 > best?.worth ?? 0 { best = (worth + served * 10, way) }
                        guard let n = next(t, d), !net[n], !isNet(n, (d + 1) % 4), !isNet(n, (d + 3) % 4) else { break }
                        t = n
                    }
                }
            }
            guard let best else { return }
            add(best.way)
        }
    }
    /// Takes away ends that serve nothing the rest does not serve.
    private mutating func prune() {
        var by = Array(repeating: 0, count: isServed.count)
        for i in net.indices where net[i] { for n in beside[i] { by[n] += 1 } }
        var exits = net.indices.count { net[$0] && isEdge($0) }
        var open = net.indices.filter { net[$0] }
        while let i = open.popLast() {
            guard net[i], squares[i] != .road, (0..<4).count(where: { isNet(i, $0) }) == 1, beside[i].allSatisfy({ by[$0] > 1 }), !(isEdge(i) && exits == 1) else { continue }
            net[i] = false
            if isEdge(i) { exits -= 1 }
            for n in beside[i] { by[n] -= 1 }
            for d in 0..<4 { if let t = next(i, d), net[t] { open.append(t) } }
        }
    }
    private func order(_ doors: [Int]) -> [Spot] {
        var line = doors.filter { net[$0] }, seen = net.map { !$0 }, n = 0
        for i in line { seen[i] = true }
        while n < line.count {
            let i = line[n]; n += 1
            for d in 0..<4 { if let t = next(i, d), !seen[t] { seen[t] = true; line.append(t) } }
        }
        return line.filter { squares[$0] != .road }.map(spot)
    }
}

/// The cheapest ways over squares and directions. Ties go to the lower number, so it is the same every time.
private struct Search {
    private var far: [Int], from: [Int], heap: [Int] = []
    private static let bits = 20
    init(_ n: Int) { far = Array(repeating: .max, count: n * 4); from = Array(repeating: -1, count: n * 4) }
    mutating func seed(_ i: Int, _ d: Int) { far[i * 4 + d] = 0; from[i * 4 + d] = -1; push(i * 4 + d) }
    mutating func offer(_ i: Int, _ d: Int, from f: Int, _ e: Int, _ cost: Int) {
        let c = far[f * 4 + e] + cost, n = i * 4 + d
        guard c < far[n] else { return }
        far[n] = c; from[n] = f * 4 + e
        push(c << Self.bits | n)
    }
    /// The squares from a seed to here.
    func trace(_ i: Int, _ d: Int) -> [Int] {
        var n = i * 4 + d, way = [i]
        while from[n] >= 0 { n = from[n]; way.append(n / 4) }
        return way.reversed()
    }
    mutating func pop() -> (Int, Int)? {
        while let top = heap.first {
            let last = heap.removeLast()
            if !heap.isEmpty {
                var i = 0
                while true {
                    var c = 2 * i + 1
                    guard c < heap.count else { break }
                    if c + 1 < heap.count, heap[c + 1] < heap[c] { c += 1 }
                    guard heap[c] < last else { break }
                    heap[i] = heap[c]; i = c
                }
                heap[i] = last
            }
            let n = top & (1 << Self.bits - 1)
            if far[n] == top >> Self.bits { return (n / 4, n % 4) }
        }
        return nil
    }
    private mutating func push(_ v: Int) {
        var i = heap.count
        heap.append(v)
        while i > 0, v < heap[(i - 1) / 2] { heap[i] = heap[(i - 1) / 2]; i = (i - 1) / 2 }
        heap[i] = v
    }
}

extension Realm {
    /// How many squares of a plan the stores pay for.
    public func pays(for p: RoadPlan) -> Int { min(p.squares.count, max(0, stone) / Ground.road.price.stone) }
    public func whyNotLay(_ p: RoadPlan) -> Refusal? { p.squares.isEmpty ? .unknown : pays(for: p) == 0 ? .stone(Ground.road.price.stone - stone) : nil }
    /// Lays the plan from the Keep outwards, as far as the stores pay. Where something was built since, it is left out. Returns how many squares were laid.
    @discardableResult public mutating func lay(_ p: RoadPlan) throws(Refusal) -> Int {
        if let r = whyNotLay(p) { throw r }
        let taken = base.walls.union(base.buildings.flatMap(\.spots))
        let now = p.squares.filter { base.isLand($0) && !taken.contains($0) && Ground.road.on(base.ground[$0]) != nil }.prefix(stone / Ground.road.price.stone)
        try pay(RoadPlan.price(now.count))
        for s in now { base.ground[s] = Ground.road.on(base.ground[s]) }
        return now.count
    }
    /// A village of some size without a single road: nothing will ever drive there.
    public var wantsRoads: Bool { base.buildings.count { $0.kind != .mine } >= 10 && !base.ground.values.contains(where: \.isRoad) && stone >= 60 }
}

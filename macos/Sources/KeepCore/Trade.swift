// The Market, and what drives, sails and flies to other places.

public enum Market {
    static let moods = -50...50
}
extension Goods {
    /// Coins for one, on a usual day.
    public var value: Int { [2, 2, 3, 3, 5, 9, 14, 3, 8, 2, 4, 7, 3, 3, 3, 5, 4][rawValue] }
}

/// What a vehicle moves on.
public enum Lane: Int, Codable, CaseIterable, Sendable {
    case road, water, rail, air
    public var name: String { switch self { case .road: "Road"; case .water: "Water"; case .rail: "Railway"; case .air: "Air" } }
    public var kind: Kind { switch self { case .road: .depot; case .water: .harbour; case .rail: .station; case .air: .airfield } }
    public var missing: String {
        switch self {
        case .road: "This needs a Depot, and a road from it to the edge of the land."
        case .water: "This needs a Harbour, and water from it to the edge of the land."
        case .rail: "This needs a Railway Station, and rails from it to the edge of the land."
        case .air: "This needs an Airport."
        }
    }
    /// How much of what a settlement makes comes home, in hundredths.
    public var share: Int { switch self { case .road: 60; case .water: 80; case .rail: 100; case .air: 120 } }
}
extension Kind { public var way: Lane? { Lane.allCases.first { $0.kind == self } } }

public enum Vehicle: String, CaseIterable, Sendable {
    case cart, wagon, lorry, boat, ship, train, plane
    public init?(_ k: Kind, _ level: Int) {
        switch k { case .depot: self = level < 3 ? .cart : level < 6 ? .wagon : .lorry; case .harbour: self = level < 5 ? .boat : .ship; case .station: self = .train; case .airfield: self = .plane; default: return nil }
    }
    public var name: String { switch self { case .cart: "Cart"; case .wagon: "Wagon"; case .lorry: "Lorry"; case .boat: "Boat"; case .ship: "Ship"; case .train: "Train"; case .plane: "Aircraft" } }
    public var cargo: Int { switch self { case .cart: 10; case .wagon: 20; case .lorry: 36; case .boat: 26; case .ship: 70; case .train: 90; case .plane: 30 } }
    /// In hundredths of a cart.
    public var speed: Int { switch self { case .cart: 100; case .wagon: 140; case .lorry: 260; case .boat: 110; case .ship: 160; case .train: 300; case .plane: 600 } }
}

/// A vehicle that goes back and forth to a village that was beaten once, as long as there is something to carry.
public struct Route: Codable, Equatable, Identifiable, Sendable {
    public let id: Int, from: Int, village: Int, gives: Goods
    /// What it brings home. Nil: coins.
    public let wants: Goods?
    /// Steps until it is back, of how many, and what it carries. 0: it waits at home.
    public internal(set) var left = 0, whole = 0, load = 0
    /// From leaving (0) over the other place (0.5) to being back (1).
    public var part: Double { whole > 0 ? 1 - Double(left) / Double(whole) : 0 }
    public var isAway: Bool { left > 0 }
    var isSound: Bool { id > 0 && village > 0 && village <= Campaign.villages.count && gives != wants && (0...1000).contains(whole) && (0...max(0, whole)).contains(left) && (0...1000).contains(load) }
}
extension Village {
    /// What they pay well for, and what they have too much of.
    public var wants: [Goods] { let all = Goods.allCases.count, a = (id * 5 + 9) % all, b = (id * 7 + 2) % all; return a == b ? [Goods(rawValue: a)!] : [Goods(rawValue: a)!, Goods(rawValue: b)!] }
    public var offers: [Goods] { let w = wants, all = Goods.allCases.count; return [(id * 3 + 1) % all, (id * 11 + 6) % all].map { Goods(rawValue: $0)! }.filter { !w.contains($0) } }
    /// Coins for one of these, in hundredths of its value.
    public func pays(_ g: Goods) -> Int { wants.contains(g) ? 200 : offers.contains(g) ? 70 : 125 }
    public func asks(_ g: Goods) -> Int { offers.contains(g) ? 80 : 150 }
}

extension Base {
    /// A way leads from this building to the edge of the land.
    public func leads(_ b: Building, _ w: Lane) -> Bool {
        if w == .air { return true }
        func isOn(_ s: Spot) -> Bool { guard let g = ground[s] else { return false }; return switch w { case .road: g.isRoad; case .rail: g.isRail; default: g.isWater } }
        let n = b.kind.size
        var open = (0..<n).flatMap { i in [Spot(b.at.x + i, b.at.y - 1), Spot(b.at.x + i, b.at.y + n), Spot(b.at.x - 1, b.at.y + i), Spot(b.at.x + n, b.at.y + i)] }.filter(isOn), seen = Set(open)
        while let s = open.popLast() {
            if !isLand(Spot(s.x - 1, s.y)) || !isLand(Spot(s.x + 1, s.y)) || !isLand(Spot(s.x, s.y - 1)) || !isLand(Spot(s.x, s.y + 1)) { return true }
            for t in [Spot(s.x - 1, s.y), Spot(s.x + 1, s.y), Spot(s.x, s.y - 1), Spot(s.x, s.y + 1)] where isOn(t) && seen.insert(t).inserted { open.append(t) }
        }
        return false
    }
}

extension Realm {
    // MARK: The Market

    /// Coins for that many of them at the Market now.
    public func pays(_ g: Goods, _ n: Int) -> Int { g.value * n * (100 + (life?[mood: g] ?? 0)) / 100 }
    public func asks(_ g: Goods, _ n: Int) -> Int { (g.value * n * (100 + (life?[mood: g] ?? 0)) * 3 + 199) / 200 }
    /// More or less than usual, in hundredths.
    public func mood(_ g: Goods) -> Int { life?[mood: g] ?? 0 }
    public func whyNotSell(_ g: Goods, _ n: Int) -> Refusal? { level(.market) == 0 ? .market : n <= 0 ? .unknown : have(g) < n ? .goods(g, n - have(g)) : nil }
    public func whyNotBuy(_ g: Goods, _ n: Int) -> Refusal? {
        guard level(.market) > 0 else { return .market }
        guard n > 0, n <= Self.most / 1000 else { return .unknown }
        if have(g) + n > goodsRoom { return .goodsRoom }
        return coins < asks(g, n) ? .coins(asks(g, n) - coins) : nil
    }
    /// The more is sold, the less is paid for the next, until some time has gone by.
    public mutating func sell(_ g: Goods, _ n: Int) throws(Refusal) {
        if let r = whyNotSell(g, n) { throw r }
        let all = pays(g, n)
        change { $0[g] -= n; $0.coins = min(Self.most, $0.coins + all); $0[mood: g] = max(Market.moods.lowerBound, $0[mood: g] - max(1, n / 5)) }
    }
    public mutating func buy(_ g: Goods, _ n: Int) throws(Refusal) {
        if let r = whyNotBuy(g, n) { throw r }
        let all = asks(g, n)
        change { $0[g] += n; $0.coins -= all; $0[mood: g] = min(Market.moods.upperBound, $0[mood: g] + max(1, n / 5)) }
    }
    mutating func payCoins(_ n: Int) throws(Refusal) { guard coins >= n else { throw .coins(n - coins) }; change { $0.coins -= n } }

    // MARK: Routes

    public var routes: [Route] { life?.routes ?? [] }
    public func vehicle(_ id: Int) -> Vehicle? { base.building(id).flatMap { Vehicle($0.kind, $0.level) } }
    /// How many vehicles a building has.
    public func vehicles(_ id: Int) -> Int { base.building(id).map { $0.kind.way == nil ? 0 : 1 + $0.level / 2 } ?? 0 }
    public func whyNotSend(from id: Int, to village: Int, _ gives: Goods, for wants: Goods?) -> Refusal? {
        guard let b = base.building(id), let w = b.kind.way, starCount(village) > 0, gives != wants else { return .unknown }
        guard base.leads(b, w) else { return .way(w) }
        return routes.count { $0.from == id } < vehicles(id) ? nil : .routes
    }
    @discardableResult public mutating func send(from id: Int, to village: Int, _ gives: Goods, for wants: Goods?) throws(Refusal) -> Int {
        if let r = whyNotSend(from: id, to: village, gives, for: wants) { throw r }
        let n = (life?.lastRoute ?? 0) + 1
        change { $0.lastRoute = n; $0.routes.append(Route(id: n, from: id, village: village, gives: gives, wants: wants)) }
        return n
    }
    /// What is on the way comes back unsold.
    public mutating func stop(route id: Int) {
        guard let r = routes.first(where: { $0.id == id }) else { return }
        change { $0.routes.removeAll { $0.id == id }; $0[r.gives] = min(Self.most, $0[r.gives] + r.load) }
    }
    /// Seconds there and back.
    public func journey(from id: Int, to village: Int) -> Int {
        guard let v = vehicle(id) else { return 0 }
        let stable = [Vehicle.cart, .wagon].contains(v) ? 100 - 5 * min(8, level(.stable)) - 2 * max(0, level(.stable) - 8) : 100
        return max(10, (120 + 10 * village) * 100 / v.speed * stable / 100 / 10 * 10)
    }
    /// What a full load of it brings there: so many of what is wanted, or coins.
    public func gain(_ gives: Goods, _ load: Int, village: Int, for wants: Goods?) -> Int {
        guard Campaign.villages.indices.contains(village - 1) else { return 0 }
        let v = Campaign.villages[village - 1], coins = gives.value * load * v.pays(gives) / 100
        return wants.map { coins * 100 / ($0.value * v.asks($0)) } ?? coins
    }
    /// Nobody leaves for what has no room at home. A load that is larger than the whole store goes when the store is half empty.
    private func hasRoom(_ r: Route, _ v: Vehicle, _ l: Life, _ room: Int) -> Bool {
        guard let g = r.wants else { return true }
        let free = room - l[g]
        return free >= gain(r.gives, v.cargo, village: r.village, for: g) || free * 2 >= max(1, room)
    }
    /// It stands at home because what it would bring has no room.
    public func isFull(_ r: Route) -> Bool { vehicle(r.from).map { v in !r.isAway && have(r.gives) >= v.cargo && !hasRoom(r, v, life ?? Life(), goodsRoom) } ?? false }
    func drive(_ l: inout Life, _ c: Census, _ open: Set<Int>, _ out: inout Passed) {
        for n in l.routes.indices {
            var r = l.routes[n]
            if r.left > 0 {
                r.left -= 1
                if r.left == 0 {
                    let won = gain(r.gives, r.load, village: r.village, for: r.wants)
                    if let g = r.wants {
                        let came = min(won, max(0, c.room - l[g])), sold = (won - came) * g.value
                        l[g] += came; out.goods[g, default: 0] += came
                        // What finds no room any more is sold on the way
                        l.coins = min(Self.most, l.coins + sold); out.coins += sold
                    } else { l.coins = min(Self.most, l.coins + won); out.coins += won }
                    r.load = 0; r.whole = 0
                }
            }
            // A full load or nothing, so that no train carries a single egg
            if r.left == 0, open.contains(r.from), let v = vehicle(r.from), l[r.gives] >= v.cargo, hasRoom(r, v, l, c.room) {
                l[r.gives] -= v.cargo
                r.load = v.cargo; r.whole = journey(from: r.from, to: r.village) / Int(Self.beat); r.left = r.whole
            }
            l.routes[n] = r
        }
        let lanes = Set(base.buildings.filter { open.contains($0.id) }.compactMap(\.kind.way))
        for t in l.towns {
            guard let w = t.way, lanes.contains(w) else { continue }
            for g in t.site.makes {
                let all = l[part: g] + Kind.makes(t.level) * w.share * 10 / 6, came = min(all / 1000, max(0, c.room - l[g]))
                l[part: g] = all % 1000
                if came > 0 { l[g] += came; out.goods[g, default: 0] += came }
            }
        }
    }
}

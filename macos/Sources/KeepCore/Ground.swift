// Water, roads and rails: drawn by the player, square by square.

extension Ground {
    /// What the player lays. Bridges come by themselves where a way meets water.
    public static let laid: [Ground] = [.road, .rail, .water]
    public var name: String { switch self { case .water: "Water"; case .road: "Road"; case .rail: "Rails"; case .bridge: "Bridge"; case .railBridge: "Railway Bridge" } }
    /// Of one square. A bridge is paid for as what it is made of: water, and the way over it.
    public var price: Kind.Price {
        switch self {
        case .water: Kind.Price(stone: 4)
        case .road: Kind.Price(stone: 3)
        case .rail: Kind.Price(stone: 6, goods: [.steel: 1])
        case .bridge: Kind.Price(stone: 7)
        case .railBridge: Kind.Price(stone: 10, goods: [.steel: 1])
        }
    }
    /// What becomes of a square when this is laid on what lies there. Nil: it cannot be.
    func on(_ old: Ground?) -> Ground? {
        switch (self, old) {
        case (.water, nil), (.road, nil), (.rail, nil): self
        case (.road, .water), (.water, .road): .bridge
        case (.rail, .water), (.water, .rail): .railBridge
        default: nil
        }
    }
}

extension Realm {
    public func whyNotPay(_ p: Kind.Price) -> Refusal? { do throws(Refusal) { try check(p); return nil } catch { return error } }
    public func whyNotLay(_ g: Ground, at s: Spot) -> Refusal? {
        guard Ground.laid.contains(g) else { return .unknown }
        guard base.isLand(s), !base.walls.contains(s), base.building(at: s) == nil, g.on(base.ground[s]) != nil else { return .place }
        do throws(Refusal) { try check(g.price); return nil } catch { return error }
    }
    /// One square. A road or rails on water become a bridge, and so does water led under them.
    public mutating func lay(_ g: Ground, at s: Spot) throws(Refusal) {
        if let r = whyNotLay(g, at: s) { throw r }
        try pay(g.price)
        base.ground[s] = g.on(base.ground[s])
    }
    /// What would be taken up here: from a bridge first the way, then the water.
    public func top(at s: Spot) -> Ground? {
        switch base.ground[s] { case .bridge: .road; case .railBridge: .rail; case let g: g }
    }
    public func whyNotClear(at s: Spot) -> Refusal? {
        guard let g = top(at: s) else { return .unknown }
        guard g == .water else { return nil }
        var dry = base
        dry.ground[s] = nil
        return dry.isWatered ? nil : .water
    }
    /// Takes it up for its full price.
    public mutating func clear(at s: Spot) throws(Refusal) {
        if let r = whyNotClear(at: s) { throw r }
        let g = top(at: s)!
        base.ground[s] = base.ground[s] == g ? nil : .water
        giveBack(g.price)
    }
}

extension Base {
    /// Everything that needs water stands beside some.
    var isWatered: Bool { buildings.allSatisfy { !$0.kind.needsWater || isByWater($0.kind, $0.at) } }
}

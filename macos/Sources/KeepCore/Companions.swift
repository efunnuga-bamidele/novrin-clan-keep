// The Beast Yard: beasts the Tamer has made friends with.
//
// One of the beasts that were driven off last may be tamed. A companion defends at home with the guard, as a `Post` of one, and is never on a raid.
// It has no level of its own: it is as strong as the Keep. The wolves a Tamer calls in battle are no companions, as they are soon gone.

extension Rules {
    /// The most companions, one for each level of the yard, and the Keep that may have one.
    public static let mostCompanions = 3
    static let yardKeep = 7
    /// Honey for each place a beast takes.
    static let taming = 100
}

extension Troop {
    /// No Troll and no great one.
    public static let tamed: [Troop] = [.wolf, .boar, .bear, .bat, .spider]
    public var isTame: Bool { Self.tamed.contains(self) }
}

extension Realm {
    public struct Companion: Codable, Equatable, Sendable {
        public internal(set) var troop: Troop
        /// Seconds of play until it is back. Nil when it is there.
        public internal(set) var rests: Double?
        var isSound: Bool { troop.isTame && (rests.map { $0 > 0 && $0 <= Rules.heroRest } ?? true) }
    }
    /// How many the yard holds.
    public var companionRoom: Int { min(Rules.mostCompanions, level(.beastyard)) }
    /// Those who were beaten in the last attack that was driven off. One of them may be tamed.
    public var tameable: [Troop] { wild?.beaten ?? [] }
    public static func tamePrice(_ t: Troop) -> Int { t.room * Rules.taming }

    public func whyNotTame(_ t: Troop) -> Refusal? {
        guard t.isTame else { return .unknown }
        let there = companions?.count ?? 0
        if companionRoom == 0 { return level < Rules.yardKeep ? .keep(Rules.yardKeep) : .build(.beastyard, 1) }
        if hero(.tamer) == nil { return .tamer }
        if there >= companionRoom { return there >= Rules.mostCompanions ? .yardFull : .build(.beastyard, there + 1) }
        if !tameable.contains(t) { return .wild }
        if raid != nil { return .busy }
        do throws(Refusal) { try check(Kind.Price(honey: Self.tamePrice(t))); return nil } catch { return error }
    }
    public mutating func tame(_ t: Troop) throws(Refusal) {
        if let r = whyNotTame(t) { throw r }
        try pay(Kind.Price(honey: Self.tamePrice(t)))
        companions = (companions ?? []) + [Companion(troop: t)]
        wild?.beaten = nil
    }
    /// Back to the woods, by its place in `companions`. Costs nothing and brings nothing.
    public mutating func letGo(_ n: Int) throws(Refusal) {
        guard companions?.indices.contains(n) == true else { throw .unknown }
        if raid != nil { throw .busy }
        companions!.remove(at: n)
        if companions!.isEmpty { companions = nil }
    }
    var companionPosts: [Post] {
        guard let all = companions, let yard = base.buildings.first(where: { $0.kind == .beastyard }) else { return [] }
        return all.filter { $0.rests == nil }.map { Post($0.troop, rank: level, count: 1, from: yard.id) }
    }
    /// Companions of one kind are all alike, so it does not matter which of them it was.
    mutating func restCompanions(_ guards: [Battle.Fighter]) {
        for g in guards where g.troop.isTame && g.until == .max && !g.isUp {
            if let n = companions?.firstIndex(where: { $0.troop == g.troop && $0.rests == nil }) { companions![n].rests = Rules.heroRest }
        }
    }
    var areCompanionsSound: Bool {
        guard wild?.beaten.map({ !$0.isEmpty && $0.allSatisfy(\.isTame) && Set($0).count == $0.count }) ?? true else { return false }
        guard let all = companions else { return true }
        return !all.isEmpty && all.count <= companionRoom && hero(.tamer) != nil && all.allSatisfy(\.isSound)
    }
}

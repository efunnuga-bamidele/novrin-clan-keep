// Other settlements of one's own. Each has a kind, grows by itself when it is paid for, and sends home what it makes once a way leads there.

public enum Site: Int, Codable, CaseIterable, Sendable {
    case woodham, millbrook, saltmere, irondale, kilnford, goldacre
    public var name: String { switch self { case .woodham: "Woodham"; case .millbrook: "Millbrook"; case .saltmere: "Saltmere"; case .irondale: "Irondale"; case .kilnford: "Kilnford"; case .goldacre: "Goldacre" } }
    public var about: String {
        switch self { case .woodham: "A hamlet in the deep wood"; case .millbrook: "Fields as far as you can see"; case .saltmere: "A harbour town by the sea"; case .irondale: "Miners under the high hills"; case .kilnford: "A town of chimneys"; case .goldacre: "Meadows, herds and weavers" }
    }
    public var makes: [Goods] {
        switch self { case .woodham: [.wood, .clay, .fruit]; case .millbrook: [.grain, .flour, .bread]; case .saltmere: [.fish, .cloth]; case .irondale: [.iron, .coal]; case .kilnford: [.bricks, .steel, .tools]; case .goldacre: [.milk, .meat, .wool, .eggs] }
    }
    /// Where it lies on the map of the country, from 0 to 1, home being in the middle.
    public var place: (x: Double, y: Double) { switch self { case .woodham: (0.2, 0.25); case .millbrook: (0.3, 0.76); case .saltmere: (0.87, 0.7); case .irondale: (0.53, 0.14); case .kilnford: (0.83, 0.28); case .goldacre: (0.62, 0.84) } }
    /// For founding it, and for each level beyond.
    /// As `Kind.steps`, but slower just after 8, so that the stores of a Keep of the same level always hold enough.
    static let steps = Array(Kind.steps.prefix(8)) + [350, 430, 560, 700, 860] + Kind.steps.dropFirst(13)
    public func price(_ level: Int) -> (price: Kind.Price, coins: Int) {
        let n = Self.steps[min(max(level, 1), Rules.top) - 1], far = rawValue + 2
        return (Kind.Price(stone: n * 20 * far, honey: n * 8 * far, goods: [.wood: n * 2, .bricks: n]), n * 5 * far)
    }
}

public struct Town: Codable, Equatable, Identifiable, Sendable {
    public let site: Site
    public internal(set) var level = 1, way: Lane?
    public var id: Int { site.rawValue }
    public var people: Int { 12 * Kind.homes(.house, level) / 2 }
    var isSound: Bool { (1...Rules.top).contains(level) }
}

extension Realm {
    public var towns: [Town] { life?.towns ?? [] }
    public func town(_ s: Site) -> Town? { towns.first { $0.site == s } }
    /// Everybody in the whole country.
    public var allPeople: Int { people + towns.reduce(0) { $0 + $1.people } }
    private func whyNot(_ p: (price: Kind.Price, coins: Int)) -> Refusal? {
        do throws(Refusal) { try check(p.price) } catch { return error }
        return coins < p.coins ? .coins(p.coins - coins) : nil
    }
    public func whyNotFound(_ s: Site) -> Refusal? { town(s) != nil ? .count : whyNot(s.price(1)) }
    public mutating func found(_ s: Site) throws(Refusal) {
        if let r = whyNotFound(s) { throw r }
        try pay(s.price(1).price); try payCoins(s.price(1).coins)
        change { $0.towns.append(Town(site: s)) }
    }
    public func whyNotRaise(_ s: Site) -> Refusal? {
        guard let t = town(s) else { return .town }
        return t.level >= Rules.top ? .top : whyNot(s.price(t.level + 1))
    }
    public mutating func raise(_ s: Site) throws(Refusal) {
        if let r = whyNotRaise(s) { throw r }
        let p = s.price(town(s)!.level + 1)
        try pay(p.price); try payCoins(p.coins)
        change { l in if let n = l.towns.firstIndex(where: { $0.site == s }) { l.towns[n].level += 1 } }
    }
    /// What a way to this place costs.
    public func wayPrice(_ s: Site, _ w: Lane) -> (price: Kind.Price, coins: Int) {
        let far = s.rawValue + 2
        return switch w {
        case .road: (Kind.Price(stone: 150 * far), 30 * far); case .water: (Kind.Price(stone: 60 * far, goods: [.wood: 10 * far]), 60 * far)
        case .rail: (Kind.Price(stone: 200 * far, goods: [.steel: 10 * far]), 100 * far); case .air: (Kind.Price(honey: 200 * far), 300 * far)
        }
    }
    public func whyNotJoin(_ s: Site, _ w: Lane) -> Refusal? {
        guard let t = town(s) else { return .town }
        guard t.way != w else { return .count }
        guard base.buildings.contains(where: { $0.kind == w.kind && base.leads($0, w) }) else { return .way(w) }
        return whyNot(wayPrice(s, w))
    }
    /// What it makes comes home only while a way leads there, and the building at its end stands.
    public func isJoined(_ t: Town) -> Bool { t.way.map { w in base.buildings.contains { $0.kind == w.kind && base.leads($0, w) } } ?? false }
    /// A new way takes the place of the old one.
    public mutating func join(_ s: Site, _ w: Lane) throws(Refusal) {
        if let r = whyNotJoin(s, w) { throw r }
        let p = wayPrice(s, w)
        try pay(p.price); try payCoins(p.coins)
        change { l in if let n = l.towns.firstIndex(where: { $0.site == s }) { l.towns[n].way = w } }
    }
}

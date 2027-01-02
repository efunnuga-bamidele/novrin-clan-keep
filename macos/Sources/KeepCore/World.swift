/// Everything of the world beside stone, honey and the land. Nil in a `Realm` that has none of it, so that such a village is written as before.
struct Life: Codable, Equatable, Sendable {
    /// By the number of each `Goods`, without zeros at the end. `parts`: thousandths of what is being made.
    private var goods: [Int] = [], parts: [Int] = []
    var coins = 0
    /// People beyond those who live in the Keep.
    var people = 0
    /// Thousandths of a meal, of a coin, and seconds that did not fill a step yet.
    var hunger = 0, pennies = 0, rest = 0.0
    var isFed = false
    var age = Age.fortress
    /// How much more or less than usual the Market pays, in hundredths, by the number of each `Goods`.
    private var moods: [Int] = []
    var laws: Set<Law> = []
    var routes: [Route] = [], lastRoute = 0
    var towns: [Town] = []

    subscript(g: Goods) -> Int { get { Self.get(goods, g) } set { Self.set(&goods, g, newValue) } }
    subscript(part g: Goods) -> Int { get { Self.get(parts, g) } set { Self.set(&parts, g, newValue) } }
    subscript(mood g: Goods) -> Int { get { Self.get(moods, g) } set { Self.set(&moods, g, newValue) } }
    private static func get(_ a: [Int], _ g: Goods) -> Int { a.indices.contains(g.rawValue) ? a[g.rawValue] : 0 }
    private static func set(_ a: inout [Int], _ g: Goods, _ n: Int) {
        while a.count <= g.rawValue { a.append(0) }
        a[g.rawValue] = n
        while a.last == 0 { a.removeLast() }
    }
    var isEmpty: Bool { self == Life() }
    var isSound: Bool {
        let n = Goods.allCases.count, some = 0...Realm.most
        return [goods, parts, moods].allSatisfy { $0.count <= n && $0.last != 0 } && (goods + [coins, people, lastRoute]).allSatisfy(some.contains)
            && (parts + [hunger, pennies]).allSatisfy((0..<1000).contains) && rest.isFinite && (0..<Realm.beat).contains(rest) && moods.allSatisfy(Market.moods.contains)
            && Set(routes.map(\.id)).count == routes.count && routes.allSatisfy { $0.isSound && $0.id <= lastRoute } && Set(towns.map(\.site)).count == towns.count && towns.allSatisfy(\.isSound)
    }
}

/// What a building makes, and out of what.
public struct Recipe: Equatable, Sendable {
    public let kind: Kind, makes: Goods, uses: [Goods]
    init(_ kind: Kind, _ makes: Goods, from uses: [Goods] = []) { self.kind = kind; self.makes = makes; self.uses = uses }
    public static let all: [Recipe] = [
        Recipe(.woodcutter, .wood), Recipe(.claypit, .clay), Recipe(.ironmine, .iron), Recipe(.coalmine, .coal),
        Recipe(.brickworks, .bricks, from: [.clay]), Recipe(.foundry, .steel, from: [.iron, .coal]), Recipe(.toolsmith, .tools, from: [.wood, .steel]),
        Recipe(.sheepfold, .wool), Recipe(.weaver, .cloth, from: [.wool]),
        Recipe(.farm, .grain), Recipe(.mill, .flour, from: [.grain]), Recipe(.bakery, .bread, from: [.flour]),
        Recipe(.orchard, .fruit), Recipe(.henhouse, .eggs), Recipe(.cowshed, .milk), Recipe(.pigsty, .meat), Recipe(.fishery, .fish),
    ]
}
extension Kind { public var recipe: Recipe? { Recipe.all.first { $0.kind == self } } }
extension Goods {
    /// Every kind of goods has one place it comes from.
    public var recipe: Recipe { Recipe.all.first { $0.makes == self }! }
    /// How to get some, in one sentence.
    public var from: String {
        let it = [.bricks, .tools, .eggs].contains(self) ? "them" : "it", r = recipe
        return r.uses.isEmpty ? "The \(r.kind.name) brings \(it)." : "The \(r.kind.name) makes \(it) out of \(r.uses.map { $0.name.lowercased() }.joined(separator: " and "))."
    }
}

// MARK: Stores

extension Realm {
    public func have(_ g: Goods) -> Int { life?[g] ?? 0 }
    public var coins: Int { life?.coins ?? 0 }
    /// How much of each kind of goods finds room: the Keep holds enough for every plain price of its level, a Warehouse more.
    public var goodsRoom: Int { base.buildings.reduce(0) { $0 + Kind.holdsGoods($1.kind, $1.level) } }
    mutating func change(_ work: (inout Life) -> Void) {
        var l = life ?? Life()
        work(&l)
        life = l.isEmpty ? nil : l
    }
    /// What is made fills the stores and no more. Gives back what found room.
    @discardableResult mutating func store(_ g: Goods, _ n: Int) -> Int {
        let came = min(max(0, n), max(0, goodsRoom - have(g)))
        if came > 0 { change { $0[g] += came } }
        return came
    }
}
extension Kind {
    /// Of each kind of goods.
    public static func holdsGoods(_ kind: Kind, _ level: Int) -> Int {
        let n = steps[min(max(level, 1), Rules.top) - 1]
        return switch kind { case .keep: 50 + n; case .warehouse: 50 + 2 * n; default: 0 }
    }
}

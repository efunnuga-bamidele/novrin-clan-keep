import Foundation
import KeepCore
import Observation

/// A battle on the screen: a raid, practice, raiders at home, a lesson, or one seen again.
@MainActor @Observable final class Fight {
    enum Kind: Equatable { case raid(Realm.Target), practice, defence, lesson(Int), replay(Chronicle.Entry) }
    enum Choice: Equatable { case troop(Troop), help(Help), hero(Troop) }
    /// A hero who came along: not landed yet, on the field with so many powers left, or beaten.
    enum Hand: Equatable { case waiting, up(Int), beaten }
    /// What the bar beside the field shows. It changes a few times a second, not with every frame.
    struct Status: Equatable { var left: Army, seconds: Int, outcome: Outcome, isOver: Bool, onField: Int, step: Int, heroes: [Troop: Hand] = [:] }

    let kind: Kind, page: AppModel.Page, title: String
    @ObservationIgnored private(set) var battle: Battle
    /// Plays known orders: replays and raiders.
    @ObservationIgnored private var player: Replay.Player?
    @ObservationIgnored private(set) var before: [CGPoint] = []
    @ObservationIgnored private(set) var part = 0.0
    @ObservationIgnored let whole: Replay?
    /// How a battle with known orders ends.
    @ObservationIgnored private let end: Battle?
    /// Steps of the whole battle, for the line under a replay.
    let length: Int
    private(set) var status: Status
    var choice: Choice?
    var isPaused = false
    var speed = 1
    /// The first troop has landed.
    var isBegun = false
    var report: Realm.Report?
    /// The card at the end is shown.
    var isDone = false

    init(_ kind: Kind, page: AppModel.Page, title: String, battle: Battle) {
        self.kind = kind; self.page = page; self.title = title; self.battle = battle
        whole = nil; end = nil; length = Rules.longest
        status = Self.status(battle)
        isBegun = battle.step > 0 || !battle.orders.isEmpty
        choice = Self.next(battle).flatMap { if case .help = $0 { nil } else { $0 } }
        before = Self.places(battle)
    }
    init(_ kind: Kind, page: AppModel.Page, title: String, replay: Replay, from step: Int = 0, end known: Battle? = nil) {
        self.kind = kind; self.page = page; self.title = title
        var p = Replay.Player(replay)
        let end = known ?? { var e = p; e.go(to: Rules.longest); return e.battle }()
        self.end = end
        length = max(1, end.step)
        p.go(to: step)
        player = p; battle = p.battle; whole = replay
        status = Self.status(battle)
        isBegun = true
        before = Self.places(battle)
    }
    /// The player gives the orders.
    var isLive: Bool { player == nil }
    var isRunning: Bool { isBegun && !isPaused && !battle.isOver && !isAtEnd && !isDone }
    var isAtEnd: Bool { player?.isAtEnd ?? battle.isOver }
    private static func places(_ b: Battle) -> [CGPoint] { (b.guards + b.fighters).map { CGPoint(x: Double($0.x) / 1000, y: Double($0.y) / 1000) } }
    private static func status(_ b: Battle) -> Status { Status(left: b.left, seconds: Int(b.secondsLeft.rounded(.up)), outcome: b.outcome, isOver: b.isOver, onField: b.fighters.count { $0.isUp }, step: b.step / 10 * 10, heroes: hands(b)) }
    private static func hands(_ b: Battle) -> [Troop: Hand] {
        var all: [Troop: Hand] = [:]
        for c in b.setup.heroes ?? [] {
            let f = b.fighters.first { $0.troop == c.troop }
            all[c.troop] = b.waiting.contains { $0.troop == c.troop } ? .waiting : f.map { $0.isUp ? .up(max(0, c.troop.power.uses - $0.used)) : .beaten } ?? .beaten
        }
        return all
    }
    /// Who lands next when nobody was chosen: troops, then heroes, then helps.
    static func next(_ b: Battle) -> Choice? {
        Troop.allCases.first { b.left[$0] > 0 }.map { .troop($0) } ?? b.waiting.first.map { .hero($0.troop) } ?? Help.allCases.first { b.left[$0] > 0 }.map { .help($0) }
    }
    func look() { let s = Self.status(battle); if s != status { status = s } }

    /// Lets time pass. Gives back what happened.
    func pass(_ seconds: Double, _ happened: ([Battle.Event], Battle) -> Void) {
        guard isRunning else { return }
        part += seconds * Double(speed * Rules.second)
        var most = 24
        while part >= 1, isRunning, most > 0 {
            part -= 1; most -= 1
            before = Self.places(battle)
            let posts = battle.guards.count
            if player != nil { player!.advance(); battle = player!.battle } else { battle.advance() }
            // Whoever was called to the guard stands before the raiders in this list
            if battle.guards.count > posts { before.insert(contentsOf: Self.places(battle)[posts..<battle.guards.count], at: posts) }
            happened(battle.events, battle)
        }
        if most == 0 { part = min(part, 1) }
        if !isRunning { part = 1 }
        look()
    }
    func give(_ what: Order.What, x: Int = 0, y: Int = 0) -> Battle.Refusal? {
        guard isLive else { return .over }
        let r = battle.give(what, x: x, y: y)
        if r == nil { isBegun = true; look() }
        return r
    }
    /// To the end of a battle with known orders, without working it out once more.
    func goToEnd() {
        guard let end, player != nil else { return }
        player!.jump(to: end)
        battle = end
        before = Self.places(battle); part = 0
        look()
    }
    /// To another step of a replay.
    func go(to step: Int) {
        guard let whole else { return }
        if step < battle.step || player == nil { player = Replay.Player(whole) }
        player!.go(to: step)
        battle = player!.battle
        before = Self.places(battle); part = 0
        isDone = false
        look()
    }
}

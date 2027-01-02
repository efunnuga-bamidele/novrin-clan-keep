import KeepCore
import NovrinUI
import SwiftUI

/// Who defends the village beside the towers, in words.
enum GuardWords {
    /// "48 troops, 3 from the Air Base and 4 from the Motor Pool". Nil when nobody would come.
    static func who(_ posts: [Post], _ b: Base) -> String? {
        func sum(_ k: Kind?) -> Int { posts.filter { p in let from = b.building(p.from)?.kind; return k == nil ? from != .hangar && from != .motorpool : from == k }.reduce(0) { $0 + $1.count } }
        let troops = sum(nil), air = sum(.hangar), cars = sum(.motorpool)
        let all = [troops > 0 ? "\(troops) \(troops == 1 ? "troop" : "troops")" : nil, air > 0 ? "\(air) aircraft of the Air Base" : nil, cars > 0 ? "\(cars) \(cars == 1 ? "car or tank" : "cars and tanks") of the Motor Pool" : nil].compactMap { $0 }
        return all.isEmpty ? nil : all.count == 1 ? all[0] : all.dropLast().joined(separator: ", ") + " and " + all.last!
    }
    static func now(_ r: Realm) -> String { who(r.guards, r.base).map { "\($0) would come out now." } ?? "Nobody would come out now. Train troops, or build an Air Base or a Motor Pool." }
    /// For the card after the battle. Nil without a guard.
    static func after(_ b: Battle) -> String? {
        // Only those who came out: whoever finds no raider it can reach stays at its post
        var n = 0
        let out = (b.setup.guards ?? []).compactMap { p -> Post? in
            var q = p
            q.count = b.guards[n..<min(n + p.count, b.guards.count)].count { $0.hasBeenOut }
            n += p.count
            return q.count > 0 ? q : nil
        }
        guard let who = who(out, b.setup.base) else { return b.guards.isEmpty ? nil : "Your guard stayed at its posts." }
        // Heroes rest; `HeroWords.beaten` tells of them. So do beasts of the yard
        let beaten = b.guards.count { !$0.isUp && !$0.troop.isHero && !$0.troop.isTame }, tired = b.guards.count { !$0.isUp && $0.troop.isTame }
        let rest = tired == 0 ? "" : " \(tired) \(tired == 1 ? "beast of your yard is" : "beasts of your yard are") tired and \(tired == 1 ? "rests" : "rest") a while."
        return "Your guard came out: \(who). " + (beaten == 0 ? b.guards.contains { !$0.isUp } ? "None of your troops was beaten." : "Nobody was beaten." : "\(beaten) \(beaten == 1 ? "was" : "were") beaten and \(beaten == 1 ? "is" : "are") well again. Nobody is lost.") + rest
    }
    /// What a building sends out, and what its next level adds.
    static func sends(_ b: Building, _ next: Int?) -> String {
        func at(_ l: Int) -> [Troop: Int] { Dictionary(uniqueKeysWithValues: b.kind.sends(l).map { ($0.troop, $0.count) }) }
        let now = at(b.level), then = next.map(at) ?? now
        return Troop.allCases.compactMap { t in let n = now[t] ?? 0, m = then[t] ?? 0; return n + m == 0 ? nil : "\(t.name) \(n == m ? "\(n)" : "\(n) → \(m)")" }.joined(separator: ", ")
    }
}
/// The switch for the army, and who would come out now.
struct GuardCard: View {
    let model: AppModel
    var body: some View {
        HStack(spacing: 12) {
            Toggle("Your army defends the village", isOn: Binding { model.realm.doesArmyDefend } set: { model.defend($0) }).font(Craft.font(13.5)).fixedSize()
            Text(GuardWords.now(model.realm)).font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper).lineLimit(2).minimumScaleFactor(0.85)
            Spacer(minLength: 4)
        }
        .padding(.horizontal, 14).frame(height: 42).frame(maxWidth: .infinity).background(Craft.ink.opacity(0.7), in: .rect(cornerRadius: 11))
    }
}
#if DEBUG
extension Demo {
    /// Runs the defence until guards and raiders fight on the ground and in the air, away from the edge of the land.
    static func meet(_ m: AppModel) {
        for _ in 0..<1200 {
            guard let b = m.fight?.battle, !b.isOver else { break }
            func fights(_ isAir: Bool) -> Int { b.guards.count { g in g.isUp && g.troop.flies == isAir && b.step - g.struck < 20 && b.grid.squares.dropFirst(4).dropLast(4).contains(g.x / 1000) && b.grid.squares.dropFirst(4).dropLast(4).contains(g.y / 1000) } }
            if fights(false) >= 2, fights(true) >= 1, b.fighters.count(where: { $0.isUp }) >= 4 { break }
            m.frame(1.0 / 30)
        }
        m.fight?.isPaused = false
    }
    /// A village with an army at home, an Air Base and a Motor Pool.
    static func guarded() -> Realm {
        var r = Demo.grown(1)
        r.paint { b in for k in [Kind.motorpool, .hangar] where b.count(k) == 0 { if let s = b.places(k).first { b.buildings.append(Building(id: 900 + b.buildings.count, k, 6, at: s)) } } }
        for n in [Troop.gunner, .spear, .robot] { for _ in 0..<12 { try? r.train(n) } }
        return r
    }
}
#endif

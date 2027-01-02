import KeepCore
import SwiftUI

/// Wild beasts in words.
enum WildWords {
    static let title = "Wild beasts"
    /// "6 wolves and 2 bears".
    static func who(_ b: Beasts?) -> String { (b?.packs ?? []).map { count($0.troop, $0.count) }.joined(separator: " and ") }
    static func near(_ p: Realm.Prowl) -> String { "Beasts at the edge of the woods: \(who(p.battle.setup.beasts))" }
    /// While animals hide, for a village that has some.
    static func hiding(_ r: Realm) -> String? { r.areAnimalsHiding && r.base.buildings.contains { $0.kind.isPen } ? "The animals still hide from the beasts. They make up for it soon." : nil }
    static let rules = ["From Keep 3 on, beasts come out of the woods now and then, more often at night and in winter. You may always send them away.", "Your village and its guard defend themselves. If the Keep holds, hides and horns bring coins; if it falls, the beasts eat at most a twentieth of your stores.", "From Keep 7 on a great one may come: the Ember Dragon in summer, the Frost Wyrm in winter."]
    private static func count(_ t: Troop, _ n: Int) -> String {
        if t == .wyrm || t == .dragon { return "the \(t.name)" }
        let one = t.name.lowercased()
        return n == 1 ? "1 \(one)" : "\(n) \(t == .wolf ? "wolves" : one + "s")"
    }
}

/// Who comes or came, beside each other on plates.
struct BeastFaces: View {
    let troops: [Troop]
    /// Nothing to show without rendered pictures.
    init?(_ b: Beasts?) { troops = (b?.packs ?? []).map(\.troop).filter(Art.beasts.contains); if troops.isEmpty { return nil } }
    var body: some View {
        HStack(spacing: 8) {
            ForEach(troops, id: \.self) { t in ZStack { Carved(stuff: .teal, corner: 12, lip: 3); Thumb(image: Thumbs.troop(t)).scaleEffect(1.25).padding(8).padding(.bottom, 3) }.frame(width: 84, height: 78) }
        }
        .accessibilityHidden(true)
    }
}

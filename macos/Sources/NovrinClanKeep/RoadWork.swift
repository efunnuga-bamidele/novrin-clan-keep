import KeepCore
import SwiftUI

/// Roads by themselves: first a plan over the village, then the roads.
extension AppModel {
    /// The Elder speaks of roads once; then he goes on as ever.
    var advisesRoads: Bool { !settings.hasHeardOfRoads && realm.wantsRoads }
    static let roadAdvice = "Your village has no roads yet. Carts, cars and lorries only drive where there are some. Shall I show you a plan?"
    func followAdvice() { if advisesRoads { showRoads() } else { follow(realm.advice.what) } }
    func showRoads() {
        settings.hasHeardOfRoads = true
        openTab(Self.buildGroups.count - 1); panel = .build
    }
    /// How many roads there will be, and for how much.
    static func roadWords(_ p: RoadPlan, _ r: Realm) -> String {
        let n = r.pays(for: p)
        if p.squares.isEmpty { return p.missed.isEmpty ? "Every building stands on a road." : "No road can go on from here. \(missed(p, r))" }
        var all = [n < p.squares.count ? "The whole plan costs \(p.price.stone.formatted()) stone. Yours pays for \(n) of \(p.squares.count) squares, from the Keep outwards; the rest can follow." : "\(n) squares for \(p.price.stone.formatted()) stone."]
        if !p.missed.isEmpty { all.append(missed(p, r)) }
        if !p.leadsOut { all.append("Your walls have no gap, so no road leads out. Sell one wall square to make a gate.") }
        return all.joined(separator: " ")
    }
    /// The buildings no road reaches, by name.
    private static func missed(_ p: RoadPlan, _ r: Realm) -> String {
        let all = Dictionary(grouping: p.missed.compactMap { r.base.building($0)?.kind.name }, by: { $0 }).map { $1.count > 1 ? "\($0) (\($1.count))" : $0 }.sorted()
        return "Not reached: \(all.prefix(4).joined(separator: ", "))\(all.count > 4 ? " and \(all.count - 4) more kinds" : ""). A gap in walls round them would open the way."
    }
}

/// Below the village while the plan lies over it.
struct RoadBar: View {
    let model: AppModel
    var body: some View {
        let p = model.roadPlan
        Thumb(image: Thumbs.ground(.road)).frame(width: 52, height: 36)
        VStack(alignment: .leading, spacing: 3) {
            Text("Roads by themselves").font(Craft.font(15)).inked()
            Text("\(AppModel.roadWords(p, model.realm)) There is no undo, but “Take up” gives the full price back.").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded).lineLimit(5).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 440, alignment: .leading).accessibilityElement(children: .combine)
        Button("Leave it") { model.letGo() }.buttonStyle(GameButton(rank: .secondary)).help("Nothing is laid (Esc)")
        Button("Lay them") { model.layRoads() }.buttonStyle(GameButton(rank: .primary)).help("Lays the roads (Return)").disabled(model.realm.whyNotLay(p) != nil)
    }
}

import KeepCore
import NovrinUI
import SwiftUI

/// The line at the foot of a list: what the card under the mouse, or chosen by keys, is good for.
struct DetailLine: View {
    let name: String?, text: String, warning: String?
    var body: some View {
        HStack(spacing: 10) {
            if let name {
                Text(name).font(Craft.font(14)).foregroundStyle(Color(hex: 0xFFE2A0)).fixedSize()
                Text(text).font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper).lineLimit(2).minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                if let warning { Text(warning).font(Craft.font(12, .bold)).foregroundStyle(Tone.warning).multilineTextAlignment(.trailing).lineLimit(2).frame(maxWidth: 250, alignment: .trailing) }
            } else { Text(text).font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper).frame(maxWidth: .infinity) }
        }
        .padding(.horizontal, 14).frame(height: 42).frame(maxWidth: .infinity).background(Craft.ink.opacity(0.7), in: .rect(cornerRadius: 11)).accessibilityHidden(true)
    }
}
/// What a locked card says: the building that brings it, and its level. Nil when it is open.
enum Opens {
    static func tag(_ t: Troop, _ r: Realm) -> String? { r.knows(t) ? nil : "\(t.school.name) level \(t.yard)" }
    static func tag(_ h: Help, _ r: Realm) -> String? { r.helpRoom > 0 ? nil : "\(Kind.hut.name) level 1" }
}
/// The cards of the troops: those of the Drill Yard fill the first row, those of the Iron Works begin the second.
enum TroopRows {
    static let old: [Troop] = Troop.allCases.filter { $0.school == .drill }
    static let new: [Troop] = Troop.allCases.filter { $0.school == .works }
    static let all: [Troop] = old + new
    static let columns: Int = old.count
    static func width(_ panel: Double) -> Double { (panel - 10 - BuildShelf.margin * 2 - BuildShelf.gap * Double(columns - 1)) / Double(columns) }
}

/// All troops and helps at once, hanging over the field.
struct TroopShelf: View {
    let model: AppModel
    @State private var over: Int?
    private var r: Realm { model.realm }
    var body: some View {
        GeometryReader { g in
            let width = min(1240, g.size.width), card = TroopRows.width(width), high = min(190, max(126, (g.size.height - 228) / 2))
            GamePanel(title: "Troops", close: { model.panel = nil }) {
                VStack(spacing: 8) {
                    strip
                    group("Drill Yard", TroopRows.old.map(\.number), card, high)
                    HStack(alignment: .top, spacing: BuildShelf.gap) {
                        group("Iron Works", TroopRows.new.map(\.number), card, high)
                        group(r.helpRoom > 0 ? "Helps: \(r.army.helpRoom) of \(r.helpRoom)" : "Helps", Help.allCases.map { TroopRows.all.count + $0.number }, card, high)
                        Spacer(minLength: 0)
                    }
                    detail
                }
                .padding(.horizontal, BuildShelf.margin).padding(.top, 2).padding(.bottom, 10)
            }
            .frame(width: width).frame(maxWidth: .infinity)
        }
    }
    private var strip: some View {
        HStack(spacing: 12) {
            ResourceBar(token: .troops, have: r.army.room, room: r.troopRoom, colors: (0x6FDCCB, 0x178A7D)).frame(width: 220)
                .help("Room in your Muster Greens").accessibilityElement(children: .ignore).accessibilityLabel("Army room: \(r.army.room) of \(r.troopRoom)")
            if r.raid != nil { Text(Realm.Refusal.busy.text).font(Craft.font(12.5, .bold)).foregroundStyle(Tone.warning) }
            Spacer(minLength: 0)
            Button("Same army as last time") { model.trainAgain() }.buttonStyle(GameButton(size: 12)).help("Train it again (A)").disabled(r.last.isEmpty || r.raid != nil)
        }
        .frame(height: 40)
    }
    private func group(_ name: String, _ rows: [Int], _ width: Double, _ high: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupTitle(text: name)
            HStack(spacing: BuildShelf.gap) { ForEach(rows, id: \.self) { card(Item($0, r), $0, width).frame(width: width, height: high) } }
        }
        .fixedSize(horizontal: true, vertical: false).accessibilityElement(children: .contain).accessibilityLabel(name)
    }
    /// A troop or a help, as its card shows it.
    private struct Item {
        let name: String, count: Int, price: Int, room: Int, rank: Int?, opens: String?, why: String?, about: String, facts: String, troop: Troop?, help: Help?
        init(_ n: Int, _ r: Realm) {
            if n < TroopRows.all.count {
                let t = TroopRows.all[n], k = r.ranks[t.number]
                (name, count, price, room, rank, opens, why, troop, help) = (t.name, r.army[t], t.price, t.room, k, Opens.tag(t, r), r.whyNotTrain(t)?.text, t, nil)
                about = "\(t.strong) Weak: \(t.weak)"
                facts = "Goes for: \(t.goesFor). Strength \(t.health(k)), \(t == .herb ? "heals" : t == .ram ? "one blow of" : "harm") \(t.harm(k))\(t == .ram ? "" : " a second")."
            } else {
                let h = Help.allCases[n - TroopRows.all.count]
                (name, count, price, room, rank, opens, why, troop, help) = (h.name, r.army[h], h.price, 1, nil, Opens.tag(h, r), r.whyNotTrain(h)?.text, nil, h)
                about = h.about; facts = h.about
            }
        }
    }
    private func train(_ i: Item) { if let t = i.troop { model.train(t) } else if let h = i.help { model.train(h) } }
    private func dismiss(_ i: Item) { if let t = i.troop { model.dismiss(t) } else if let h = i.help { model.dismiss(h) } }
    private func card(_ i: Item, _ n: Int, _ width: Double) -> some View {
        let isOpen = i.opens == nil
        return Button { train(i) } label: {
            GameCard(image: i.troop.map(Thumbs.troop) ?? Thumbs.help(i.help!), stuff: i.help != nil ? .honey : i.troop!.school == .works ? .clay : .teal, isReady: isOpen && i.why == nil, isLocked: !isOpen, isChosen: model.row == n, zoom: i.troop == nil ? 1.16 : 1.5) {
                VStack(spacing: 1) {
                    Text(i.name).font(Craft.font(12.5)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.8).frame(height: 17)
                    if let o = i.opens { Text(o).font(Craft.font(11.5)).foregroundStyle(Color(hex: 0xFFE2A0)).multilineTextAlignment(.center).lineLimit(2).frame(height: 46) } else {
                        HStack(spacing: 6) {
                            Goods(honey: i.price, isShort: (false, r.honey < i.price), size: 12)
                            sign("person.fill", i.room)
                            if let k = i.rank { sign("chevron.up.2", k) }
                        }
                        .frame(height: 17)
                        Color.clear.frame(height: 28)
                    }
                }
                .padding(.horizontal, 3).padding(.top, 2).padding(.bottom, 3)
            }
        }
        .buttonStyle(CardStyle())
        .accessibilityLabel("\(i.name), \(i.count) in the army\(i.rank.map { ", rank \($0)" } ?? ""). \(i.opens.map { "Needs \($0)" } ?? "\(i.price) honey, room \(i.room)"). \(isOpen ? i.why ?? i.about : i.about)")
        .overlay(alignment: .bottom) { if isOpen { stepper(i).padding(.horizontal, 9).padding(.bottom, 12) } }
        .onHover { if $0 { over = n } else if over == n { over = nil } }.help(i.facts)
    }
    private func sign(_ icon: String, _ n: Int) -> some View {
        HStack(spacing: 2) { Image(systemName: icon).font(.system(size: 9.5, weight: .bold)); Text("\(n)").font(Craft.font(12)).monospacedDigit() }.foregroundStyle(Craft.faded).fixedSize()
    }
    private func stepper(_ i: Item) -> some View {
        HStack(spacing: 0) {
            round("minus", "Send \(i.name) home for the full price", i.count > 0 && r.raid == nil) { dismiss(i) }
            Text("\(i.count)").font(Craft.font(16)).monospacedDigit().foregroundStyle(i.count > 0 ? .white : Craft.faded).frame(maxWidth: .infinity).accessibilityHidden(true)
            round("plus", "Train \(i.name)", i.why == nil) { train(i) }
        }
        .frame(height: 26)
    }
    private func round(_ icon: String, _ label: String, _ isOn: Bool, _ work: @escaping () -> Void) -> some View {
        Button(action: work) { Image(systemName: icon).font(.system(size: 11, weight: .black)) }.buttonStyle(RoundButton(size: 24)).disabled(!isOn).buttonRepeatBehavior(.enabled).accessibilityLabel(label)
    }
    private var detail: some View {
        let i = (over ?? model.row).map { Item($0, r) }
        return DetailLine(name: i?.name, text: i.map { $0.troop == nil ? $0.about : "\($0.about) \($0.facts)" } ?? "Click a card to train. A person marks the room it takes, the arrows its rank.", warning: i?.why)
    }
}

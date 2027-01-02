import KeepCore
import NovrinUI
import SwiftUI

// The Beast Yard: who lives there, and who of the last beaten beasts may move in.

extension AppModel {
    /// What the keys go through: first the companions, then those who may be tamed.
    var yardRows: Int { (realm.companions?.count ?? 0) + realm.tameable.count }
    func useYard(_ n: Int) {
        let here = realm.companions?.count ?? 0
        if n < here { askLetGo(n) } else if realm.tameable.indices.contains(n - here) { tame(realm.tameable[n - here]) }
    }
    func tame(_ t: Troop) { if attempt(.done, { try realm.tame(t) }) { row = nil; say("The \(t.name) lives in your Beast Yard now.") } }
    /// It is gone for good, so this asks first.
    func askLetGo(_ n: Int) {
        guard realm.companions?.indices.contains(n) == true else { return }
        if realm.raid != nil { say(Realm.Refusal.busy.text, .no) } else { question = .letGo(n); sound(.tap) }
    }
    func letGo(_ n: Int) {
        question = nil
        guard let all = realm.companions, all.indices.contains(n) else { return }
        if attempt(.tap, { try realm.letGo(n) }) { row = nil; say("The \(all[n].troop.name) went back to the woods.") }
    }
}

struct YardShelf: View {
    let model: AppModel
    private var r: Realm { model.realm }
    private var here: [Realm.Companion] { r.companions ?? [] }
    var body: some View {
        GeometryReader { g in
            let high = min(236, max(132, (g.size.height - 250) / 2))
            GamePanel(title: "Beast Yard", close: { model.panel = nil }) {
                VStack(spacing: 8) {
                    line("Companions", "\(here.count) of \(Rules.mostCompanions) places taken. They fight beside your guard, as strong as your Keep, and never go on raids.")
                    HStack(spacing: BuildShelf.gap) { ForEach(0..<Rules.mostCompanions, id: \.self) { n in Group { if n < here.count { companion(n) } else { empty(n) } }.frame(maxWidth: 210).frame(height: high) } }
                    line("May be tamed", r.tameable.isEmpty ? "" : "One of those who were beaten last. The others go home.")
                    if r.tameable.isEmpty {
                        Text("Nobody now. Drive off wolves, boars, bears, bats or spiders, and one of them may stay.").font(Craft.font(14, .semibold)).foregroundStyle(Craft.paper).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).frame(height: 84).background(Craft.ink.opacity(0.22), in: .rect(cornerRadius: 14))
                    } else {
                        HStack(spacing: BuildShelf.gap) { ForEach(Array(r.tameable.enumerated()), id: \.element) { n, t in wild(t, here.count + n).frame(maxWidth: 210).frame(height: high) } }
                    }
                    detail
                }
                .padding(.horizontal, BuildShelf.margin).padding(.top, 2).padding(.bottom, 10)
            }
            .frame(width: min(900, g.size.width)).frame(maxWidth: .infinity)
        }
    }
    private func line(_ title: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Text(title).font(Craft.font(15)).foregroundStyle(.white).fixedSize()
            Text(text).font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .frame(height: 22)
    }
    static func rests(_ c: Realm.Companion) -> String? { c.rests.map { "Rests \(FightPage.time(Int($0.rounded(.up))))" } }
    static func spoken(_ n: Int, _ r: Realm) -> String {
        let here = r.companions ?? []
        if n < here.count { return ["\(here[n].troop.name), companion", "level \(r.level)", rests(here[n]) ?? "ready", "Return lets it go"].joined(separator: ". ") }
        guard r.tameable.indices.contains(n - here.count) else { return "" }
        let t = r.tameable[n - here.count]
        return ["\(t.name), may be tamed for \(Realm.tamePrice(t)) honey", t.strong, r.whyNotTame(t)?.text].compactMap { $0 }.joined(separator: ". ")
    }
    private func words(_ name: String, _ second: String, _ tag: some View) -> some View {
        VStack(spacing: 2) {
            Text(name).font(Craft.font(13)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.75)
            Text(second).font(Craft.font(10.5, .semibold)).foregroundStyle(Color(hex: 0xFFE2A0)).lineLimit(1).minimumScaleFactor(0.7)
            tag.frame(height: 22)
        }
        .padding(.top, 3).padding(.bottom, 4)
    }
    private func tag(_ s: String, _ isOn: Bool) -> some View { Text(s).fixedSize().font(Craft.font(11)).foregroundStyle(Craft.ink).padding(.horizontal, 7).frame(height: 19).background(isOn ? Color(hex: 0xFFC24A) : Craft.faded, in: .capsule) }
    private func companion(_ n: Int) -> some View {
        let c = here[n], rests = Self.rests(c)
        return Button { model.askLetGo(n) } label: {
            GameCard(image: Thumbs.troop(c.troop), stuff: .teal, badge: "\(r.level)", isQuiet: rests != nil, isChosen: model.row(in: .yard) == n, zoom: 1.2) { words(c.troop.name, rests ?? "Guards the village", tag("Let go", r.raid == nil)) }
        }
        .buttonStyle(CardStyle()).accessibilityLabel(Self.spoken(n, r)).accessibilityHint("Asks before it lets it go").onHover { if $0 { model.point(at: n, in: .yard) } }
    }
    private func empty(_ n: Int) -> some View {
        let isOpen = n < r.companionRoom
        return VStack(spacing: 5) {
            Image(systemName: isOpen ? "pawprint" : "lock.fill").font(.system(size: 24, weight: .bold))
            Text(isOpen ? "A free place" : "Beast Yard level \(n + 1)").font(Craft.font(12.5))
        }
        .foregroundStyle(Craft.paper.opacity(isOpen ? 0.95 : 0.7)).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Craft.ink.opacity(0.22), in: .rect(cornerRadius: 16)).overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Craft.paper.opacity(0.35), style: .init(lineWidth: 2, dash: [7, 6])) }
        .accessibilityElement(children: .combine)
    }
    private func wild(_ t: Troop, _ n: Int) -> some View {
        let why = r.whyNotTame(t), price = Realm.tamePrice(t)
        return Button { model.tame(t) } label: {
            GameCard(image: Thumbs.troop(t), stuff: .sea, isReady: why == nil, isChosen: model.row(in: .yard) == n, zoom: 1.2) {
                words(t.name, "From the woods", HStack(spacing: 5) { tag("Tame", why == nil); GoodsLine(honey: price, isShort: (false, r.honey < price), size: 11) })
            }
        }
        .buttonStyle(CardStyle()).accessibilityLabel(Self.spoken(n, r)).onHover { if $0 { model.point(at: n, in: .yard) } }
    }
    private var detail: some View {
        let n = model.row(in: .yard), t = n.flatMap { n in n < here.count ? here[n].troop : r.tameable.indices.contains(n - here.count) ? r.tameable[n - here.count] : nil }
        // Without a marked card: what stands in the way of all of them
        let why = n.map { $0 < here.count ? nil : t.flatMap { r.whyNotTame($0) } } ?? r.tameable.first.flatMap { r.whyNotTame($0) }
        return DetailLine(name: t?.name, text: t.map { "\($0.strong) Weak: \($0.weak)" } ?? "A companion that falls rests for a while and comes back.", warning: why?.text)
    }
}

/// Before a companion goes for good.
struct YardAsk: View {
    let model: AppModel, n: Int, troop: Troop
    var body: some View {
        GameDialog(title: "Let the \(troop.name) go?", text: "It goes back to the woods, and you get nothing for it. To have one again, you must beat and tame another.", width: 440) {
            // Return opens this question, so a second Return must not lose the companion. A button has one key only: Escape has its own
            Button("Keep it") { model.question = nil }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.defaultAction)
                .background { Button("") { model.question = nil }.keyboardShortcut(.cancelAction).opacity(0).accessibilityHidden(true) }
            Button("Let it go") { model.letGo(n) }.buttonStyle(GameButton(rank: .danger, size: 14))
        }
    }
}

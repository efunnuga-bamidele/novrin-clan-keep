import KeepCore
import NovrinUI
import SwiftUI

/// Where a hero finds its picture. The app runs without some of them, and uses them as soon as they are there.
enum HeroArt {
    /// Who is shown while a hero has no pictures of its own.
    static func standIn(_ t: Troop) -> Troop {
        switch t { case .paladin, .smith: .knight; case .druid: .frost; case .necromancer: .witch; case .bard: .tamer; case .rogue: .hunter; case .shade: .spear; default: t }
    }
    /// A hero on the field, or the one who stands in. Only some have pictures for both sides; the others look the same on each.
    static func field(_ t: Troop, _ frame: String, isAway: Bool, isFoe: Bool) -> String? {
        for who in [t, standIn(t)] { for foe in isFoe ? [true, false] : [false] { if let n = Art.troop(who, frame, isAway: isAway, isFoe: foe) { return n } } }
        return nil
    }
    static let onField = Set((Troop.heroes + [.shade]).filter { field($0, "stand", isAway: false, isFoe: false) != nil })
    /// Heroes of a battle, and whom they may call. `isGuard`: at home.
    static func cast(_ b: Battle) -> [(troop: Troop, isGuard: Bool)] {
        let all = (b.setup.heroes ?? []).map { (troop: $0.troop, isGuard: false) } + Troop.heroes.filter { t in b.guards.contains { $0.troop == t } }.map { (troop: $0, isGuard: true) }
        return all + all.compactMap { h in h.troop == .tamer ? (.wolf, h.isGuard) : h.troop == .necromancer ? (.shade, h.isGuard) : nil }
    }
    static func portrait(_ t: Troop) -> String? { let n = "\(t.rawValue)-portrait"; return Art.has(n) ? n : Art.troop(t, "stand", isAway: false, isFoe: false) ?? Art.troop(standIn(t), "stand", isAway: false, isFoe: false) }
}

/// All heroes at once, hanging over the field.
struct GuildShelf: View {
    let model: AppModel
    static let columns = 6
    private var r: Realm { model.realm }
    var body: some View {
        GeometryReader { g in
            let width = min(1180, g.size.width), one = (width - 10 - BuildShelf.margin * 2 - BuildShelf.gap * Double(Self.columns - 1)) / Double(Self.columns), high = min(268, max(140, (g.size.height - 188) / 2))
            GamePanel(title: "Guild Hall", close: { model.panel = nil }) {
                VStack(spacing: 8) {
                    strip
                    ForEach(0..<2, id: \.self) { n in
                        HStack(spacing: BuildShelf.gap) { ForEach(Troop.heroes.dropFirst(n * Self.columns).prefix(Self.columns), id: \.self) { card($0).frame(width: one, height: high) } }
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
            Text("\(r.heroes?.count ?? 0) of \(Troop.heroes.count) heroes are here").font(Craft.font(14)).foregroundStyle(.white)
            if r.raid != nil { Text(Realm.Refusal.busy.text).font(Craft.font(12.5, .bold)).foregroundStyle(Tone.warning) }
            Spacer(minLength: 0)
            Text("They may rise to level \(r.topHero).").font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper)
        }
        .frame(height: 24)
    }
    /// The level of the Guild Hall that brings a hero. Nil when it is known.
    static func opens(_ t: Troop, _ r: Realm) -> Int? { if !r.knownHeroes.contains(t), case .build(_, let n)? = r.whyNotTeach(t) { n } else { nil } }
    static func rests(_ h: Realm.Hero?) -> String? { h?.rests.map { "Rests \(FightPage.time(Int($0.rounded(.up))))" } }

    private func card(_ t: Troop) -> some View {
        let n = Troop.heroes.firstIndex(of: t)!, h = r.hero(t), opens = Self.opens(t, r), why = r.whyNotTeach(t), price = Realm.heroPrice(h?.level ?? 0), rests = Self.rests(h), verb = h == nil ? "Call" : "Teach", isTop = (h?.level ?? 0) >= Rules.top
        return Button { model.teach(t) } label: {
            GameCard(image: Thumbs.hero(t), stuff: h == nil ? .sea : .teal, badge: h.map { "\($0.level)" }, isReady: why == nil, isLocked: opens != nil, isQuiet: rests != nil, isChosen: model.row(in: .guild) == n, zoom: 1.08) {
                VStack(spacing: 2) {
                    Text(t.ownName).font(Craft.font(12.5)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.75)
                    Text("\(t.name) · \(t.power.name)").font(Craft.font(10.5, .semibold)).foregroundStyle(Color(hex: 0xFFE2A0)).lineLimit(1).minimumScaleFactor(0.6)
                    Group {
                        if let opens { Text("Guild Hall level \(opens)").font(Craft.font(11.5)).foregroundStyle(Craft.faded).lineLimit(1).minimumScaleFactor(0.8) } else if isTop { Text("Highest level").font(Craft.font(11.5)).foregroundStyle(Craft.faded) } else {
                            HStack(spacing: 3) {
                                Text(verb).fixedSize().font(Craft.font(11)).foregroundStyle(Craft.ink).padding(.horizontal, 5).frame(height: 19).background(why == nil ? Color(hex: 0xFFC24A) : Craft.faded, in: .capsule)
                                GoodsLine(honey: price.honey, isShort: (false, r.honey < price.honey), size: 10.5)
                                HStack(spacing: 2) { Image(systemName: "centsign.circle.fill").font(.system(size: 10.5, weight: .bold)); Text("\(price.coins)").font(Craft.font(10.5)).monospacedDigit() }.foregroundStyle(r.coins < price.coins ? Tone.warning : .white).fixedSize()
                            }
                        }
                    }
                    .frame(height: 22)
                }
                .padding(.horizontal, 1).padding(.top, 3).padding(.bottom, 4)
            }
            .overlay(alignment: .topLeading) { if let rests { Text(rests).font(Craft.font(11.5)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 7).frame(height: 20).background(Craft.ink, in: .capsule).padding(9) } }
        }
        .buttonStyle(CardStyle())
        .accessibilityLabel(Self.spoken(t, r)).accessibilityHint(why == nil ? "\(verb) for \(price.honey) honey and \(price.coins) coins" : "")
        .onHover { if $0 { model.point(at: n, in: .guild) } }.help("\(t.power.name): \(t.power.about)")
    }
    static func spoken(_ t: Troop, _ r: Realm) -> String {
        let h = r.hero(t)
        return ["\(t.ownName), \(t.name)", h.map { "level \($0.level)" } ?? "not here yet", rests(h), "\(t.power.name): \(t.power.about)", r.whyNotTeach(t)?.text].compactMap { $0 }.joined(separator: ". ")
    }
    private var detail: some View {
        let t = model.row(in: .guild).map { Troop.heroes[$0] }
        return DetailLine(name: t.map { "\($0.name): \($0.power.name)" }, text: t.map { "\($0.power.about) \($0.power.uses) times in a battle." } ?? "Click a card to call a hero, and again to teach one who is here. Heroes defend your village with the guard.", warning: t.flatMap { r.whyNotTeach($0)?.text })
    }
}

import KeepCore
import NovrinUI
import SwiftUI

/// What a card of the Smithy says about the next rank.
enum RankState: Equatable {
    case ready, short, busy, atWork, finished, small(Int), locked(String)
    static func of(_ t: Troop, _ r: Realm) -> Self {
        if r.troopJob?.troop == t { return .atWork }
        if let o = Opens.tag(t, r) { return .locked(o) }
        return switch r.whyNotRaise(t) { case nil: .ready; case .top: .finished; case .forge(let n): .small(n); case .smithy: .busy; default: .short }
    }
    /// Nil where the price stands.
    var tag: String? {
        switch self {
        case .ready, .short, .busy, .atWork: nil
        case .finished: "Highest rank"
        case .small(let n): "\(Kind.smithy.name) level \(n)"
        case .locked(let o): o
        }
    }
    var isLocked: Bool { if case .locked = self { true } else { false } }
}

/// All troops and their next rank at once, hanging over the field.
struct SmithyShelf: View {
    let model: AppModel
    private var r: Realm { model.realm }
    var body: some View {
        GeometryReader { g in
            let width = min(1240, g.size.width), card = TroopRows.width(width), high = min(210, max(140, (g.size.height - 180) / 2))
            GamePanel(title: "Smithy", close: { model.panel = nil }) {
                VStack(spacing: 8) {
                    HStack(alignment: .top, spacing: BuildShelf.gap) { ForEach(TroopRows.first, id: \.self) { group($0.name, TroopRows.of($0), card, high) } }
                    HStack(alignment: .top, spacing: BuildShelf.gap) {
                        ForEach(TroopRows.second, id: \.self) { group($0.name, TroopRows.of($0), card, high) }
                        VStack(alignment: .leading, spacing: 4) { GroupTitle(text: "Smithy level \(r.level(.smithy))"); anvil.frame(height: high) }
                    }
                    detail
                }
                .padding(.horizontal, BuildShelf.margin).padding(.top, 2).padding(.bottom, 10)
            }
            .frame(width: width).frame(maxWidth: .infinity)
        }
    }
    private func group(_ name: String, _ troops: [Troop], _ width: Double, _ high: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupTitle(text: name)
            HStack(spacing: BuildShelf.gap) { ForEach(troops, id: \.self) { card($0, width).frame(width: width, height: high) } }
        }
        .fixedSize(horizontal: true, vertical: false).accessibilityElement(children: .contain).accessibilityLabel(name)
    }
    private static func sign(_ t: Troop) -> String { t.heals ? "cross.fill" : t == .ram ? "hammer.fill" : "bolt.fill" }
    /// From the rank now to the next, in words.
    private func gain(_ t: Troop) -> String {
        let n = r.ranks[t.number], what = t.heals ? "heals" : t == .ram ? "one blow" : "harm", end = t == .ram ? "." : " a second."
        return n < Rules.top ? "Rank \(n) → \(n + 1): strength \(t.health(n)) → \(t.health(n + 1)), \(what) \(t.harm(n)) → \(t.harm(n + 1))\(end)" : "Rank \(n): strength \(t.health(n)), \(what) \(t.harm(n))\(end)"
    }
    private func card(_ t: Troop, _ width: Double) -> some View {
        let state = RankState.of(t, r), n = r.ranks[t.number], isTop = n >= Rules.top, price = Troop.rankPrice(n + 1), isNarrow = width < 118
        return Button { model.raise(t) } label: {
            GameCard(image: Thumbs.troop(t), stuff: .of(t), badge: state.isLocked ? nil : isTop ? "\(n)" : "\(n) → \(n + 1)", isReady: state == .ready || state == .atWork, isLocked: state.isLocked, isQuiet: state.tag != nil, isChosen: model.row(in: .smithy) == TroopRows.place(t), zoom: 1.5) {
                VStack(spacing: 1) {
                    Text(t.name).font(Craft.font(12.5)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.8).frame(height: 17)
                    if !state.isLocked {
                        HStack(spacing: width < 90 ? 3 : isNarrow ? 4 : 7) {
                            value("heart.fill", isTop ? "\(t.health(n))" : "+\(t.health(n + 1) - t.health(n))", width)
                            value(Self.sign(t), isTop ? "\(t.harm(n))" : "+\(t.harm(n + 1) - t.harm(n))", width)
                        }
                        .frame(height: 17)
                    }
                    Group {
                        if let tag = state.tag { Text(tag).font(Craft.font(11.5)).foregroundStyle(Color(hex: 0xFFE2A0)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.85) }
                        else if state == .atWork, let j = r.troopJob { work(j.job).padding(.horizontal, 8) }
                        else if isNarrow { VStack(spacing: 0) { GoodsLine(honey: price.honey, isShort: (false, r.honey < price.honey), size: 11.5); if model.settings.hasTimes { GoodsLine(time: price.time, size: 11.5) } } }
                        else { price.view(r, hasTimes: model.settings.hasTimes, size: 12) }
                    }
                    .frame(height: (isNarrow ? 33 : 24) + (state.isLocked ? 18 : 0))
                }
                .padding(.horizontal, 3).padding(.top, 2).padding(.bottom, 3)
            }
        }
        .buttonStyle(CardStyle()).onHover { if $0 { model.point(at: TroopRows.place(t), in: .smithy) } }.help(gain(t))
        .accessibilityLabel("\(t.name). \(gain(t)) \(words(t, state, price))")
    }
    private func words(_ t: Troop, _ s: RankState, _ p: Kind.Price) -> String {
        if s == .atWork { return "At work now." }
        return (s.tag == nil ? "\(p.honey) honey\(model.settings.hasTimes ? ", \(p.time) seconds" : ""). " : "") + (r.whyNotRaise(t)?.text ?? "Make \(t.name) better")
    }
    private func value(_ icon: String, _ text: String, _ width: Double) -> some View {
        HStack(spacing: width < 90 ? 1 : 2) { Image(systemName: icon).font(.system(size: width < 90 ? 7.5 : 9.5, weight: .bold)); Text(text).font(Craft.font(width < 90 ? 9.5 : 11.5)).monospacedDigit() }.foregroundStyle(Craft.faded).fixedSize()
    }
    private func left(_ j: Realm.Job) -> String { GoodsLine.time(max(1, Int(j.left.rounded(.up)))) }
    private func work(_ j: Realm.Job) -> some View {
        VStack(spacing: 3) {
            Text(left(j)).font(Craft.font(11.5)).monospacedDigit().foregroundStyle(.white)
            GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.22)); Capsule().fill(Craft.gold).frame(width: max(6, g.size.width * j.part)) } }.frame(height: 6)
        }
    }
    /// What the Smithy does now, and how far it can go.
    private var anvil: some View {
        HStack(spacing: 14) {
            TokenArt(token: .smithy).frame(width: 76, height: 76)
            VStack(alignment: .leading, spacing: 6) {
                if let j = r.troopJob {
                    Text("\(j.troop.name) to rank \(r.ranks[j.troop.number] + 1)").font(Craft.font(15)).foregroundStyle(.white)
                    work(j.job).frame(maxWidth: 200)
                    Text("One troop at a time.").font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.faded)
                } else {
                    Text("The anvil is free").font(Craft.font(15)).foregroundStyle(.white)
                    Text(r.topRank < Rules.top ? "It makes troops better up to rank \(r.topRank). A higher Smithy goes further." : "It makes troops better up to rank \(Rules.top), the highest. After that, a larger army still helps.").font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.faded).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18).frame(maxWidth: .infinity, maxHeight: .infinity).background(Craft.ink.opacity(0.55), in: .rect(cornerRadius: 14)).accessibilityElement(children: .combine)
    }
    private var detail: some View {
        let t = model.row(in: .smithy).map { TroopRows.all[$0] }, why = t.flatMap { r.troopJob?.troop == $0 ? nil : r.whyNotRaise($0) }
        return DetailLine(name: t?.name, text: t.map(gain) ?? "Click a card to make that troop better. The heart marks strength, the bolt harm.", warning: why?.text)
    }
}

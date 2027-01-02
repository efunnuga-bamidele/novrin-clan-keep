import KeepCore
import NovrinUI
import SwiftUI

/// Gives a card its feel under the mouse.
struct CardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Face(configuration: configuration) }
    private struct Face: View {
        let configuration: Configuration
        @State private var isOver = false
        var body: some View {
            configuration.label.offset(y: configuration.isPressed ? 2 : 0).brightness(isOver ? 0.05 : 0)
                .contentShape(.rect(cornerRadius: 14)).onHover { isOver = $0 }.modifier(Bounce(isDown: configuration.isPressed))
        }
    }
}
/// A timber card: a picture on lit colour above, words on dark below.
struct GameCard<Words: View>: View {
    let image: Wish, stuff: Craft.Stuff
    var badge: String?, isReady = true, isLocked = false, isQuiet = false, isChosen = false, zoom = 1.16
    @ViewBuilder let words: Words
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                let t = (isLocked ? .slate : stuff).tones
                LinearGradient(colors: [Color(hex: t.0), Color(hex: t.1)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [.white.opacity(isLocked ? 0.25 : 0.65), .white.opacity(0)], center: .center, startRadius: 2, endRadius: 56)
                Thumb(image: image).scaleEffect(zoom).padding(.horizontal, 5).padding(.top, 9).padding(.bottom, 5).saturation(isLocked ? 0 : 1).opacity(isLocked ? 0.6 : 1)
                // Nothing to do here now: the cards that can be built stand out
                if isQuiet { Craft.ink.opacity(0.28) }
                if isLocked { Image(systemName: "lock.fill").font(.system(size: 24, weight: .black)).inked(1.3) }
            }
            .overlay(alignment: .topTrailing) { if let badge { Badge(text: badge).padding(4) } }
            .frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
            words.frame(maxWidth: .infinity).background(Color(hex: 0x2E1A0E))
        }
        .clipShape(.rect(cornerRadius: 10, style: .continuous)).padding(4.5).padding(.bottom, 4)
        .background(Carved(stuff: isLocked ? .dark : .timber, corner: 14, isGilded: isReady))
        .overlay { if isChosen { RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(Craft.ink, lineWidth: 5).padding(-3); RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(.white, lineWidth: 3).padding(-2) } }
    }
}
/// A short number on dark with a gold edge.
struct Badge: View {
    let text: String
    var body: some View { Text(text).font(Craft.font(11)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 6).frame(height: 18).background(Craft.ink, in: .capsule).overlay(Capsule().strokeBorder(Craft.gold, lineWidth: 1)).fixedSize() }
}
/// The name of a group of cards, with a gold line after it.
struct GroupTitle: View {
    let text: String
    var body: some View {
        HStack(spacing: 8) { Text(text).font(Craft.font(13)).foregroundStyle(Color(hex: 0xFFE2A0)).fixedSize().accessibilityAddTraits(.isHeader); Capsule().fill(Craft.gold).frame(height: 1.5).opacity(0.6) }.frame(height: 18)
    }
}

// MARK: Build

/// What a card of the build list says below its name.
enum BuildState: Equatable {
    case ready, short, built, full
    static func of(_ k: Kind, _ r: Realm) -> Self {
        switch r.whyNotBuild(k) { case nil: .ready; case .count: .built; case .full, .army: .full; default: .short }
    }
    /// Nil where the price stands.
    var tag: String? {
        self == .built ? "Built" : self == .full ? "Full" : nil
    }
    /// What the Keep provides for, and what one beyond that costs.
    static func words(_ k: Kind, _ r: Realm) -> String {
        let extra = r.extra(k), most = k.isWorld ? r.base.count(k) + 1 - extra : k.count(keep: r.level)
        if extra == 0 || (k.isSingle && r.base.count(k) > 0) { return k.about }
        if k.isWorld { return "There is a good place for \(most). This one costs \(50 * extra)% more. \(k.about)" }
        return "\(most == 0 ? "Your Keep does not provide for this yet" : "Your Keep provides for \(most)"), so this one costs \(50 * extra)% more. \(k.about)"
    }
}

/// All buildings at once, hanging over the upper part of the field.
struct BuildShelf: View {
    let model: AppModel
    private var r: Realm { model.realm }
    nonisolated static let gap = 7.0, margin = 12.0
    var body: some View {
        GeometryReader { g in
            let width = min(1240, g.size.width), columns = Double(AppModel.buildColumns), card = (width - 10 - Self.margin * 2 - Self.gap * (columns - 1)) / columns, high = min(184, max(showsGuard ? 110 : 128, (g.size.height - (showsGuard ? 251 : 200)) / 2))
            let items = model.buildItems, rows = stride(from: 0, to: items.count, by: AppModel.buildColumns).map { Array(items[$0..<min(items.count, $0 + AppModel.buildColumns)]) }
            GamePanel(title: "Build", close: { model.panel = nil }) {
                VStack(spacing: 9) {
                    tabs
                    VStack(alignment: .leading, spacing: Self.gap) {
                        ForEach(rows, id: \.self) { row in HStack(spacing: Self.gap) { ForEach(row, id: \.self) { self.card($0, items.firstIndex(of: $0)!, card).frame(width: card, height: high) } } }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .contain).accessibilityLabel(AppModel.buildGroups[model.buildTab].name)
                    if showsGuard { GuardCard(model: model) }
                    detail
                }
                .padding(.horizontal, Self.margin).padding(.top, 4).padding(.bottom, 10)
            }
            .frame(width: width).frame(maxWidth: .infinity)
        }
    }
    private var showsGuard: Bool { AppModel.buildGroups[model.buildTab].name == KeepCore.Group.defence.name }
    private var tabs: some View {
        HStack(spacing: 5) {
            ForEach(Array(AppModel.buildGroups.enumerated()), id: \.offset) { n, g in
                let isOn = n == model.buildTab
                Button { model.openTab(n) } label: {
                    Text(g.name).font(Craft.font(12.5)).foregroundStyle(isOn ? Craft.ink : Color(hex: 0xFFE2A0)).lineLimit(1).minimumScaleFactor(0.75).padding(.horizontal, 6)
                        .frame(maxWidth: .infinity).frame(height: 28).background(isOn ? AnyShapeStyle(Craft.gold) : AnyShapeStyle(Craft.ink.opacity(0.55)), in: .rect(cornerRadius: 9)).contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
    }
    private func picture(_ i: AppModel.BuildItem) -> Wish { Thumbs.item(i, r) }
    @ViewBuilder private func card(_ i: AppModel.BuildItem, _ n: Int, _ width: Double) -> some View {
        switch i {
        case .roads:
            let p = model.roadPlan
            Button { model.take(i) } label: {
                GameCard(image: picture(i), stuff: .sea, isReady: r.whyNotLay(p) == nil, isQuiet: p.squares.isEmpty, isChosen: n == model.row(in: .build)) {
                    VStack(spacing: 1) {
                        Text(i.name).font(Craft.font(12)).foregroundStyle(.white).multilineTextAlignment(.center).lineLimit(2).lineSpacing(-2).minimumScaleFactor(0.8).frame(height: 30)
                        if p.squares.isEmpty { Text("All joined").font(Craft.font(11.5)).foregroundStyle(Craft.faded).frame(height: 18) } else { p.price.view(r, hasTimes: false, size: 11).frame(height: 18) }
                    }
                }
            }
            .buttonStyle(CardStyle()).onHover { if $0 { model.point(at: n, in: .build) } }.help(i.about).accessibilityLabel("\(i.name). \(AppModel.roadWords(p, r)) \(i.about)")
        case .ground:
            Button { model.take(i) } label: {
                GameCard(image: picture(i), stuff: .sea, isReady: i.refusal(r) == nil, isChosen: n == model.row(in: .build)) {
                    Text(i.name).font(Craft.font(12.5)).foregroundStyle(.white).frame(height: 44)
                }
            }
            .buttonStyle(CardStyle()).onHover { if $0 { model.point(at: n, in: .build) } }.help(i.about).accessibilityLabel("\(i.name). \(i.about)")
        case .kind(let k): card(k, n, width)
        }
    }
    private func card(_ k: Kind, _ n: Int, _ width: Double) -> some View {
        let state = BuildState.of(k, r), have = r.base.count(k), p = r.price(k)
        return Button { model.choose(k) } label: {
            GameCard(image: picture(.kind(k)), stuff: .of(k), badge: "\(have)", isReady: state == .ready, isQuiet: state == .built || state == .full, isChosen: n == model.row(in: .build)) {
                VStack(spacing: 1) {
                    Text(k.name).font(Craft.font(12.5)).foregroundStyle(.white).multilineTextAlignment(.center).lineLimit(2).lineSpacing(-2).minimumScaleFactor(0.85).frame(height: p.goods.isEmpty ? 32 : 18)
                    if let t = state.tag { Text(t).font(Craft.font(11.5)).foregroundStyle(Craft.faded).lineLimit(1).minimumScaleFactor(0.8).frame(height: 20) } else {
                        p.view(r, hasTimes: false, size: width < 104 ? 11 : 12.5).frame(height: p.goods.isEmpty ? 20 : 17)
                        if !p.goods.isEmpty { GoodsRow(goods: p.goods, size: 10.5).frame(height: 15) }
                    }
                }
                .padding(.horizontal, 3).padding(.top, 2).padding(.bottom, 4)
            }
        }
        .buttonStyle(CardStyle()).onHover { if $0 { model.point(at: n, in: .build) } }
        .help(k.about).accessibilityLabel("\(k.name), \(have) built. \(r.whyNotBuild(k)?.text ?? BuildState.words(k, r))")
    }
    /// What the marked building is good for.
    private var detail: some View {
        let i = model.row(in: .build).map { model.buildItems[$0] }, words: String? = i.map { if case .kind(let k) = $0 { BuildState.words(k, r) } else { $0.about } }
        return DetailLine(name: i?.name, text: words ?? "Choose something, then click where it shall stand. Tab leads to the next list.", warning: i.flatMap { $0.refusal(r)?.text })
    }
}
/// Goods with their signs, in a fixed order.
struct GoodsRow: View {
    let goods: [Goods: Int]
    var size = 13.0
    var isShort: (Goods) -> Bool = { _ in false }
    var body: some View {
        HStack(spacing: size * 0.6) {
            ForEach(Goods.allCases.filter { (goods[$0] ?? 0) > 0 }, id: \.self) { g in
                HStack(spacing: 2) { GoodsIcon(goods: g).frame(width: size * 1.35, height: size * 1.35); Text("\(goods[g]!)").font(Craft.font(size)).monospacedDigit().foregroundStyle(isShort(g) ? Tone.warning : .white) }
                    .fixedSize().accessibilityElement(children: .ignore).accessibilityLabel("\(goods[g]!) \(g.name.lowercased())")
            }
        }
    }
}
/// A rendered picture of each of the goods; its first letter until there is one.
struct GoodsIcon: View {
    let goods: Goods
    var body: some View {
        if let i = Thumbs.goods(goods) { Thumb(image: i) } else { Text(goods.name.prefix(1)).font(Craft.font(10)).foregroundStyle(Craft.ink).frame(maxWidth: .infinity, maxHeight: .infinity).background(Craft.gold, in: .circle) }
    }
}

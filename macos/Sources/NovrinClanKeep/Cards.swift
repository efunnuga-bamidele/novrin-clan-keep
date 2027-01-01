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
    let image: CGImage, stuff: Craft.Stuff
    var badge: String?, isReady = true, isLocked = false, isQuiet = false, isChosen = false
    @ViewBuilder let words: Words
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                let t = (isLocked ? .slate : stuff).tones
                LinearGradient(colors: [Color(hex: t.0), Color(hex: t.1)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [.white.opacity(isLocked ? 0.25 : 0.65), .white.opacity(0)], center: .center, startRadius: 2, endRadius: 56)
                Thumb(image: image).scaleEffect(1.16).padding(.horizontal, 5).padding(.top, 9).padding(.bottom, 5).saturation(isLocked ? 0 : 1).opacity(isLocked ? 0.6 : 1)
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
    case ready, short, full(next: Int?), locked(Int)
    static func of(_ k: Kind, _ r: Realm) -> Self {
        let have = r.base.count(k)
        if k.count(keep: r.level) == 0 { return .locked(k.first) }
        if have >= k.count(keep: r.level) { return .full(next: (r.level...Rules.top).first { k.count(keep: $0) > have }) }
        return r.whyNotBuild(k) == nil ? .ready : .short
    }
    /// Nil where the price stands.
    var tag: String? {
        switch self {
        case .ready, .short: nil
        case .full(let n): n.map { "Next: Keep \($0)" } ?? "All built"
        case .locked(let n): "Keep level \(n)"
        }
    }
    var isLocked: Bool { if case .locked = self { true } else { false } }
    var isFull: Bool { if case .full = self { true } else { false } }
}

/// All buildings at once, hanging over the upper part of the field.
struct BuildShelf: View {
    let model: AppModel
    @State private var over: Kind?
    private var r: Realm { model.realm }
    static let gap = 7.0, margin = 12.0
    var body: some View {
        GeometryReader { g in
            let width = min(1240, g.size.width), card = (width - 10 - Self.margin * 2 - Self.gap * Double(AppModel.buildColumns - 1)) / Double(AppModel.buildColumns), high = min(184, max(132, (g.size.height - 196) / 2))
            GamePanel(title: "Build", close: { model.panel = nil }) {
                VStack(spacing: 9) {
                    group(AppModel.buildGroups[0], card, high)
                    HStack(spacing: Self.gap) { ForEach(AppModel.buildGroups.dropFirst(), id: \.name) { group($0, card, high) } }
                    detail
                }
                .padding(.horizontal, Self.margin).padding(.top, 4).padding(.bottom, 10)
            }
            .frame(width: width).frame(maxWidth: .infinity)
        }
    }
    private func group(_ g: AppModel.BuildGroup, _ width: Double, _ high: Double) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            GroupTitle(text: g.name)
            HStack(spacing: Self.gap) { ForEach(g.kinds, id: \.self) { card($0, width).frame(width: width, height: high) } }
        }
        .fixedSize(horizontal: true, vertical: false).accessibilityElement(children: .contain).accessibilityLabel(g.name)
    }
    private func picture(_ k: Kind) -> CGImage { Thumbs.building(k, k == .wall ? r.base.wallLevel : 1) }
    private func card(_ k: Kind, _ width: Double) -> some View {
        let state = BuildState.of(k, r), have = r.base.count(k), most = k.count(keep: r.level)
        return Button { model.choose(k) } label: {
            GameCard(image: picture(k), stuff: .of(k), badge: state.isLocked ? nil : "\(have)/\(most)", isReady: state == .ready, isLocked: state.isLocked, isQuiet: state.isFull, isChosen: model.row == AppModel.buildRows.firstIndex(of: k)) {
                VStack(spacing: 2) {
                    Text(k.name).font(Craft.font(12.5)).foregroundStyle(.white).multilineTextAlignment(.center).lineLimit(2).lineSpacing(-2).minimumScaleFactor(0.85).frame(height: 32)
                    Group { if let t = state.tag { Text(t).font(Craft.font(11.5)).foregroundStyle(state.isLocked ? Color(hex: 0xFFE2A0) : Craft.faded).lineLimit(1).minimumScaleFactor(0.8) } else { k.price(1).view(r, hasTimes: false, size: width < 104 ? 11 : 12.5) } }.frame(height: 20)
                }
                .padding(.horizontal, 3).padding(.top, 2).padding(.bottom, 4)
            }
        }
        .buttonStyle(CardStyle()).onHover { if $0 { over = k } else if over == k { over = nil } }
        .help(k.about).accessibilityLabel("\(k.name), \(have) of \(most). \(r.whyNotBuild(k)?.text ?? k.about)")
    }
    /// What the building under the mouse, or chosen by keys, is good for.
    private var detail: some View {
        let k = over ?? model.row.map { AppModel.buildRows[$0] }
        return HStack(spacing: 10) {
            if let k {
                Text(k.name).font(Craft.font(14)).foregroundStyle(Color(hex: 0xFFE2A0)).fixedSize()
                Text(k.about).font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if let w = r.whyNotBuild(k) { Text(w.text).font(Craft.font(12, .bold)).foregroundStyle(Tone.warning).multilineTextAlignment(.trailing).lineLimit(2).frame(maxWidth: 250, alignment: .trailing) }
            } else { Text("Choose a building, then click where it shall stand.").font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper).frame(maxWidth: .infinity) }
        }
        .padding(.horizontal, 14).frame(height: 42).frame(maxWidth: .infinity).background(Craft.ink.opacity(0.7), in: .rect(cornerRadius: 11)).accessibilityHidden(true)
    }
}

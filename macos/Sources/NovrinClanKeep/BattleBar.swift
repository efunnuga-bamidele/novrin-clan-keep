import AppKit
import KeepCore
import NovrinUI
import SwiftUI

extension Help {
    /// The key that chooses it in a battle. The Battle menu listens to it.
    var key: String { switch self { case .balm: "D"; case .ward: "F"; case .roots: "G" } }
}

/// Everybody who came along, each with the key that chooses it.
struct BattleBar: View {
    struct Slot { let choice: Fight.Choice, name: String, key: String? }
    /// What the number keys are called from left to right. The twelfth troop has none.
    static let troopKeys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-"]
    /// Goes by the army at the start, so that no key changes during a battle.
    static let heroKeys = ["C", "Y", "Z"]
    static func slots(_ a: Army, heroes: [Called]? = nil) -> [Slot] {
        let troops = Troop.allCases.filter { a[$0] > 0 }.enumerated().map { n, t in Slot(choice: .troop(t), name: t.name, key: n < troopKeys.count ? troopKeys[n] : nil) }
        return troops + zip(heroes ?? [], heroKeys).map { Slot(choice: .hero($0.troop), name: $0.troop.name, key: $1) } + Help.allCases.filter { a[$0] > 0 }.map { Slot(choice: .help($0), name: $0.name, key: $0.key) }
    }
    /// What a number key chooses: 1 to 9, 10 for 0 and 11 for the minus.
    static func choice(_ number: Int, in a: Army) -> Fight.Choice? {
        guard troopKeys.indices.contains(number - 1) else { return nil }
        return slots(a).first { $0.key == troopKeys[number - 1] }?.choice
    }
    static let gap = 3.0, split = 8.0, high = 76.0
    static func width(_ room: Double, _ n: Int, splits: Int = 1) -> Double { min(86, (room - split * Double(splits) - gap * Double(n)) / Double(max(1, n))) }
    /// With very many kinds of troops there is only room for their pictures.
    static func hasNames(_ width: Double) -> Bool { width >= 58 }
    static func letters(_ width: Double) -> Double { width < 70 ? 10 : 11.5 }

    let model: AppModel, fight: Fight
    var body: some View {
        let all = fight.battle.setup.army, left = fight.status.left, slots = Self.slots(all, heroes: fight.battle.setup.heroes)
        GeometryReader { g in
            let w = Self.width(g.size.width, slots.count, splits: 2), firsts = [slots.firstIndex { if case .help = $0.choice { true } else { false } }, slots.firstIndex { if case .hero = $0.choice { true } else { false } }].filter { $0 != 0 }
            HStack(spacing: Self.gap) {
                ForEach(Array(slots.enumerated()), id: \.element.name) { n, s in
                    if firsts.contains(n) { Capsule().fill(Craft.gold).frame(width: 2, height: 46).frame(width: Self.split - Self.gap) }
                    slot(s, { switch s.choice { case .troop(let t): left[t]; case .help(let h): left[h]; case .hero(let t): switch fight.status.heroes[t] { case .waiting: 1; case .up(let n): n; default: 0 } } }(), w)
                }
                if slots.isEmpty { Text("No troops. Train some in your village.").font(Craft.font(13, .semibold)).foregroundStyle(.white) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: Self.high)
    }
    private func slot(_ s: Slot, _ n: Int, _ w: Double) -> some View {
        let isOn = fight.choice == s.choice, corner = 11.0
        // Once a hero is down, its card is its power
        let hero: Troop? = if case .hero(let t) = s.choice { t } else { nil }, hand = hero.flatMap { fight.status.heroes[$0] }, isDown = hero != nil && hand != .waiting
        let name = isDown ? hero!.power.name : s.name, mark = hand == .waiting ? "crown.fill" : hand == .beaten ? "xmark" : "bolt.fill"
        let words = hero == nil ? "\(s.name), \(n) left" : hand == .waiting ? "\(hero!.ownName), \(s.name), not on the field yet" : hand == .beaten ? "\(hero!.ownName) is beaten" : "\(name) of \(hero!.ownName), \(n) left"
        let (image, stuff, about): (Wish, Craft.Stuff, String) = switch s.choice {
        case .troop(let t): (Thumbs.troop(t), .of(t), "\(t.goesFor). \(t.strong)")
        case .help(let h): (Thumbs.help(h), .honey, h.about)
        case .hero(let t): (Thumbs.hero(t), isDown ? .clay : .sea, isDown ? t.power.about : "Choose, then click where \(t.ownName) lands. Then the card starts \(t.power.name).")
        }
        let tones = (n > 0 ? stuff : .slate).tones
        return Button { model.choose(s.choice) } label: {
            VStack(spacing: 0) {
                ZStack {
                    LinearGradient(colors: [Color(hex: tones.0), Color(hex: tones.1)], startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [.white.opacity(0.55), .white.opacity(0)], center: .center, startRadius: 2, endRadius: 40)
                    Thumb(image: image).scaleEffect(stuff == .honey ? 1 : 1.25).padding(.top, 7).padding(.bottom, 2).saturation(n > 0 ? 1 : 0).opacity(n > 0 ? 1 : 0.5)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
                if Self.hasNames(w) { Text(name).font(Craft.font(Self.letters(w), .bold)).foregroundStyle(n > 0 ? .white : Craft.faded).lineLimit(1).minimumScaleFactor(hero == nil ? 0.85 : 0.65).padding(.horizontal, hero == nil ? 0 : 3).frame(maxWidth: .infinity).frame(height: 18).background(isOn ? Color(hex: 0x07504B) : Color(hex: 0x2E1A0E)) }
            }
            .overlay(alignment: .topLeading) {
                if let k = s.key { Text(k).font(Craft.font(11)).foregroundStyle(Craft.ink).frame(width: 16, height: 16).background(Craft.paper, in: .rect(cornerRadius: 5)).overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Craft.ink, lineWidth: 1)).padding(3) }
            }
            .overlay(alignment: .topTrailing) {
                if hero == nil { Badge(text: "\(n)").padding(2) } else {
                    HStack(spacing: 2) { Image(systemName: mark).font(.system(size: 9, weight: .black)); if isDown, hand != .beaten { Text("\(n)").font(Craft.font(11)).monospacedDigit() } }
                        .foregroundStyle(Color(hex: 0xFFE08A)).padding(.horizontal, 5).frame(height: 18).background(Craft.ink, in: .capsule).overlay(Capsule().strokeBorder(Craft.gold, lineWidth: 1)).padding(2)
                }
            }
            .clipShape(.rect(cornerRadius: corner, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: corner, style: .continuous).strokeBorder(Craft.ink, lineWidth: isOn ? 4.5 : 1.5); if isOn { RoundedRectangle(cornerRadius: corner, style: .continuous).strokeBorder(.white, lineWidth: 3) } }
            .frame(width: w, height: Self.high - 2)
        }
        .buttonStyle(CardStyle()).disabled(n == 0 || fight.isDone).help("\(name)\(s.key.map { " (\($0))" } ?? ""): \(about)")
        .accessibilityLabel(words).accessibilityHint(s.key.map { "Key \($0 == "-" ? "minus" : $0)" } ?? "").accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

import KeepCore
import NovrinUI
import SwiftUI

struct RaidsPage: View {
    @Bindable var model: AppModel
    private var r: Realm { model.realm }
    var body: some View {
        GamePage(title: "Raids", note: "\(r.allStars) of \(Campaign.villages.count * 3) stars. Each village opens when the one before has a star.") {
            HStack(alignment: .top, spacing: 0) {
                SteadyScroll(margin: 12) { width in
                    VStack(spacing: 10) { ForEach(Land.allCases, id: \.self) { l in LandCard(model: model, land: l, width: width) } }.padding(.top, 2)
                }
                SteadyScroll(margin: 0) { _ in VStack(spacing: 10) { TargetCard(model: model); EndlessCard(model: model) }.padding(.top, 2) }.frame(width: 326).padding(.trailing, 12)
            }
        }
    }
}
/// One of the five lands with its six villages along a path.
private struct LandCard: View {
    let model: AppModel, land: Land, width: Double
    private var villages: [Village] { Campaign.villages.filter { $0.land == land } }
    var body: some View {
        let k = GroundArt.look(land), step = width / 6
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [color(k.around * 0.72), color(k.ground * 0.6)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Path { p in
                for i in 0..<6 { let c = at(i, step), q = CGPoint(x: c.x, y: c.y - 24); if i == 0 { p.move(to: q) } else { let a = at(i - 1, step), b = CGPoint(x: a.x, y: a.y - 24); p.addCurve(to: q, control1: CGPoint(x: b.x + step / 2, y: b.y), control2: CGPoint(x: q.x - step / 2, y: q.y)) } }
            }
            .stroke(Craft.paper.opacity(0.8), style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [1, 10])).shadow(color: Craft.ink, radius: 0, y: 1.5)
            Text(land.name).font(Craft.font(13.5)).inked().padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 8).background(Carved(stuff: .dark, corner: 10, lip: 3, isGilded: true)).padding(8).accessibilityAddTraits(.isHeader)
            ForEach(Array(villages.enumerated()), id: \.element.id) { i, v in medal(v, step).position(at(i, step)) }
        }
        .frame(width: width, height: 156).clipShape(.rect(cornerRadius: 13, style: .continuous)).overlay { RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Craft.ink, lineWidth: 4); RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Craft.gold, lineWidth: 2) }
        .accessibilityElement(children: .contain)
    }
    private func at(_ i: Int, _ step: Double) -> CGPoint { CGPoint(x: step * (Double(i) + 0.5), y: 94 + [10.0, -6, 8, -8, 6, -4][i]) }
    private func color(_ k: RGB) -> Color { Color(.sRGB, red: k.x, green: k.y, blue: k.z) }
    private func medal(_ v: Village, _ step: Double) -> some View {
        let isOpen = model.realm.isOpen(v.id), isOn = model.target == .village(v.id), stars = model.realm.starCount(v.id)
        return Button { model.target = .village(v.id); model.sound(.tap) } label: {
            VStack(spacing: 1) {
                ZStack {
                    if isOn { ShieldShape().fill(Craft.ink).padding(-6); ShieldShape().fill(.white).padding(-4) }
                    ShieldShape().fill(Craft.ink)
                    ShieldShape().fill(Craft.gold).padding(1.5).opacity(isOpen ? 1 : 0.45)
                    ShieldShape().fill(LinearGradient(colors: (isOpen ? (stars > 0 ? [0x1A8A7E, 0x07504B] : [0xCC5238, 0x7A2414]) : [0x55483D, 0x2E241C]).map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)).padding(4)
                    if isOpen { Text("\(v.id)").font(Craft.font(18)).inked(1.2).offset(y: -2) } else { Image(systemName: "lock.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(Craft.faded).offset(y: -2) }
                }
                .frame(width: 42, height: 48)
                HStack(spacing: 1) { ForEach(0..<3, id: \.self) { Image(systemName: "star.fill").font(.system(size: 11, weight: .black)).foregroundStyle($0 < stars ? Color(hex: 0xFFD56B) : Color(hex: 0x3B2213)).shadow(color: Craft.ink, radius: 0, x: 1, y: 1).shadow(color: Craft.ink, radius: 0, x: -1, y: -0.5) } }.opacity(isOpen ? 1 : 0)
                Text(v.name).font(Craft.font(11, .bold)).foregroundStyle(isOn ? Craft.ink : .white).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 6).frame(height: 18).background(isOn ? AnyShapeStyle(Craft.paper) : AnyShapeStyle(Craft.ink.opacity(0.78)), in: .capsule).frame(maxWidth: step - 3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(CardStyle())
        .accessibilityLabel("\(v.id), \(v.name), \(isOpen ? "\(stars) of 3 stars" : "closed")").accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
/// The village that was chosen, and the way there.
private struct TargetCard: View {
    let model: AppModel
    private var r: Realm { model.realm }
    var body: some View {
        let t = model.target
        Niche {
            if let b = r.base(of: t) {
                let v: Village? = if case .village(let n) = t { Campaign.villages[n - 1] } else { nil }, isOpen = v.map { r.isOpen($0.id) } ?? true
                Thumb(image: Thumbs.village(b, AppModel.land(t), isLight: model.isLight)).clipShape(.rect(cornerRadius: 9)).padding(4).padding(.bottom, 3).background(Carved(stuff: .timber, corner: 12, lip: 3, isGilded: true)).frame(maxWidth: .infinity).frame(height: 165)
                HStack { Text(AppModel.title(t)).font(Craft.font(19)).inked().accessibilityAddTraits(.isHeader); Spacer(); if let v { Stars(count: r.starCount(v.id), size: 15) } }
                Text(v?.word ?? "Drawn from its number. The same number gives the same village on every Mac.").font(Craft.font(13, .semibold)).foregroundStyle(Craft.paper).fixedSize(horizontal: false, vertical: true)
                HStack { Text("Loot").font(Craft.font(13, .semibold)); Spacer(); GoodsLine(stone: Realm.loot(t).stone, honey: Realm.loot(t).honey) }
                if let v { HStack { Text("Can be won with").font(Craft.font(13, .semibold)); Spacer(); Text("Keep level \(v.level)").font(Craft.font(13)).foregroundStyle(r.level < v.level ? Tone.warning : .white) } }
                if !isOpen { Text("Win a star at \(Campaign.villages[max(0, v!.id - 2)].name) first.").font(Craft.font(13, .semibold)).foregroundStyle(Tone.warning) }
                if r.heroes != nil { RaidHeroes(model: model) }
                Button { model.scout(t) } label: { Text("Go there").frame(width: 262) }.buttonStyle(GameButton(rank: .primary, size: 15)).disabled(!isOpen).keyboardShortcut(.defaultAction)
                HStack { Text("Your army: \(r.army.count) troops, room \(r.army.room) of \(r.troopRoom)").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded); Spacer(); Button("Train") { model.page = .village; model.panel = .army }.buttonStyle(GameButton(size: 12)) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
/// Up to three heroes for the next raid. Nobody has to come along.
private struct RaidHeroes: View {
    let model: AppModel
    var body: some View {
        let all = Troop.heroes.compactMap(model.realm.hero), going = model.raidHeroes, one = 41.0
        VStack(alignment: .leading, spacing: 6) {
            HStack { Text("Heroes").font(Craft.font(13, .semibold)); Spacer(); Text("\(going.count) of \(Rules.mostCalled) go along").font(Craft.font(13)).monospacedDigit() }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(one), spacing: 5), count: 6), alignment: .leading, spacing: 5) {
                ForEach(all, id: \.troop) { h in
                    let isOn = model.settings.raidHeroes.contains(h.troop), rests = GuildShelf.rests(h)
                    Button { model.takeAlong(h.troop) } label: {
                        ZStack {
                            LinearGradient(colors: (isOn ? [0x1A8A7E, 0x07504B] : [0x55483D, 0x2E241C]).map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
                            Thumb(image: Thumbs.hero(h.troop)).scaleEffect(1.2).padding(.top, 4).saturation(rests == nil ? 1 : 0).opacity(rests == nil ? 1 : 0.55)
                            if rests != nil { Image(systemName: "zzz").font(.system(size: 12, weight: .black)).foregroundStyle(.white) }
                        }
                        .frame(width: one, height: 46).clipShape(.rect(cornerRadius: 9, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(isOn ? AnyShapeStyle(Craft.gold) : AnyShapeStyle(Craft.ink), lineWidth: isOn ? 2.5 : 1.5) }
                        .overlay(alignment: .bottomTrailing) { if isOn { Image(systemName: "checkmark.circle.fill").font(.system(size: 14, weight: .black)).symbolRenderingMode(.palette).foregroundStyle(Craft.ink, Color(hex: 0xFFE08A)).padding(2) } }
                    }
                    .buttonStyle(CardStyle()).help("\(h.troop.ownName), \(h.troop.name), level \(h.level)\(rests.map { ". \($0)" } ?? ""). \(h.troop.power.name): \(h.troop.power.about)")
                    .accessibilityLabel("\(h.troop.name) \(h.troop.ownName), level \(h.level)\(rests.map { ", \($0)" } ?? "")").accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
    }
}
private struct EndlessCard: View {
    let model: AppModel
    @State private var number = 1.0
    @State private var strength = 0
    var body: some View {
        let s = strength == 0 ? model.realm.level : strength
        Niche(title: "Villages without end") {
            HStack {
                Text("Number").font(Craft.font(13, .semibold)); Spacer()
                NumberField("Number of the village", value: $number, in: 1...999_999, width: 84)
                Button("Any") { number = Double(model.start() % 999_999 + 1); show(s) }.buttonStyle(GameButton(size: 12)).help("Another number")
            }
            HStack { Text("Strength").font(Craft.font(13, .semibold)); Spacer(); Stepper("\(s)", value: Binding { s } set: { strength = min(Rules.top, max(1, $0)); show(strength) }, in: 1...Rules.top).font(Craft.font(14)).accessibilityLabel("Strength").accessibilityValue("\(s)") }
            Button { show(s) } label: { Text("Show it").frame(width: 262) }.buttonStyle(GameButton(size: 13))
        }
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { if case .endless(let n, let t) = model.target { number = Double(n); strength = t } }
        .onChange(of: number) { if case .endless = model.target { show(s) } }
    }
    private func show(_ s: Int) { model.target = .endless(number: Int(min(999_999, max(1, number))), strength: s) }
}

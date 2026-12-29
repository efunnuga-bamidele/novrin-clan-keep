import KeepCore
import NovrinUI
import SwiftUI

struct RaidsPage: View {
    @Bindable var model: AppModel
    private var r: Realm { model.realm }
    var body: some View {
        VStack(spacing: 14) {
            PageHead("Raids", note: "\(r.allStars) of \(Campaign.villages.count * 3) stars. Each village opens when the one before has a star.")
            HStack(alignment: .top, spacing: 18) {
                SteadyScroll(margin: 14) { width in
                    VStack(spacing: 14) { ForEach(Land.allCases, id: \.self) { l in LandCard(model: model, land: l, width: width) } }
                }
                SteadyScroll(margin: 0) { _ in VStack(spacing: 14) { TargetCard(model: model); EndlessCard(model: model) } }.frame(width: 330).padding(.trailing, 18)
            }
        }
        .padding(.top, 6)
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
                for i in 0..<6 { let c = at(i, step), q = CGPoint(x: c.x, y: c.y - 22); if i == 0 { p.move(to: q) } else { let a = at(i - 1, step), b = CGPoint(x: a.x, y: a.y - 22); p.addCurve(to: q, control1: CGPoint(x: b.x + step / 2, y: b.y), control2: CGPoint(x: q.x - step / 2, y: q.y)) } }
            }
            .stroke(.white.opacity(0.55), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 9]))
            Text(land.name).font(.system(size: 14, weight: .semibold)).padding(12).accessibilityAddTraits(.isHeader)
            ForEach(Array(villages.enumerated()), id: \.element.id) { i, v in medal(v, step).position(at(i, step)) }
        }
        .frame(width: width, height: 148).clipShape(.rect(cornerRadius: 18, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Tone.edge))
        .accessibilityElement(children: .contain)
    }
    private func at(_ i: Int, _ step: Double) -> CGPoint { CGPoint(x: step * (Double(i) + 0.5), y: 84 + [10.0, -6, 8, -8, 6, -4][i]) }
    private func color(_ k: RGB) -> Color { Color(.sRGB, red: k.x, green: k.y, blue: k.z) }
    private func medal(_ v: Village, _ step: Double) -> some View {
        let isOpen = model.realm.isOpen(v.id), isOn = model.target == .village(v.id), stars = model.realm.starCount(v.id)
        return Button { model.target = .village(v.id); model.sound(.tap) } label: {
            VStack(spacing: 3) {
                ZStack {
                    Circle().fill(isOpen ? Color(hex: 0xF4EAD2) : Color(hex: 0x40484E)).overlay(Circle().strokeBorder(isOn ? .white : .black.opacity(0.35), lineWidth: isOn ? 4 : 2)).frame(width: 44, height: 44)
                    if isOpen { Text("\(v.id)").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(hex: 0x3A2C1C)) } else { Image(systemName: "lock.fill").font(.system(size: 14)).foregroundStyle(.white.opacity(0.7)) }
                }
                Stars(count: stars, size: 9).opacity(isOpen ? 1 : 0)
                Text(v.name).font(.system(size: 10.5, weight: isOn ? .bold : .medium)).lineLimit(2).multilineTextAlignment(.center).frame(width: min(92, step - 4), height: 27, alignment: .top)
            }
            .shadow(color: .black.opacity(0.5), radius: 2).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(v.id), \(v.name), \(isOpen ? "\(stars) of 3 stars" : "closed")").accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
/// The village that was chosen, and the way there.
private struct TargetCard: View {
    let model: AppModel
    private var r: Realm { model.realm }
    var body: some View {
        let t = model.target
        Card {
            if let b = r.base(of: t) {
                let v: Village? = if case .village(let n) = t { Campaign.villages[n - 1] } else { nil }, isOpen = v.map { r.isOpen($0.id) } ?? true
                Thumb(image: Thumbs.village(b, AppModel.land(t), isLight: model.isLight, key: AppModel.title(t))).clipShape(.rect(cornerRadius: 12)).frame(maxWidth: .infinity).frame(height: 165)
                HStack { Text(AppModel.title(t)).font(.system(size: 18, weight: .semibold)).accessibilityAddTraits(.isHeader); Spacer(); if let v { Stars(count: r.starCount(v.id), size: 15) } }
                Text(v?.word ?? "Drawn from its number. The same number gives the same village on every Mac.").font(.system(size: 13)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true)
                HStack { Text("Loot").font(.system(size: 13)); Spacer(); Goods(stone: Realm.loot(t).stone, honey: Realm.loot(t).honey) }
                if let v { HStack { Text("Can be won with").font(.system(size: 13)); Spacer(); Text("Keep level \(v.level)").font(.system(size: 13, weight: .semibold)).foregroundStyle(r.level < v.level ? Tone.warning : .white) } }
                if !isOpen { Text("Win a star at \(Campaign.villages[max(0, v!.id - 2)].name) first.").font(.system(size: 13)).foregroundStyle(Tone.warning) }
                Button { model.scout(t) } label: { Text("Go there").frame(maxWidth: .infinity) }.buttonStyle(.chip).disabled(!isOpen).keyboardShortcut(.defaultAction)
                HStack { Text("Your army: \(r.army.count) troops, room \(r.army.room) of \(r.troopRoom)").font(.system(size: 12)).foregroundStyle(Tone.secondary); Spacer(); Button("Train") { model.page = .village; model.panel = .army }.buttonStyle(.chip) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
private struct EndlessCard: View {
    let model: AppModel
    @State private var number = 1.0
    @State private var strength = 0
    var body: some View {
        let s = strength == 0 ? model.realm.level : strength
        Card("Villages without end") {
            HStack {
                Text("Number").font(.system(size: 13)); Spacer()
                NumberField("Number of the village", value: $number, in: 1...999_999, width: 84)
                Button("Any") { number = Double(model.start() % 999_999 + 1); show(s) }.buttonStyle(.chip).help("Another number")
            }
            HStack { Text("Strength").font(.system(size: 13)); Spacer(); Stepper("\(s)", value: Binding { s } set: { strength = min(8, max(1, $0)); show(strength) }, in: 1...8).font(.system(size: 14, weight: .semibold)).accessibilityLabel("Strength").accessibilityValue("\(s)") }
            Button { show(s) } label: { Text("Show it").frame(maxWidth: .infinity) }.buttonStyle(.chip)
        }
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { if case .endless(let n, let t) = model.target { number = Double(n); strength = t } }
        .onChange(of: number) { if case .endless = model.target { show(s) } }
    }
    private func show(_ s: Int) { model.target = .endless(number: Int(min(999_999, max(1, number))), strength: s) }
}

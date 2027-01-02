import KeepCore
import NovrinUI
import SwiftUI

extension Season {
    /// The colours of its feast.
    var cloth: [UInt32] { switch self { case .spring: [0xF49AB8, 0xFFF1E0, 0x8CC96A]; case .summer: [0xF2A12E, 0xFFE07A, 0xD8482E]; case .autumn: [0xC4611D, 0xE9B23A, 0x7E8B35]; case .winter: [0x3F78B4, 0xF2F6FA, 0xB2333E] } }
}
/// Pennants and lanterns on a cord, in the colours of a season.
struct Bunting: View {
    let season: Season
    var body: some View {
        Canvas { c, s in
            let most = max(1, Int(s.width / 190)), span = s.width / Double(most), sag = 26.0
            for k in 0..<most {
                let x = Double(k) * span
                c.stroke(Path { p in p.move(to: CGPoint(x: x, y: -2)); p.addQuadCurve(to: CGPoint(x: x + span, y: -2), control: CGPoint(x: x + span / 2, y: -2 + sag)) }, with: .color(Craft.ink), lineWidth: 2.5)
                for j in 0..<7 {
                    let u = (Double(j) + 0.5) / 7, at = CGPoint(x: x + u * span, y: -2 + 2 * u * (1 - u) * sag), k2 = Color(hex: season.cloth[(j + k) % 3])
                    if j == 3 {
                        let r = CGRect(x: at.x - 7, y: at.y + 4, width: 14, height: 17)
                        c.fill(Path(ellipseIn: r.insetBy(dx: -13, dy: -13)), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFD874, opacity: 0.55), .clear]), center: CGPoint(x: r.midX, y: r.midY), startRadius: 2, endRadius: 21))
                        c.fill(Path(roundedRect: r, cornerRadius: 6), with: .color(Color(hex: 0xFFD874))); c.stroke(Path(roundedRect: r, cornerRadius: 6), with: .color(Craft.ink), lineWidth: 2)
                    } else {
                        let flag = Path { p in p.addLines([CGPoint(x: at.x - 9, y: at.y), CGPoint(x: at.x + 9, y: at.y), CGPoint(x: at.x, y: at.y + 18)]); p.closeSubpath() }
                        c.stroke(flag, with: .color(Craft.ink), style: StrokeStyle(lineWidth: 3, lineJoin: .round)); c.fill(flag, with: .color(k2))
                    }
                }
            }
        }
        .frame(height: 46).allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The feast of the season with its three tasks.
struct FeastBoard: View {
    let model: AppModel
    var body: some View {
        if let f = model.realm.feast {
            VStack(spacing: 12) {
                HStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("FEAST OF THE SEASON · \(Sky.name(ofSeason: f.number).uppercased())").font(Craft.font(11)).tracking(1.5).foregroundStyle(Color(hex: 0xFFE2A0))
                        Text(f.season.feastName).font(Craft.font(28)).inked(1.4).accessibilityAddTraits(.isHeader)
                        Text(f.season.feastAbout).font(Craft.font(13.5, .semibold)).foregroundStyle(Craft.paper)
                    }
                    Spacer(minLength: 0)
                    ForEach(Self.table(f.season), id: \.key) { Thumb(image: $0).frame(width: 74, height: 74).accessibilityHidden(true) }
                }
                .padding(.top, 34)
                HStack(spacing: 12) { ForEach(f.tasks.indices, id: \.self) { task($0, f) } }.fixedSize(horizontal: false, vertical: true)
                Text("The feast lasts as long as the season. Finished tasks give their gift even if you forget it, and what you brought for others comes back.").font(Craft.font(11.5, .semibold)).foregroundStyle(Craft.faded)
            }
            .padding(.horizontal, 18).padding(.bottom, 12)
            .background { ZStack(alignment: .top) { LinearGradient(colors: [Color(hex: f.season.cloth[2]), Color(hex: 0x1C4B47)], startPoint: .topTrailing, endPoint: .bottomLeading); Color.black.opacity(0.3); Bunting(season: f.season) } }
            .clipShape(.rect(cornerRadius: 13, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Craft.ink, lineWidth: 4); RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Craft.gold, lineWidth: 2) }
        }
    }
    /// What lies on the table.
    static func table(_ s: Season) -> [Wish] {
        let all: [Goods] = switch s { case .spring: [.eggs, .milk, .bread]; case .summer: [.fruit, .fish, .bread]; case .autumn: [.grain, .fruit, .bread]; case .winter: [.bread, .meat, .wool] }
        return all.compactMap(Thumbs.goods)
    }
    private func task(_ n: Int, _ f: Realm.Feast) -> some View {
        let t = f.tasks[n], isDone = f.done[n] >= f.goals[n], isClaimed = f.claimed[n], gift = f.gifts[n], have = t.deed == .stone ? model.realm.stone : model.realm.honey
        return VStack(alignment: .leading, spacing: 8) {
            Text(t.title).font(Craft.font(14)).inked().fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HStack(spacing: 8) { WorkBar(part: Double(f.done[n]) / Double(max(1, f.goals[n])), name: t.title); Text("\(f.done[n]) / \(f.goals[n])").font(Craft.font(12.5)).monospacedDigit().foregroundStyle(Craft.paper).fixedSize() }
            Text("Gift: \(gift.text)").font(Craft.font(12, .bold)).foregroundStyle(Color(hex: 0xFFE2A0)).fixedSize(horizontal: false, vertical: true)
            if t.isBrought, !isDone { Button("Bring \(min(have, f.goals[n] - f.done[n]))") { model.bring(toFeast: n) }.buttonStyle(GameButton(size: 13)).disabled(have == 0 || model.realm.raid != nil) } else {
                Button(isClaimed ? "Collected" : "Collect") { model.claimFeast(n) }.buttonStyle(GameButton(rank: isDone && !isClaimed ? .primary : .secondary, size: 13)).disabled(!isDone || isClaimed)
            }
        }
        .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).hollow().accessibilityElement(children: .contain)
    }
}

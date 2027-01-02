import KeepCore
import NovrinUI
import SwiftUI

/// A weekly gathering with rewards for playing at your own pace.
struct FestivalPage: View {
    let model: AppModel
    private static let tokens = [Token.raids, .star, .defence]

    var body: some View {
        if let festival = model.realm.festival {
            GamePage(title: "Festival", note: "Weekly clan challenges and gifts.") {
                SteadyScroll(margin: 14) { width in
                    VStack(spacing: 12) {
                        FeastBoard(model: model)
                        banner(festival)
                        ForEach(Realm.Festival.goals.indices, id: \.self) { objective($0, festival) }
                    }
                    .padding(.top, 2).frame(width: min(900, width))
                }
            }
        } else {
            GamePage(title: "Festival", note: "The next gathering is being prepared.") { Coin(token: .festival).frame(width: 190, height: 190).accessibilityHidden(true).frame(maxHeight: .infinity) }
        }
    }

    /// The fair at dusk: its name below a garland of pennants.
    private func banner(_ f: Realm.Festival) -> some View {
        HStack(spacing: 20) {
            Coin(token: .festival).frame(width: 96, height: 96).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("CLAN GATHERING").font(Craft.font(11)).tracking(2).foregroundStyle(Color(hex: 0xFFE2A0))
                Text(f.name).font(Craft.font(30)).inked(1.4).accessibilityAddTraits(.isHeader)
                Text("A fresh set of goals arrives every Monday (UTC).").font(Craft.font(13, .semibold)).foregroundStyle(Craft.paper)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24).padding(.top, 30).frame(height: 158)
        .background { ZStack { LinearGradient(colors: [Color(hex: 0x0A4A4A), Color(hex: 0x14584F), Color(hex: 0x7A3A1C)], startPoint: .leading, endPoint: .trailing); Garland() }.accessibilityHidden(true) }
        .clipShape(.rect(cornerRadius: 13, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Craft.ink, lineWidth: 4); RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Craft.gold, lineWidth: 2) }
    }

    private func objective(_ i: Int, _ f: Realm.Festival) -> some View {
        let progress = model.realm.festivalProgress(i), goal = Realm.Festival.goals[i]
        let isClaimed = f.claimed.contains(i), isReady = !isClaimed && progress >= goal, gift = Realm.Festival.rewards[i]
        return HStack(spacing: 16) {
            Coin(token: Self.tokens[i]).frame(width: 64, height: 64).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 7) {
                Text(Realm.Festival.titles[i]).font(Craft.font(17)).inked()
                HStack(spacing: 10) {
                    WorkBar(part: Double(progress) / Double(goal), name: Realm.Festival.titles[i])
                    Text("\(progress) / \(goal)").font(Craft.font(14)).monospacedDigit().foregroundStyle(Craft.paper).fixedSize()
                }
                .frame(maxWidth: 380)
            }
            Spacer(minLength: 0)
            GoodsLine(stone: gift.stone, honey: gift.honey, size: 15)
            Button { model.claimFestival(i) } label: { Text(isClaimed ? "Collected" : "Collect").frame(width: 78) }
                .buttonStyle(GameButton(rank: isReady ? .primary : .secondary, size: 14)).disabled(!isReady)
        }
        .padding(.horizontal, 16).padding(.vertical, 13).hollow().accessibilityElement(children: .contain)
    }
}
/// Pennants in teal, clay and honey on two cords.
private struct Garland: View {
    var body: some View {
        Canvas { c, s in
            for (n, far) in [true, false].enumerated() {
                let most = max(1, Int(s.width / (far ? 150 : 210))), span = s.width / Double(most), top = far ? -4.0 : 4, sag = far ? 30.0 : 26
                for k in 0..<most {
                    let x = Double(k) * span
                    c.stroke(Path { p in p.move(to: CGPoint(x: x, y: top)); p.addQuadCurve(to: CGPoint(x: x + span, y: top), control: CGPoint(x: x + span / 2, y: top + sag)) }, with: .color(far ? .black.opacity(0.35) : Craft.ink), lineWidth: 2.5)
                    for j in 0..<5 {
                        let u = (Double(j) + 0.5) / 5, at = CGPoint(x: x + u * span, y: top + 2 * u * (1 - u) * sag), w = far ? 8.0 : 12, h = far ? 15.0 : 24
                        let flag = Path { p in p.addLines([CGPoint(x: at.x - w, y: at.y), CGPoint(x: at.x + w, y: at.y), CGPoint(x: at.x, y: at.y + h)]); p.closeSubpath() }
                        let t = [Craft.Stuff.teal, .clay, .honey][(j + k * 5 + n) % 3].tones
                        if far { c.fill(flag, with: .color(Color(hex: t.1, opacity: 0.35))) } else {
                            c.stroke(flag, with: .color(Craft.ink), style: StrokeStyle(lineWidth: 3.5, lineJoin: .round))
                            c.fill(flag, with: .linearGradient(Gradient(colors: [Color(hex: t.0), Color(hex: t.1)]), startPoint: at, endPoint: CGPoint(x: at.x, y: at.y + h)))
                        }
                    }
                }
            }
        }
    }
}

import KeepCore
import NovrinUI
import SwiftUI

/// A weekly gathering with rewards for playing at your own pace.
struct FestivalPage: View {
    let model: AppModel
    private let icons = ["map.fill", "star.fill", "shield.lefthalf.filled"]

    var body: some View {
        if let festival = model.realm.festival {
            VStack(spacing: 18) {
                PageHead("Festival", note: "Weekly clan challenges and gifts.")
                SteadyScroll { width in
                    VStack(spacing: 14) {
                        banner(festival)
                        ForEach(Realm.Festival.goals.indices, id: \.self) { i in
                            objective(i, festival)
                        }
                    }.frame(width: min(760, width))
                }
            }.padding(.top, 6)
        } else {
            PageHead("Festival", note: "The next gathering is being prepared.")
        }
    }

    private func banner(_ f: Realm.Festival) -> some View {
        ZStack(alignment: .leading) {
            LinearGradient(colors: [Color(hex: 0x173B48), Color(hex: 0x376E68), Color(hex: 0xB87936)],
                           startPoint: .leading, endPoint: .trailing)
            GeometryReader { g in
                Canvas { c, size in
                    for i in 0..<22 {
                        let x = size.width * (0.51 + Double((i * 37) % 49) / 100)
                        let y = 12 + Double((i * 23) % 79)
                        let r = 2.0 + Double(i % 3)
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: y-r))
                        p.addLine(to: CGPoint(x: x+r, y: y))
                        p.addLine(to: CGPoint(x: x, y: y+r))
                        p.addLine(to: CGPoint(x: x-r, y: y))
                        p.closeSubpath()
                        c.fill(p, with: .color(.yellow.opacity(0.55)))
                    }
                }.frame(width: g.size.width, height: g.size.height)
            }.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text("CLAN GATHERING").font(.system(size: 11, weight: .bold)).tracking(2)
                Text(f.name).font(.system(size: 30, weight: .semibold, design: .rounded))
                Text("A fresh set of goals arrives every Monday (UTC).")
                    .font(.system(size: 13)).foregroundStyle(.white.opacity(0.8))
            }.padding(22).foregroundStyle(.white)
        }.frame(height: 126).clipShape(.rect(cornerRadius: 18))
    }

    private func objective(_ i: Int, _ f: Realm.Festival) -> some View {
        let progress = model.realm.festivalProgress(i), goal = Realm.Festival.goals[i]
        let claimed = f.claimed.contains(i), gift = Realm.Festival.rewards[i]
        return HStack(spacing: 14) {
            Image(systemName: icons[i]).font(.system(size: 21, weight: .semibold))
                .foregroundStyle(Color(hex: 0xF4C16B)).frame(width: 44, height: 44)
                .background(.white.opacity(0.1), in: .circle).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(Realm.Festival.titles[i]).font(.system(size: 16, weight: .semibold))
                ProgressView(value: Double(progress), total: Double(goal)).tint(Color(hex: 0xF4C16B))
                Text("\(progress) / \(goal)").font(.system(size: 12)).monospacedDigit().foregroundStyle(Tone.secondary)
            }
            Spacer()
            Goods(stone: gift.stone, honey: gift.honey)
            Button(claimed ? "Collected" : "Collect") { model.claimFestival(i) }
                .buttonStyle(.chip).disabled(claimed || progress < goal)
        }
        .padding(14).background(.white.opacity(0.08), in: .rect(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Tone.edge))
    }
}

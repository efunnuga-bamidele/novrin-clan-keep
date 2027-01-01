import KeepCore
import NovrinUI
import SwiftUI

/// Battles that can be seen again.
struct BattlesPage: View {
    let model: AppModel
    var body: some View {
        let all = model.chronicle.entries
        GamePage(title: "Battles", note: all.isEmpty ? nil : "Your last battles, the newest first.") {
            if all.isEmpty { nothing } else { SteadyScroll(margin: 14) { width in VStack(spacing: 9) { ForEach(Array(all.enumerated()), id: \.offset) { _, e in row(e) } }.padding(.top, 2).frame(width: width) } }
        }
    }
    private var nothing: some View {
        HStack(spacing: 44) {
            Coin(token: .battles).frame(width: 190, height: 190).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 16) {
                Text("Every raid is kept, to be seen again.").font(Craft.font(20)).inked().fixedSize(horizontal: false, vertical: true)
                ForEach(["Your last twenty battles", "At one, two or four times the speed", "Raiders at home, too"], id: \.self) { t in
                    HStack(spacing: 11) { TokenArt(token: .star).frame(width: 24, height: 24).accessibilityHidden(true); Text(t).font(Craft.font(15, .semibold)).foregroundStyle(Craft.paper) }
                }
                Button("To the raids") { model.page = .raids }.buttonStyle(GameButton(rank: .primary, size: 16)).padding(.top, 6)
            }
        }
        .padding(34).hollow(20).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    private func row(_ e: Chronicle.Entry) -> some View {
        let isHome = e.target == .home, land = AppModel.land(e.target)
        return HStack(spacing: 16) {
            Thumb(image: Thumbs.village(e.replay.setup.base, land, isLight: model.isLight, key: "battle \(e.id) \(e.date)", width: 260)).frame(width: 118, height: 68).clipShape(.rect(cornerRadius: 8)).padding(4).padding(.bottom, 3).background(Carved(stuff: .timber, corner: 11, lip: 3, isGilded: true))
            VStack(alignment: .leading, spacing: 4) {
                Text(AppModel.title(e.target)).font(Craft.font(17)).inked()
                Text("\(Date(timeIntervalSince1970: e.date).formatted(date: .abbreviated, time: .shortened)) · \(e.replay.setup.army.count) troops").font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.faded)
            }
            Spacer()
            if isHome { HStack(spacing: 6) { TokenArt(token: .defence).frame(width: 24, height: 24).accessibilityHidden(true); Text(e.outcome.keep ? "The Keep fell" : "Held").font(Craft.font(14)) } } else { Stars(count: e.outcome.stars, size: 19) }
            ShareBar(share: e.outcome.share).frame(width: 84)
            Button("Watch") { model.watch(e) }.buttonStyle(GameButton()).disabled(!e.replay.isCurrent).accessibilityLabel("Watch \(AppModel.title(e.target))").help(e.replay.isCurrent ? "See it again" : "Fought by older rules")
        }
        .padding(.leading, 9).padding(.trailing, 14).padding(.vertical, 8).hollow()
        .accessibilityElement(children: .contain)
    }
}

/// Four small battles, and everything there is to know about buildings and troops.
struct LearnPage: View {
    let model: AppModel
    var body: some View {
        VStack(spacing: 18) {
            PageHead("How to Play", note: "Four short battles show everything. They cost nothing.")
            SteadyScroll { width in
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        ForEach(Lesson.all) { l in
                            Button { model.startLesson(l.id) } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    Thumb(image: Thumbs.village(l.setup.base, .shore, isLight: model.isLight, key: "lesson \(l.id)", width: 420)).clipShape(.rect(cornerRadius: 10))
                                    Text("\(l.id). \(l.title)").font(.system(size: 14, weight: .semibold)).multilineTextAlignment(.leading).frame(height: 36, alignment: .topLeading)
                                }
                                .padding(10).frame(maxWidth: .infinity).background(.white.opacity(0.1), in: .rect(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Tone.edge)).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).accessibilityLabel("Lesson \(l.id): \(l.title)")
                        }
                    }
                    HStack(alignment: .top, spacing: 16) {
                        Card("Rules of a battle") { ForEach(["Troops land on the grass outside the white line.", "They choose their target themselves: the nearest building, or what they like best.", "Walkers go round walls when the way round is short. Otherwise they break through.", "A star each for the Keep, for all defences and for everything. One star is a win.", "It lasts at most two and a half minutes. Whoever still stands comes home.", "Leave in the middle, and the raid waits for you."], id: \.self) { line($0) } }
                        Card("Your village") { ForEach(["Quarries bring stone, hives bring honey, also while the app is closed, for up to eight hours.", "Raids bring more. What finds no room in your stores is left there.", "Two crews raise buildings. In Settings, waiting can be switched off.", "Moving costs nothing. “Plan” lets you try a whole layout first.", "Raiders come only while you play, and only from Keep level 2.", "Nothing is ever lost because you were away."], id: \.self) { line($0) } }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Card("Troops") { ForEach(Troop.allCases, id: \.self) { t in fact(Thumbs.troop(t), t.name, "Goes for: \(t.goesFor). \(t.strong)", "Weak: \(t.weak)") } }
                    Card("Helps") { ForEach(Help.allCases, id: \.self) { h in fact(Thumbs.help(h), h.name, h.about, nil) } }
                    Card("Defences") { ForEach([Kind.nest, .thrower, .bramble, .sunglass, .kite, .wall], id: \.self) { k in fact(Thumbs.building(k, 3), k.name, k.about, nil) } }
                    Card("Keys") { ForEach([("Arrows, Return", "Move a place over the field; choose, put or land there"), ("Tab", "The next building"), ("1 to 9, 0, -", "Choose a troop, in the order of the bar"), ("D, F, G", "Choose Balm, Ward, Roots"), ("Space, X, H", "Pause and go on; speed; call home"), ("B, T, S, L", "Build, troops, Smithy, plan. In a list: arrows, Return, Delete"), ("R, M", "Raise or move the chosen building"), ("E", "Follow the Elder’s advice"), ("+, _", "Larger, smaller. Two fingers move the field, a pinch makes it larger"), ("Esc", "Put away, close, leave")], id: \.0) { k in HStack(alignment: .top) { Text(k.0).font(.system(size: 13, weight: .semibold)).frame(width: 150, alignment: .leading); Text(k.1).font(.system(size: 13)).foregroundStyle(Tone.secondary) }.accessibilityElement(children: .combine) } }
                }
                .frame(width: min(960, width))
            }
        }
        .padding(.top, 6)
    }
    private func line(_ t: String) -> some View { HStack(alignment: .firstTextBaseline, spacing: 9) { Circle().fill(.white.opacity(0.7)).frame(width: 5, height: 5).accessibilityHidden(true); Text(t).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true) } }
    private func fact(_ i: CGImage, _ name: String, _ a: String, _ b: String?) -> some View {
        HStack(spacing: 14) {
            Thumb(image: i).frame(width: 52, height: 46)
            VStack(alignment: .leading, spacing: 2) { Text(name).font(.system(size: 14, weight: .semibold)); Text(a).font(.system(size: 12)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true); if let b { Text(b).font(.system(size: 12)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true) } }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

struct SettingsPage: View {
    @Bindable var model: AppModel
    var body: some View {
        VStack(spacing: 18) {
            PageHead("Settings")
            SteadyScroll { width in
                VStack(spacing: 16) {
                    Card("Game") {
                        SettingRow("Building takes time", note: "Some seconds, two and a half minutes at most. Off: everything is ready at once.") { toggle($model.settings.hasTimes, "Building takes time") }
                        SettingRow("Raiders come by themselves", note: "Now and then, only while you play. You may always send them away.") { toggle($model.settings.hasRaiders, "Raiders come by themselves") }
                        SettingRow("The Elder’s advice", note: "One sensible next step, below the village.") { toggle($model.settings.showsElder, "The Elder’s advice") }
                        SettingRow("Show how far defences reach", note: "During the whole battle, not only before it.") { toggle($model.settings.showsReach, "Show how far defences reach") }
                    }
                    Card("Light") {
                        SettingRow("Day or evening", note: "In the evening the windows are lit.") {
                            Picker("Light", selection: $model.settings.light) { Text("As the Mac").tag(Settings.Light.system); Text("Day").tag(Settings.Light.light); Text("Evening").tag(Settings.Light.dark) }.pickerStyle(.segmented).labelsHidden().frame(width: 280)
                        }
                    }
                    Card("Sound") {
                        SettingRow("Sounds") { toggle($model.settings.hasSound, "Sounds") }
                        SettingRow("Volume") { Slider(value: $model.settings.volume, in: 0...1) { if !$0 { model.sound(.build) } }.frame(width: 200).disabled(!model.settings.hasSound).accessibilityLabel("Volume") }
                    }
                }
                .frame(width: min(760, width))
            }
        }
        .padding(.top, 6)
    }
    private func toggle(_ b: Binding<Bool>, _ name: String) -> some View { Toggle(name, isOn: b).toggleStyle(.switch).labelsHidden() }
}

import KeepCore
import NovrinUI
import SwiftUI

/// Battles that can be seen again.
struct BattlesPage: View {
    let model: AppModel
    var body: some View {
        let all = model.chronicle.entries
        GamePage(title: "Battles", note: all.isEmpty ? nil : "Your last battles, the newest first.") {
            if all.isEmpty { nothing } else { SteadyScroll(margin: 14) { width in LazyVStack(spacing: 9) { ForEach(Array(all.enumerated()), id: \.offset) { _, e in row(e) } }.padding(.top, 2).frame(width: width) } }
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
            Thumb(image: Thumbs.village(e.replay.setup.base, land, isLight: model.isLight, width: 236)).frame(width: 118, height: 68).clipShape(.rect(cornerRadius: 8)).padding(4).padding(.bottom, 3).background(Carved(stuff: .timber, corner: 11, lip: 3, isGilded: true))
            VStack(alignment: .leading, spacing: 4) {
                Text(AppModel.title(e.target, e.replay)).font(Craft.font(17)).inked()
                Text("\(Date(timeIntervalSince1970: e.date).formatted(date: .abbreviated, time: .shortened)) · \(e.replay.setup.beasts.map { WildWords.who($0) } ?? "\(e.replay.setup.army.count) troops")").font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.faded)
            }
            Spacer()
            if isHome { HStack(spacing: 6) { TokenArt(token: .defence).frame(width: 24, height: 24).accessibilityHidden(true); Text(e.outcome.keep ? "The Keep fell" : "Held").font(Craft.font(14)) } } else { Stars(count: e.outcome.stars, size: 19) }
            ShareBar(share: e.outcome.share).frame(width: 84)
            Button("Watch") { model.watch(e) }.buttonStyle(GameButton()).disabled(!e.replay.isCurrent).accessibilityLabel("Watch \(AppModel.title(e.target, e.replay))").help(e.replay.isCurrent ? "See it again" : "Fought by older rules")
        }
        .padding(.leading, 9).padding(.trailing, 14).padding(.vertical, 8).hollow()
        .accessibilityElement(children: .contain)
    }
}

/// Four small battles, and everything there is to know about buildings and troops.
struct LearnPage: View {
    let model: AppModel
    private static let rules = ["Troops land on the grass outside the white line.", "They choose their target themselves: the nearest building, or what they like best.", "Walkers go round walls when the way round is short. Otherwise they break through.", "A star each for the Keep, for all defences and for everything. One star is a win.", "It lasts at most two and a half minutes. Whoever still stands comes home.", "Leave in the middle, and the raid waits for you."]
    private static let village = ["Quarries bring stone, hives bring honey, also while the app is closed, for up to eight hours.", "Raids bring more. What finds no room in your stores is left there.", "Two crews raise buildings. In Settings, waiting can be switched off.", "Build as many of a kind as you can pay for. Beyond what your Keep provides for, each one costs more.", "The Keep, walls, troops and most buildings go up to level 20. They look grander from 9, 13 and 17.", "Selling brings back half the plain price, a wall all of it. “Land” buys more room, up to twelve strips.", "Moving costs nothing. “Plan” lets you try a whole layout first.", "Raiders come only while you play, and only from Keep level 2.", "Roads by themselves, under Build, Water and roads, joins every building by roads. You see the plan and its price first.", "Carts, cars and lorries drive only on roads. Leave a gap in the walls, so that a road can lead out.", "Your army, the Air Base and the Motor Pool go out to meet raiders as soon as they land, and go home when none are left. Nobody is lost by it. Raiders come stronger against a strong guard, but it always helps. The switch is in Build, Defences. Roads make cars quicker.", "Nothing is ever lost because you were away."]
    private static let life = ["Houses bring people. People do the work, eat and like it pleasant: food of many kinds, water, parks, a school and a hospital.", "Glad people work faster, and so do power, tools and schooling. Nobody starves and nobody leaves.", "Materials go from one place to the next: clay to bricks, iron and coal to steel, wool to cloth.", "With enough people and the right buildings your fortress becomes a village, a town, a city and a country. Each age brings coins and room for one more law.", "V shows life in your village: what is missing, and your laws."]
    private static let trade = ["Draw water, roads and rails with the mouse: Build, Water and roads. Over water a road becomes a bridge.", "A Depot, a Harbour and a Station need their way to the edge of the land. An Airfield needs none.", "At the Market you sell and buy for coins. The more at once, the worse the price.", "Send carts, boats, trains or aircraft to villages you have beaten: they pay well for what they lack.", "On the Country page you found six more places. Joined to your village, they send what they make."]
    private static let keys = [("Arrows, Return", "Move a place over the field; choose, put or land there"), ("Tab", "The next building"), ("1 to 9, 0, -", "Choose a troop, in the order of the bar"), ("D, F, G", "Choose Balm, Ward, Roots"), ("Space, X, H", "Pause and go on; speed; call home"), ("B, T, S, V, L", "Build, troops, Smithy, village life, plan. In a list: arrows, Return, Delete"), ("R, M, Delete", "Raise, move or sell the chosen building"), ("N", "More land"), ("E", "Follow the Elder’s advice"), ("+, _", "Larger, smaller. Two fingers move the field, a pinch makes it larger"), (", and .", "Turn the view, to see what stands behind. Two fingers turn it too"), ("Esc", "Put away, close, leave")]
    var body: some View {
        GamePage(title: "How to Play", note: "Four short battles show everything. They cost nothing.") {
            SteadyScroll(margin: 14) { width in
                VStack(spacing: 12) {
                    HStack(spacing: 12) { ForEach(Lesson.all) { lesson($0) } }
                    HStack(alignment: .top, spacing: 12) {
                        Niche(title: "Rules of a battle") { ForEach(Self.rules, id: \.self) { line($0) } }
                        Niche(title: "Your village") { ForEach(Self.village, id: \.self) { line($0) } }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .top, spacing: 12) {
                        Niche(title: "People and materials") { ForEach(Self.life, id: \.self) { line($0) } }
                        Niche(title: "Ways, trade and country") { ForEach(Self.trade, id: \.self) { line($0) } }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Niche(title: "Troops") { pairs(Troop.allCases) { t in fact(Thumbs.troop(t), .of(t), t.name, "Goes for: \(t.goesFor). \(t.strong)", "Weak: \(t.weak)", zoom: 1.4) } }
                    Niche(title: "Wild beasts") {
                        ForEach(WildWords.rules, id: \.self) { line($0) }
                        pairs(Troop.beasts.filter(Art.beasts.contains)) { t in fact(Thumbs.troop(t), .of(t), t.name, "Goes for: \(t.goesFor). \(t.strong)", "Weak: \(t.weak)", zoom: 1.4) }
                    }
                    HStack(alignment: .top, spacing: 12) {
                        Niche(title: "Heroes") { ForEach(LearnWords.heroes, id: \.self) { line($0) } }
                        Niche(title: "The Beast Yard") { ForEach(LearnWords.yard, id: \.self) { line($0) } }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .top, spacing: 12) {
                        Niche(title: "Seasons and weather") { ForEach(LearnWords.seasons, id: \.self) { line($0) } }
                        Niche(title: "Feasts and tales") { ForEach(LearnWords.tales, id: \.self) { line($0) } }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Niche(title: "Helps") { pairs(Help.allCases) { h in fact(Thumbs.help(h), .honey, h.name, h.about, nil) } }
                    Niche(title: "Defences") { pairs(Kind.allCases.filter(\.isDefence) + [.wall, .fence, .mine].filter { !$0.isDefence }) { k in fact(Thumbs.building(k, 3), .of(k), k.name, k.about, nil) } }
                    Niche(title: "Keys") { ForEach(Self.keys, id: \.0) { key($0.0, $0.1) } }
                }
                .padding(.top, 2).frame(width: min(1120, width))
            }
        }
    }
    private func lesson(_ l: Lesson) -> some View {
        Button { model.startLesson(l.id) } label: {
            VStack(spacing: 0) {
                Thumb(image: Thumbs.village(l.setup.base, .shore, isLight: model.isLight, width: 420))
                HStack(spacing: 8) {
                    Text("\(l.id)").font(Craft.font(15)).foregroundStyle(Craft.ink).frame(width: 26, height: 26).background(Craft.gold, in: .circle)
                    Text(l.title).font(Craft.font(13.5)).foregroundStyle(.white).multilineTextAlignment(.leading).lineLimit(2).minimumScaleFactor(0.85).frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 9).frame(height: 46).background(Color(hex: 0x2E1A0E))
            }
            .clipShape(.rect(cornerRadius: 10, style: .continuous)).padding(4.5).padding(.bottom, 4).background(Carved(stuff: .timber, isGilded: true))
        }
        .buttonStyle(CardStyle()).accessibilityLabel("Lesson \(l.id): \(l.title)")
    }
    /// Two beside each other, read from left to right.
    private func pairs<T, V: View>(_ all: [T], @ViewBuilder _ one: @escaping (T) -> V) -> some View {
        ForEach(Array(stride(from: 0, to: all.count, by: 2)), id: \.self) { n in
            HStack(alignment: .top, spacing: 18) { one(all[n]); if n + 1 < all.count { one(all[n + 1]) } else { Color.clear.frame(height: 1) } }
        }
    }
    private func line(_ t: String) -> some View {
        HStack(alignment: .top, spacing: 9) { TokenArt(token: .star).frame(width: 16, height: 16).accessibilityHidden(true); Text(t).font(Craft.font(13, .semibold)).foregroundStyle(Craft.paper).fixedSize(horizontal: false, vertical: true) }
    }
    private func fact(_ i: Wish, _ stuff: Craft.Stuff, _ name: String, _ a: String, _ b: String?, zoom: Double = 1) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack { Carved(stuff: stuff, corner: 12, lip: 3); Thumb(image: i).scaleEffect(zoom).padding(6).padding(.bottom, 3) }.frame(width: 66, height: 62)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(Craft.font(14.5)).foregroundStyle(.white)
                ForEach([a, b].compactMap(\.self), id: \.self) { Text($0).font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded).fixedSize(horizontal: false, vertical: true) }
            }
            .padding(.top, 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
    /// The words on a key cap, then what it does.
    private func key(_ k: String, _ what: String) -> some View {
        HStack(spacing: 14) {
            Text(k).font(Craft.font(12)).foregroundStyle(Craft.umber).padding(.horizontal, 10).padding(.bottom, 3).frame(height: 28).background(Carved(stuff: .stone, corner: 8, lip: 3)).fixedSize().frame(width: 150, alignment: .leading)
            Text(what).font(Craft.font(13, .semibold)).foregroundStyle(Craft.paper).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

struct SettingsPage: View {
    @Bindable var model: AppModel
    var body: some View {
        GamePage(title: "Settings") {
            SteadyScroll(margin: 14) { width in
                VStack(spacing: 12) {
                    Niche(title: "Game") {
                        SettingRow("Building takes time", note: "Some seconds, two and a half minutes at most. Off: everything is ready at once.") { toggle($model.settings.hasTimes, "Building takes time") }
                        SettingRow("Raiders come by themselves", note: "Now and then, only while you play. You may always send them away.") { toggle($model.settings.hasRaiders, "Raiders come by themselves") }
                        SettingRow("Wild beasts", note: "From Keep 3 on they come out of the woods now and then. You may always send them away.") { toggle($model.doBeastsCome, "Wild beasts") }
                        SettingRow("The Elder’s advice", note: "One sensible next step, below the village.") { toggle($model.settings.showsElder, "The Elder’s advice") }
                        SettingRow("Life in the streets", note: "People, animals and carts go about. Off: the village stands still and the Mac rests.") { toggle($model.settings.hasLife, "Life in the streets") }
                        SettingRow("Show how far defences reach", note: "During the whole battle, not only before it.") { toggle($model.settings.showsReach, "Show how far defences reach") }
                    }
                    Niche(title: "Light") {
                        SettingRow("Time of day", note: "By itself, a day goes by in 24 minutes of play.") {
                            Picker("Light", selection: $model.settings.light) { Text("By itself").tag(Settings.Light.cycle); Text("As the Mac").tag(Settings.Light.system); Text("Always morning").tag(Settings.Light.morning); Text("Always noon").tag(Settings.Light.light); Text("Always evening").tag(Settings.Light.dark); Text("Always night").tag(Settings.Light.night) }.pickerStyle(.menu).labelsHidden().frame(width: 280)
                        }
                    }
                    Niche(title: "Sound") {
                        SettingRow("Sounds") { toggle($model.settings.hasSound, "Sounds") }
                        SettingRow("Volume") { Slider(value: $model.settings.volume, in: 0...1) { if !$0 { model.sound(.build) } }.frame(width: 200).disabled(!model.settings.hasSound).accessibilityLabel("Volume") }
                    }
                }
                .padding(.top, 2).frame(width: min(820, width))
            }
        }
        .tint(Color(hex: 0x2FB9AA))
    }
    private func toggle(_ b: Binding<Bool>, _ name: String) -> some View { Toggle(name, isOn: b).toggleStyle(.switch).labelsHidden() }
}

import KeepCore
import NovrinUI
import SwiftUI

struct FightPage: View {
    @Bindable var model: AppModel
    let fight: Fight
    @Environment(\.accessibilityReduceMotion) private var calm
    private var isReplay: Bool { if case .replay = fight.kind { true } else { false } }
    private var lesson: Lesson? { if case .lesson(let n) = fight.kind { Lesson.all.first { $0.id == n } } else { nil } }

    var body: some View {
        VStack(spacing: 10) {
            bar
            ZStack {
                FieldHolder(field: model.field)
                if fight.isPaused, !fight.isDone, model.question == nil { paused }
                if model.question == .callHome { callHome }
                if fight.isDone { EndCard(model: model, fight: fight).transition(.opacity) }
            }
            .clipShape(.rect(cornerRadius: 18, style: .continuous))
            .overlay(alignment: .bottomLeading) { ZoomButtons(field: model.field).padding(12) }
            .overlay(alignment: .topLeading) { info.padding(12) }
            .overlay(alignment: .bottom) { Notice(model: model).padding(12) }
            if isReplay { timeline } else if fight.isLive { BattleBar(model: model, fight: fight) }
        }
        .padding(EdgeInsets(top: 0, leading: 6, bottom: 14, trailing: 16))
        .animation(calm ? nil : .easeOut(duration: 0.3), value: fight.isDone)
    }
    private var bar: some View {
        let s = fight.status, isHurry = s.seconds <= 20, isLeaving = isReplay || !fight.isBegun
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(fight.title).font(Craft.font(17)).inked().lineLimit(1).minimumScaleFactor(0.8)
                Text(fight.isBegun ? Self.word(fight.kind) : "Look round. The time begins with the first troop.").font(Craft.font(11, .semibold)).foregroundStyle(Craft.faded).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(-1)
            Spacer(minLength: 0)
            HStack(spacing: 5) { mark("house.fill", s.outcome.keep, "The Keep"); mark("shield.fill", s.outcome.defences, "All defences"); mark("square.grid.2x2.fill", s.outcome.all, "Everything") }
            ShareBar(share: s.outcome.share).frame(width: 84)
            HStack(spacing: 4) { TokenArt(token: .time).frame(width: 22, height: 22); Text(Self.time(s.seconds)).font(Craft.font(17)).monospacedDigit().foregroundStyle(isHurry ? Tone.warning : .white) }
                .fixedSize().accessibilityElement(children: .ignore).accessibilityLabel("\(s.seconds) seconds left")
            SpeedSwitch(speed: Bindable(fight).speed).onChange(of: fight.speed) { if isReplay { model.settings.speed = fight.speed } }
            HStack(spacing: 7) {
                tool(fight.isPaused ? "Go on" : "Pause", fight.isPaused ? "play.fill" : "pause.fill", "Pause or go on (Space)", fight.isPaused ? .primary : .secondary) { model.pause() }.disabled(!model.canPause)
                tool(isLeaving ? "Leave" : fight.kind == .defence ? "Skip to the end" : "Call home", isLeaving ? "arrow.left" : fight.kind == .defence ? "forward.end.fill" : "flag.fill", fight.isBegun && fight.isLive ? "End the battle. Everybody still standing comes home" : "Back", isLeaving || fight.kind == .defence ? .secondary : .danger) { model.callHome() }.disabled(fight.isDone || model.question != nil)
            }
        }
        .padding(.leading, 16).padding(.trailing, 11).padding(.bottom, 4).frame(height: 56).background(Carved(stuff: .dark, corner: 16, isGilded: true))
    }
    private func tool(_ title: String, _ icon: String, _ help: String, _ rank: GameButton.Rank, _ work: @escaping () -> Void) -> some View {
        Button(action: work) { HStack(spacing: 5) { Image(systemName: icon).font(.system(size: 11, weight: .black)); Text(title) } }.buttonStyle(GameButton(rank: rank)).help(help).accessibilityLabel(title)
    }
    /// One of the three things a star is won for, on a small shield.
    private func mark(_ icon: String, _ isWon: Bool, _ name: String) -> some View {
        ZStack {
            ShieldShape().fill(Craft.ink)
            ShieldShape().fill(Craft.gold).padding(1.5).opacity(isWon ? 1 : 0.55)
            ShieldShape().fill(LinearGradient(colors: isWon ? [Color(hex: 0xFFE08A), Color(hex: 0xEF9F22)] : [Color(hex: 0x3B2213), Color(hex: 0x24130A)], startPoint: .top, endPoint: .bottom)).padding(3.5)
            Image(systemName: icon).font(.system(size: 12, weight: .heavy)).foregroundStyle(isWon ? Craft.ink : Craft.faded).offset(y: -1.5)
        }
        .frame(width: 32, height: 37)
        .overlay(alignment: .bottomTrailing) { if isWon { Image(systemName: "star.fill").font(.system(size: 12, weight: .black)).foregroundStyle(Color(hex: 0xFFE08A)).shadow(color: Craft.ink, radius: 0, x: 1, y: 1).shadow(color: Craft.ink, radius: 0, x: -1, y: -1).offset(x: 3, y: 1) } }
        .help("Star for: \(name)").accessibilityElement(children: .ignore).accessibilityLabel("\(name): \(isWon ? "star won" : "still standing")")
    }
    static func word(_ k: Fight.Kind) -> String { switch k { case .raid: "Raid"; case .practice: "Your troops against your village. It costs nothing."; case .defence: "Your village defends itself."; case .lesson: "Lesson"; case .replay: "Seen again" } }
    static func time(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }

    @ViewBuilder private var info: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let l = lesson, !fight.isDone {
                HStack(alignment: .top, spacing: 11) {
                    Image(systemName: "lightbulb.fill").font(.system(size: 17)).foregroundStyle(Tone.warning).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 8) { ForEach(l.words, id: \.self) { Text($0).font(Craft.font(13, .semibold)).fixedSize(horizontal: false, vertical: true) } }.frame(width: 272, alignment: .leading)
                }
                .board()
            } else if case .raid(let t) = fight.kind, !fight.isBegun { scouting(t) }
            if let h = model.hover, !fight.isDone { Text(h).font(Craft.font(12, .bold)).board(13).allowsHitTesting(false).accessibilityHidden(true) }
        }
    }
    /// What is known of a village before the first troop lands.
    private func scouting(_ t: Realm.Target) -> some View {
        let loot = Realm.loot(t), r = model.realm, spare = (r.stoneRoom - r.stone, r.honeyRoom - r.honey)
        let (level, about, word): (Int, String, String?) = switch t {
        case .village(let n): (Campaign.villages[n - 1].level, "Can be won with Keep level \(Campaign.villages[n - 1].level)", Campaign.villages[n - 1].word)
        case .endless(_, let s): (s, "Strength \(s)", nil)
        case .home: (r.level, "Keep level \(r.level)", nil)
        }
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 12) {
                LevelShield(level: level, tones: (0xC24A2C, 0x7A2414)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(fight.title).font(Craft.font(17)).inked().accessibilityAddTraits(.isHeader)
                    Text(about).font(Craft.font(12, .bold)).foregroundStyle(Color(hex: 0xFFE2A0))
                    if let word { Text(word).font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.paper).fixedSize(horizontal: false, vertical: true) }
                }
            }
            HStack(spacing: 10) { Text("To win here:").font(Craft.font(12.5, .bold)).foregroundStyle(Craft.faded); Spacer(minLength: 0); GoodsLine(stone: loot.stone, honey: loot.honey, size: 14) }
                .padding(.horizontal, 11).frame(height: 32).background(Craft.ink.opacity(0.6), in: .rect(cornerRadius: 10))
            if spare.0 < loot.stone || spare.1 < loot.honey { Text(max(spare.0, spare.1) <= 0 ? "Your stores are full, so loot finds no room. Stars still count." : "Your stores have room for \(max(0, spare.0).formatted()) stone and \(max(0, spare.1).formatted()) honey.").font(Craft.font(12, .semibold)).foregroundStyle(Tone.warning).fixedSize(horizontal: false, vertical: true) }
        }
        .frame(width: 296, alignment: .leading).board()
    }

    // MARK: Below

    private var timeline: some View {
        HStack(spacing: 12) {
            Text(Self.time(fight.status.step / Rules.second)).frame(width: 44)
            Slider(value: Binding { Double(min(fight.length, fight.status.step)) } set: { model.seek(Int($0)) }, in: 0...Double(fight.length)).tint(Color(hex: 0xEF9F22)).accessibilityLabel("Time in the battle")
            Text(Self.time(fight.length / Rules.second)).frame(width: 44)
        }
        .font(Craft.font(14)).monospacedDigit().foregroundStyle(.white)
        .padding(.horizontal, 12).padding(.bottom, 4).frame(height: 46).background(Carved(stuff: .dark, corner: 15, isGilded: true))
    }

    // MARK: Cards

    private var paused: some View {
        GamePanel(title: "Paused") { Button("Go on") { model.pause() }.buttonStyle(GameButton(rank: .primary, size: 16)).keyboardShortcut(.defaultAction).padding(.top, 14).padding(.bottom, 18) }
            .frame(width: 250).padding(16).accessibilityAddTraits(.isModal)
    }
    private var callHome: some View {
        GameDialog(title: "Call everybody home?", text: "The raid ends here. You keep the stars and the loot so far, and all troops that still stand or have not landed.", token: .troops) {
            Button("Go on fighting") { model.question = nil; model.pause() }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("End the raid") { model.callHome(isSure: true) }.buttonStyle(GameButton(rank: .danger, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
}

struct EndCard: View {
    let model: AppModel, fight: Fight
    private var o: Outcome { fight.battle.outcome }
    private var isHome: Bool { switch fight.kind { case .defence: true; case .replay(let e): e.target == .home; default: false } }
    private var isLost: Bool { isHome ? o.keep : !o.isWin }
    private var title: String { isHome ? (o.keep ? "The Keep has fallen" : "Your village held") : o.stars == 3 ? "Everything has fallen" : o.isWin ? "Won" : "Not this time" }

    var body: some View {
        GamePanel(title: title, stuff: isLost ? .brick : .sea) {
            VStack(spacing: 12) {
                if isHome {
                    HStack(spacing: 14) { if let f = BeastFaces(fight.battle.setup.beasts) { f } else { Coin(token: .defence).frame(width: 56, height: 56).accessibilityHidden(true) }; Text("The \(fight.battle.setup.beasts == nil ? "raiders" : "beasts") brought down \(o.share) percent.").font(Craft.font(15, .bold)) }
                } else {
                    BigStars(count: o.stars)
                    HStack(spacing: 8) { fact("Keep", o.keep); fact("All defences", o.defences); chip { Text("\(o.share) %").monospacedDigit() } }
                        .accessibilityElement(children: .ignore).accessibilityLabel("\(o.keep ? "Keep ✓" : "Keep –")   \(o.defences ? "All defences ✓" : "All defences –")   \(o.share) %")
                }
                if isHome, let words = GuardWords.after(fight.battle) { Text(words).font(Craft.font(13.5, .semibold)).foregroundStyle(Craft.paper).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true) }
                if fight.report != nil, let words = HeroWords.beaten(fight.battle, isHome: isHome, model.realm) { Text(words).font(Craft.font(13.5, .semibold)).foregroundStyle(Craft.paper).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true) }
                if let r = fight.report { report(r) }
                if case .lesson(let n) = fight.kind { Text(o.isWin ? Lesson.all[n - 1].done : "It did not work out. Read the words again and try another way.").font(Craft.font(14, .semibold)).foregroundStyle(Craft.paper).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true) }
                buttons.padding(.top, 3)
            }
            .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 16)
        }
        .frame(maxWidth: 460).padding(12).accessibilityAddTraits(.isModal)
    }
    private func fact(_ name: String, _ isDown: Bool) -> some View {
        chip { Text(name); Image(systemName: isDown ? "checkmark" : "minus").font(.system(size: 11, weight: .black)).foregroundStyle(isDown ? Tone.warning : Craft.faded) }
    }
    private func chip(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: 5, content: content).font(Craft.font(12.5, .bold)).foregroundStyle(.white).padding(.horizontal, 11).frame(height: 25).background(Craft.ink, in: .capsule).overlay(Capsule().strokeBorder(Craft.gold, lineWidth: 1).opacity(0.7))
    }
    @ViewBuilder private func report(_ r: Realm.Report) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            if r.isDefence {
                if !r.lost.isEmpty { row(r.spoils == nil ? "They took" : "They ate") { GoodsLine(stone: r.lost.stone, honey: r.lost.honey, size: 14) } }
                if !r.gift.isEmpty { row("The clan gives you") { GoodsLine(stone: r.gift.stone, honey: r.gift.honey, size: 14) } }
                if let s = r.spoils, s.coins > 0 {
                    row("Left behind") { Text("\(s.hides) \(s.hides == 1 ? "hide" : "hides"), \(s.horns) \(s.horns == 1 ? "horn" : "horns")").font(Craft.font(14)).monospacedDigit() }
                    row("Coins for them") { Text(s.coins.formatted()).font(Craft.font(14)).monospacedDigit() }
                }
                Text("All buildings stand again.").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded)
            } else {
                row("Loot") { GoodsLine(stone: r.won.stone, honey: r.won.honey, size: 14) }
                if !r.left.isEmpty { row("No room for") { GoodsLine(stone: r.left.stone, honey: r.left.honey, size: 14) } }
                if r.newStars > 0 { row(r.newStars == 1 ? "Gift for a new star" : "Gift for \(r.newStars) new stars") { GoodsLine(stone: r.gift.stone, honey: r.gift.honey, size: 14) } }
                row("Troops back home") { Text("\(r.home.count) of \(fight.battle.setup.army.count)").font(Craft.font(14)).monospacedDigit() }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11).frame(width: 350).background(Craft.ink.opacity(0.6), in: .rect(cornerRadius: 12))
    }
    private func row(_ t: String, @ViewBuilder _ v: () -> some View) -> some View { HStack { Text(t).font(Craft.font(13, .semibold)).foregroundStyle(Craft.paper); Spacer(); v() } }
    @ViewBuilder private var buttons: some View {
        HStack(spacing: 10) {
            switch fight.kind {
            case .lesson(let n):
                Button("Again") { model.tryAgain() }.buttonStyle(GameButton(size: 14))
                if n < Lesson.all.count { Button("Next lesson") { model.startLesson(n + 1) }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(o.isWin ? .defaultAction : nil) } else { Button("To your village") { model.close(); model.page = .village }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction) }
            case .replay:
                Button("Watch again") { model.watchAgain() }.buttonStyle(GameButton(size: 14)); Button("Back") { model.close() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
            case .practice:
                Button("Again") { model.tryAgain() }.buttonStyle(GameButton(size: 14)); Button("Back to the village") { model.close() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
            case .defence:
                Button("Watch it again") { model.watchAgain() }.buttonStyle(GameButton(size: 14)); Button("Back to the village") { model.close() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
            case .raid:
                Button("Watch it again") { model.watchAgain() }.buttonStyle(GameButton(size: 14)); Button("Other raids") { model.close() }.buttonStyle(GameButton(size: 14)); Button("To your village") { model.close(); model.page = .village; model.panel = .army }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
            }
        }
    }
}
/// Three stars, the middle one higher. Those not won are hollows in the wood.
struct BigStars: View {
    let count: Int
    var body: some View {
        HStack(spacing: 2) { ForEach(0..<3, id: \.self) { n in star(n < count, n == 1 ? 50 : 40).rotationEffect(.degrees(Double(n - 1) * 10)).offset(y: n == 1 ? -3 : 4) } }
            .frame(height: 62).accessibilityElement(children: .ignore).accessibilityLabel("\(count) of 3 stars")
    }
    private func star(_ isWon: Bool, _ size: Double) -> some View {
        let inner: [UInt32] = isWon ? [0xFFE98F, 0xF2A11F] : [0x24130A, 0x3B2213]
        return ZStack {
            Image(systemName: "star.fill").font(.system(size: size + 9, weight: .black)).foregroundStyle(Craft.ink)
            Image(systemName: "star.fill").font(.system(size: size + 3, weight: .black)).foregroundStyle(Craft.gold).opacity(isWon ? 1 : 0.5)
            Image(systemName: "star.fill").font(.system(size: size - 5, weight: .black)).foregroundStyle(LinearGradient(colors: inner.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom))
        }
    }
}

/// How much of the village is down.
struct ShareBar: View {
    let share: Int
    var body: some View {
        ZStack {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Craft.ink)
                    if share > 0 { Capsule().fill(LinearGradient(colors: [Color(hex: 0xC24A2C), Color(hex: 0x8E2F18)], startPoint: .top, endPoint: .bottom)).frame(width: 20 + max(0, g.size.width - 26) * Double(min(100, share)) / 100).padding(3) }
                    Capsule().strokeBorder(Craft.gold, lineWidth: 2)
                }
            }
            Text("\(share) %").font(Craft.font(14)).monospacedDigit().inked()
        }
        .frame(height: 28).accessibilityElement(children: .ignore).accessibilityLabel("\(share) percent of the buildings")
    }
}
/// Three speeds in one groove, the chosen one of honey.
struct SpeedSwitch: View {
    @Binding var speed: Int
    var body: some View {
        HStack(spacing: 2) {
            ForEach([1, 2, 4], id: \.self) { n in
                Button { speed = n } label: {
                    Text("\(n)×").font(Craft.font(13)).monospacedDigit().foregroundStyle(speed == n ? Craft.ink : Craft.faded).frame(width: 32, height: 24)
                        .background { if speed == n { Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFE08A), Color(hex: 0xEF9F22)], startPoint: .top, endPoint: .bottom)) } }.contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3).background(Craft.ink, in: .capsule).overlay(Capsule().strokeBorder(Craft.gold, lineWidth: 1).opacity(0.7)).fixedSize()
        .accessibilityRepresentation { Picker("Speed", selection: $speed) { ForEach([1, 2, 4], id: \.self) { Text("\($0)×").tag($0) } }.pickerStyle(.segmented).accessibilityLabel("Speed") }
    }
}

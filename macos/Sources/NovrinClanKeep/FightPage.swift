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
            if isReplay { timeline } else if fight.isLive { hand }
        }
        .padding(EdgeInsets(top: 0, leading: 6, bottom: 14, trailing: 16))
        .animation(calm ? nil : .easeOut(duration: 0.3), value: fight.isDone)
    }
    private var bar: some View {
        let s = fight.status
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) { Text(fight.title).font(.system(size: 15, weight: .semibold)).lineLimit(1); Text(fight.isBegun ? Self.word(fight.kind) : "Look round. The time begins with the first troop.").font(.system(size: 12)).foregroundStyle(Tone.secondary).lineLimit(1) }.layoutPriority(-1)
            Spacer(minLength: 4)
            HStack(spacing: 14) {
                HStack(spacing: 5) { sign("house.fill", s.outcome.keep, "The Keep"); sign("shield.fill", s.outcome.defences, "All defences"); sign("square.grid.2x2.fill", s.outcome.all, "Everything") }
                Text("\(s.outcome.share) %").font(.system(size: 14, weight: .semibold)).monospacedDigit().frame(width: 48, alignment: .trailing).accessibilityLabel("\(s.outcome.share) percent of the buildings")
                HStack(spacing: 5) { Image(systemName: "hourglass").foregroundStyle(s.seconds <= 20 ? Tone.warning : Color.white); Text(Self.time(s.seconds)).monospacedDigit() }.font(.system(size: 14, weight: .semibold)).foregroundStyle(s.seconds <= 20 ? Tone.warning : .white).accessibilityElement(children: .ignore).accessibilityLabel("\(s.seconds) seconds left")
            }
            Picker("Speed", selection: Bindable(fight).speed) { ForEach([1, 2, 4], id: \.self) { Text("\($0)×").tag($0) } }.pickerStyle(.segmented).labelsHidden().frame(width: 118).accessibilityLabel("Speed")
                .onChange(of: fight.speed) { if isReplay { model.settings.speed = fight.speed } }
            ToolButton(title: fight.isPaused ? "Go on" : "Pause", icon: fight.isPaused ? "play.fill" : "pause.fill", help: "Pause or go on (Space)") { model.pause() }.disabled(!fight.isBegun || fight.isDone)
            ToolButton(title: isReplay || !fight.isBegun ? "Leave" : fight.kind == .defence ? "Skip to the end" : "Call home", icon: isReplay || !fight.isBegun ? "arrow.left" : fight.kind == .defence ? "forward.end.fill" : "flag.fill", help: fight.isBegun && fight.isLive ? "End the battle. Everybody still standing comes home" : "Back") { model.callHome() }.disabled(fight.isDone || model.question != nil)
        }
        .frame(height: 40).padding(.leading, 6)
    }
    private func sign(_ icon: String, _ isWon: Bool, _ name: String) -> some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: icon).font(.system(size: 14)).frame(width: 30, height: 28).background(.white.opacity(isWon ? 0.3 : 0.1), in: .rect(cornerRadius: 8)).foregroundStyle(isWon ? Tone.warning : .white.opacity(0.75))
            if isWon { Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(Tone.warning).offset(x: 3, y: 2) }
        }
        .help("Star for: \(name)").accessibilityElement(children: .ignore).accessibilityLabel("\(name): \(isWon ? "star won" : "still standing")")
    }
    static func word(_ k: Fight.Kind) -> String { switch k { case .raid: "Raid"; case .practice: "Your troops against your village. It costs nothing."; case .defence: "Your village defends itself."; case .lesson: "Lesson"; case .replay: "Seen again" } }
    static func time(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }

    @ViewBuilder private var info: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let l = lesson, !fight.isDone {
                VStack(alignment: .leading, spacing: 8) { ForEach(l.words, id: \.self) { Text($0).font(.system(size: 13, weight: .medium)).fixedSize(horizontal: false, vertical: true) } }.frame(width: 290, alignment: .leading).modifier(Pill())
            } else if case .raid(let t) = fight.kind, !fight.isBegun {
                VStack(alignment: .leading, spacing: 6) {
                    if case .village(let n) = t { Text(Campaign.villages[n - 1].word).font(.system(size: 13, weight: .medium)).fixedSize(horizontal: false, vertical: true) }
                    HStack(spacing: 8) { Text("To win here:").font(.system(size: 12)).foregroundStyle(Tone.secondary); Goods(stone: Realm.loot(t).stone, honey: Realm.loot(t).honey) }
                    let spare = (model.realm.stoneRoom - model.realm.stone, model.realm.honeyRoom - model.realm.honey)
                    if spare.0 < Realm.loot(t).stone || spare.1 < Realm.loot(t).honey { Text(max(spare.0, spare.1) <= 0 ? "Your stores are full, so loot finds no room. Stars still count." : "Your stores have room for \(max(0, spare.0).formatted()) stone and \(max(0, spare.1).formatted()) honey.").font(.system(size: 12)).foregroundStyle(Tone.warning).fixedSize(horizontal: false, vertical: true) }
                }
                .frame(width: 290, alignment: .leading).modifier(Pill())
            }
            if let h = model.hover, !fight.isDone { Text(h).font(.system(size: 12, weight: .medium)).modifier(Pill()).allowsHitTesting(false).accessibilityHidden(true) }
        }
    }

    // MARK: Below

    private var hand: some View {
        let left = fight.status.left, all = fight.battle.setup.army
        return HStack(spacing: 8) {
            ForEach(Troop.allCases.filter { all[$0] > 0 }, id: \.self) { t in slot(Thumbs.troop(t), t.name, left[t], "\(t.number + 1)", fight.choice == .troop(t), "\(t.goesFor). \(t.strong)") { model.choose(.troop(t)) } }
            if all.helpRoom > 0 { Divider().frame(height: 44).overlay(.white.opacity(0.3)) }
            ForEach(Help.allCases.filter { all[$0] > 0 }, id: \.self) { h in slot(Thumbs.help(h), h.name, left[h], ["9", "0", "-"][h.number], fight.choice == .help(h), h.about) { model.choose(.help(h)) } }
            if all.isEmpty { Text("No troops. Train some in your village.").font(.system(size: 13)).foregroundStyle(Tone.secondary) }
        }
        .frame(maxWidth: .infinity).frame(height: 72)
    }
    private func slot(_ image: CGImage, _ name: String, _ n: Int, _ key: String, _ isOn: Bool, _ help: String, _ work: @escaping () -> Void) -> some View {
        Button(action: work) {
            VStack(spacing: 1) {
                Thumb(image: image).frame(width: 54, height: 42)
                Text(name).font(.system(size: 10, weight: .medium)).lineLimit(1).fixedSize()
            }
            .frame(width: 78, height: 70)
            .background(.white.opacity(isOn ? 0.3 : 0.1), in: .rect(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(isOn ? 0.9 : 0.16), lineWidth: isOn ? 2.5 : 1))
            .overlay(alignment: .topTrailing) { Text("\(n)").font(.system(size: 13, weight: .bold)).monospacedDigit().padding(.horizontal, 5).background(.black.opacity(0.55), in: .capsule).padding(4) }
            .overlay(alignment: .topLeading) { Text(key).font(.system(size: 10, weight: .semibold)).foregroundStyle(Tone.secondary).padding(6) }
            .opacity(n > 0 ? 1 : 0.55).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(n == 0 || fight.isDone).help("\(name): \(help)").accessibilityLabel("\(name), \(n) left").accessibilityAddTraits(isOn ? .isSelected : [])
    }
    private var timeline: some View {
        HStack(spacing: 12) {
            Text(Self.time(fight.status.step / Rules.second)).monospacedDigit().font(.system(size: 13, weight: .medium)).frame(width: 40)
            Slider(value: Binding { Double(min(fight.length, fight.status.step)) } set: { model.seek(Int($0)) }, in: 0...Double(fight.length)).accessibilityLabel("Time in the battle")
            Text(Self.time(fight.length / Rules.second)).monospacedDigit().font(.system(size: 13, weight: .medium)).frame(width: 40)
        }
        .frame(height: 34).padding(.horizontal, 10)
    }

    // MARK: Cards

    private var paused: some View {
        VStack(spacing: 14) {
            Text("Paused").font(.system(size: 26, weight: .light))
            Button("Go on") { model.pause() }.buttonStyle(.chip).keyboardShortcut(.defaultAction)
        }
        .modifier(Sheet_(width: 240))
    }
    private var callHome: some View {
        VStack(spacing: 14) {
            Text("Call everybody home?").font(.system(size: 22, weight: .medium)).accessibilityAddTraits(.isHeader)
            Text("The raid ends here. You keep the stars and the loot so far, and all troops that still stand or have not landed.").font(.system(size: 14)).foregroundStyle(Tone.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) { Button("Go on fighting") { model.question = nil; model.pause() }.buttonStyle(.chip).keyboardShortcut(.cancelAction); Button("End the raid") { model.callHome(isSure: true) }.buttonStyle(.chip).keyboardShortcut(.defaultAction) }
        }
        .modifier(Sheet_())
    }
}

struct EndCard: View {
    let model: AppModel, fight: Fight
    private var o: Outcome { fight.battle.outcome }
    private var isHome: Bool { switch fight.kind { case .defence: true; case .replay(let e): e.target == .home; default: false } }
    private var title: String { isHome ? (o.keep ? "The Keep has fallen" : "Your village held") : o.stars == 3 ? "Everything has fallen" : o.isWin ? "Won" : "Not this time" }

    var body: some View {
        VStack(spacing: 14) {
            Text(title).font(.system(size: 30, weight: .light)).accessibilityAddTraits(.isHeader)
            if !isHome { Stars(count: o.stars, size: 34) }
            Text(isHome ? "The raiders brought down \(o.share) percent." : "\(o.keep ? "Keep ✓" : "Keep –")   \(o.defences ? "All defences ✓" : "All defences –")   \(o.share) %").font(.system(size: 13, weight: .medium)).foregroundStyle(Tone.secondary)
            if let r = fight.report { report(r) }
            if case .lesson(let n) = fight.kind { Text(o.isWin ? Lesson.all[n - 1].done : "It did not work out. Read the words again and try another way.").font(.system(size: 14)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true) }
            buttons.padding(.top, 6)
        }
        .modifier(Sheet_())
    }
    @ViewBuilder private func report(_ r: Realm.Report) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            if r.isDefence {
                if !r.lost.isEmpty { row("They took") { Goods(stone: r.lost.stone, honey: r.lost.honey) } }
                if !r.gift.isEmpty { row("The clan gives you") { Goods(stone: r.gift.stone, honey: r.gift.honey) } }
                Text("All buildings stand again.").font(.system(size: 12)).foregroundStyle(Tone.secondary)
            } else {
                row("Loot") { Goods(stone: r.won.stone, honey: r.won.honey) }
                if !r.left.isEmpty { row("No room for") { Goods(stone: r.left.stone, honey: r.left.honey) } }
                if r.newStars > 0 { row(r.newStars == 1 ? "Gift for a new star" : "Gift for \(r.newStars) new stars") { Goods(stone: r.gift.stone, honey: r.gift.honey) } }
                row("Troops back home") { Text("\(r.home.count) of \(fight.battle.setup.army.count)").font(.system(size: 13, weight: .semibold)).monospacedDigit() }
            }
        }
        .padding(12).frame(width: 330).background(.white.opacity(0.08), in: .rect(cornerRadius: 12))
    }
    private func row(_ t: String, @ViewBuilder _ v: () -> some View) -> some View { HStack { Text(t).font(.system(size: 13)); Spacer(); v() } }
    @ViewBuilder private var buttons: some View {
        HStack(spacing: 10) {
            switch fight.kind {
            case .lesson(let n):
                Button("Again") { model.tryAgain() }.buttonStyle(.chip)
                if n < Lesson.all.count { Button("Next lesson") { model.startLesson(n + 1) }.buttonStyle(.chip).keyboardShortcut(o.isWin ? .defaultAction : nil) } else { Button("To your village") { model.close(); model.page = .village }.buttonStyle(.chip).keyboardShortcut(.defaultAction) }
            case .replay:
                Button("Watch again") { model.watchAgain() }.buttonStyle(.chip); Button("Back") { model.close() }.buttonStyle(.chip).keyboardShortcut(.defaultAction)
            case .practice:
                Button("Again") { model.tryAgain() }.buttonStyle(.chip); Button("Back to the village") { model.close() }.buttonStyle(.chip).keyboardShortcut(.defaultAction)
            case .defence:
                Button("Watch it again") { model.watchAgain() }.buttonStyle(.chip); Button("Back to the village") { model.close() }.buttonStyle(.chip).keyboardShortcut(.defaultAction)
            case .raid:
                Button("Watch it again") { model.watchAgain() }.buttonStyle(.chip); Button("Other raids") { model.close() }.buttonStyle(.chip); Button("To your village") { model.close(); model.page = .village; model.panel = .army }.buttonStyle(.chip).keyboardShortcut(.defaultAction)
            }
        }
    }
}

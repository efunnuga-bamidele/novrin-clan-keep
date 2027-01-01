import KeepCore
import NovrinUI
import SwiftUI

struct VillagePage: View {
    @Bindable var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var calm
    private var r: Realm { model.realm }

    private var isAsked: Bool { model.showsWelcome || model.areRaidersNear }
    var body: some View {
        VStack(spacing: 8) {
            Group { if model.plan != nil { planBar } else { bar } }.frame(height: 72).zIndex(1)
            ZStack {
                FieldHolder(field: model.field)
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    if let p = model.panel { SidePanel(model: model, panel: p).padding(12).transition(calm ? .opacity : .move(edge: .trailing).combined(with: .opacity)) }
                }
                if model.areRaidersNear { raiders }
                if model.showsWelcome { welcome }
                if model.question == .dropPlan { dropPlan }
            }
            .clipShape(.rect(cornerRadius: 18, style: .continuous))
            .overlay(alignment: .bottomLeading) { ZoomButtons(field: model.field).padding(12) }
            .overlay(alignment: .topLeading) {
                if model.panel == nil && !isAsked {
                    NamePlaque(land: "THE FELLS", name: "Birch Vale", line: model.hover ?? "Clan village · Keep level \(r.level)", level: r.level).padding(12).allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topTrailing) {
                if model.panel == nil && model.plan == nil && model.hand == nil && !isAsked {
                    GeometryReader { g in
                        if FieldCompass.hasRoom(g.size) { FieldCompass(base: r.base).padding(12).frame(maxWidth: .infinity, alignment: .trailing) }
                    }.allowsHitTesting(false)
                }
            }
            .overlay(alignment: .bottom) { bottom.padding(12).padding(.horizontal, 44) }
        }
        .padding(EdgeInsets(top: 0, leading: 6, bottom: 14, trailing: 16))
        .animation(calm ? nil : .spring(duration: 0.3, bounce: 0.15), value: model.panel)
    }

    // MARK: Stores and actions

    private var bar: some View { HStack(spacing: 12) { stores; Spacer(minLength: 0); actions }.padding(.trailing, 4) }
    private var stores: some View {
        HStack(spacing: 8) {
            ResourceBar(token: .crews, have: r.crewsFree, room: Realm.crews, colors: (0x6FDCCB, 0x178A7D))
                .frame(width: 88).help("Building crews that are free").accessibilityElement(children: .ignore).accessibilityLabel("\(r.crewsFree) of \(Realm.crews) building crews free")
            StoreMeter(name: "Stone", token: .stone, colors: (0xE4DCCB, 0x9C8F78), have: r.stone, room: r.stoneRoom, flow: r.stoneFlow)
            StoreMeter(name: "Honey", token: .honey, colors: (0xFFCF55, 0xE08A12), have: r.honey, room: r.honeyRoom, flow: r.honeyFlow)
        }
    }
    private var actions: some View {
        HStack(spacing: 7) {
            action("Build", .build, "New buildings and walls (B)", .build)
            action("Troops", .troops, "Train troops and helps (T)", .army, count: "\(r.army.room)/\(r.troopRoom)")
            if r.level(.smithy) > 0 { action("Smithy", .smithy, "Make troops better (S)", .smithy) }
            Button("Plan") { model.startPlan() }.buttonStyle(ActionStyle(token: .plan, title: "Plan")).help("Try another layout (L)").accessibilityLabel("Plan").disabled(model.areRaidersNear)
            Menu {
                Button("Practice with your own troops") { model.practise() }
                Button("Call raiders now") { model.meetRaiders() }
            } label: { Text("Defence") }
                .menuStyle(.button).buttonStyle(ActionStyle(token: .defence, title: "Defence")).menuIndicator(.hidden).fixedSize().help("Test how well your village holds").accessibilityLabel("Defence")
        }
    }
    private func action(_ title: String, _ token: Token, _ help: String, _ panel: AppModel.Panel, count: String? = nil) -> some View {
        let isOn = model.panel == panel
        return Button(title) { model.panel = isOn ? nil : panel }.buttonStyle(ActionStyle(token: token, title: title, count: count, isOn: isOn))
            .help(help).accessibilityLabel(count.map { "\(title) \($0)" } ?? title).accessibilityAddTraits(isOn ? .isSelected : [])
    }
    private var planBar: some View {
        HStack(spacing: 7) {
            VStack(alignment: .leading, spacing: 0) { Text("Planning").font(Craft.font(16)).inked(); Text("Nothing changes until you use the plan.").font(Craft.font(10.5, .semibold)).foregroundStyle(Craft.faded).lineLimit(2).fixedSize(horizontal: false, vertical: true) }.layoutPriority(-1)
            Spacer(minLength: 2)
            planTool("Move", "Drag buildings", isOn: model.plan?.isWalls == false) { model.planWalls(false) }
            planTool("Walls, \(model.plan?.inHand ?? 0) in hand", "Draw walls, or click walls to take them up", isOn: model.plan?.isWalls == true) { model.planWalls(true) }
            planTool("Take up all walls", "All walls into your hand (K)") { model.planTakeAllWalls() }.disabled(model.plan?.base.walls.isEmpty != false)
            step("Undo", "arrow.uturn.backward", "One step back (⌘Z)") { model.planUndo() }.disabled(model.plan?.undo.isEmpty != false)
            step("Redo", "arrow.uturn.forward", "One step forth (⇧⌘Z)") { model.planRedo() }.disabled(model.plan?.redo.isEmpty != false)
            Button("Cancel") { model.endPlan(uses: false) }.buttonStyle(GameButton(rank: .danger, size: 12))
            Button("Use this plan") { model.endPlan(uses: true) }.buttonStyle(GameButton(rank: .primary, size: 12)).disabled(model.plan.map { $0.base == $0.start } ?? true)
        }
        .padding(.horizontal, 14).padding(.bottom, 4).frame(height: 54).frame(maxWidth: .infinity).background(Carved(stuff: .timber, corner: 16, isGilded: true))
    }
    private func planTool(_ title: String, _ help: String, isOn: Bool = false, _ work: @escaping () -> Void) -> some View {
        Button(title, action: work).buttonStyle(GameButton(rank: isOn ? .primary : .secondary, size: 12)).help(help).accessibilityAddTraits(isOn ? .isSelected : [])
    }
    private func step(_ title: String, _ icon: String, _ help: String, _ work: @escaping () -> Void) -> some View {
        Button(action: work) { Image(systemName: icon).font(.system(size: 12, weight: .heavy)) }.buttonStyle(RoundButton(size: 26)).help(help).accessibilityLabel(title)
    }

    // MARK: Over the field

    @ViewBuilder private var bottom: some View {
        VStack(spacing: 8) {
            Notice(model: model)
            if let h = model.hand, model.plan == nil { handBar(h) } else if model.picked != nil { if model.panel == nil { PickedCard(model: model) } } else if model.settings.showsElder, model.plan == nil, model.panel == nil, !model.areRaidersNear, !model.showsWelcome { elder }
        }
    }
    private func handBar(_ h: AppModel.Hand) -> some View {
        HStack(spacing: 14) {
            if case .placing(let k) = h {
                Thumb(image: Thumbs.building(k, k == .wall ? r.base.wallLevel : 1)).frame(width: 44, height: 40)
                VStack(alignment: .leading, spacing: 3) { Text(k == .wall ? "Walls: \(r.base.walls.count) of \(Kind.wall.count(keep: r.level))" : k.name).font(Craft.font(15)).inked(); k.price(1).view(r, hasTimes: false) }
            } else { Text("Choose the new place").font(Craft.font(15)).inked() }
            Button(h == .placing(.wall) ? "Done" : "Put away") { model.letGo() }.buttonStyle(GameButton(rank: h == .placing(.wall) ? .primary : .secondary))
        }
        .board()
    }
    private var elder: some View {
        let a = r.advice
        return HStack(spacing: 12) {
            Image(systemName: "lightbulb.fill").foregroundStyle(Tone.warning).accessibilityHidden(true)
            Text(a.text).font(Craft.font(13, .semibold)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            if a.what != .wait { Button("Show me") { model.follow(a.what) }.buttonStyle(GameButton(rank: .primary)).help("Show me (E)") }
        }
        .frame(maxWidth: 560).fixedSize(horizontal: false, vertical: true).board().accessibilityElement(children: .contain).accessibilityLabel("The Elder’s advice")
    }
    private var raiders: some View {
        GameDialog(title: "Raiders are at the border", text: "Your village defends itself; you watch. If the Keep holds, the clan gets a gift. If it falls, they take at most a tenth of your stores. Buildings stand again at once.") {
            Button("Send them away") { model.sendRaidersAway() }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("Let them come") { model.meetRaiders() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
    private var welcome: some View {
        GameDialog(title: "Welcome to the Fells", text: "You lead a small clan. Cut stone, gather honey, build round your Keep, and raid thirty villages between the reed shore and the snow. Nobody gets hurt: whoever is beaten runs home, and a raided village stands again at once.") {
            Button("Look round first") { model.hidesWelcome = true }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("Play the short lesson") { model.startLesson(1) }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
    private var dropPlan: some View {
        GameDialog(title: "Drop this plan?", text: "Your village stays as it is now.", width: 380) {
            Button("Keep planning") { model.question = nil }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("Drop it") { model.endPlan(uses: false, isSure: true) }.buttonStyle(GameButton(rank: .danger, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
}

struct StoreMeter: View {
    let name: String, token: Token, colors: (UInt32, UInt32), have: Int, room: Int, flow: Int
    var body: some View {
        ResourceBar(token: token, have: have, room: room, colors: colors, flow: flow).frame(minWidth: 128, maxWidth: 172)
            .help("\(name): \(flow) a minute\(have >= room ? ". The stores are full" : "")")
            .accessibilityElement(children: .ignore).accessibilityLabel("\(name): \(have) of \(room), \(flow) a minute")
    }
}

/// What was clicked: its state, and what can be done with it.
struct PickedCard: View {
    let model: AppModel
    private var r: Realm { model.realm }
    var body: some View {
        if let b = model.pickedBuilding { building(b) } else if case .wall? = model.picked { wall }
    }
    private func building(_ b: Building) -> some View {
        let why = r.whyNotRaise(b.id), isTop = why == .top, job = r.job(b.id)
        return HStack(alignment: .center, spacing: 14) {
            PicturePlate(image: Thumbs.building(b.kind, b.level), stuff: .of(b.kind)).frame(width: 92, height: 88)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(b.kind.name), level \(b.level)").font(Craft.font(18)).inked().accessibilityAddTraits(.isHeader)
                Text(b.kind.about).font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded).fixedSize(horizontal: false, vertical: true)
                Text(facts(b, isTop ? nil : b.level + 1)).font(Craft.font(12.5, .bold)).foregroundStyle(Color(hex: 0xFFE2A0)).fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 312, alignment: .leading)
            VStack(alignment: .trailing, spacing: 7) {
                if let job { WorkBar(part: job.part).frame(width: 160); Text("Ready in \(Goods.time(max(1, Int(job.left.rounded(.up)))))").font(Craft.font(12.5, .bold)).monospacedDigit() } else if isTop { Text("As high as it goes").font(Craft.font(12, .bold)).foregroundStyle(Craft.faded) } else {
                    b.kind.price(b.level + 1).view(r, hasTimes: model.settings.hasTimes)
                    Button("Raise to level \(b.level + 1)") { model.raise(b.id) }.buttonStyle(GameButton(rank: .primary, size: 14)).help("Raise it (R)").disabled(why != nil)
                    if let why { Text(why.text).font(Craft.font(11, .semibold)).foregroundStyle(Tone.warning).multilineTextAlignment(.trailing).frame(width: 200, alignment: .trailing).fixedSize(horizontal: false, vertical: true) }
                }
                HStack(spacing: 8) {
                    if b.kind == .green || b.kind == .drill || b.kind == .hut { Button("Troops") { model.panel = .army }.buttonStyle(GameButton()) }
                    if b.kind == .smithy { Button("Make troops better") { model.panel = .smithy }.buttonStyle(GameButton()) }
                    Button("Move") { model.startMoving(b.id) }.buttonStyle(GameButton()).help("Another place (M)")
                }
            }
        }
        .board(20).accessibilityElement(children: .contain)
    }
    private func facts(_ b: Building, _ next: Int?) -> String {
        func to(_ f: (Int) -> Int) -> String { next.map { f($0) != f(b.level) ? "\(f(b.level).formatted()) → \(f($0).formatted())" : f(b.level).formatted() } ?? f(b.level).formatted() }
        let h = "Strength \(to(b.kind.health))"
        return switch b.kind {
        case .quarry: "Brings \(to(Kind.brings)) stone a minute. \(h)"
        case .hive: "Brings \(to(Kind.brings)) honey a minute. \(h)"
        case .keep: "Holds \(to { Kind.holds(.keep, $0) }) of each. \(h)"
        case .stoneyard, .cellar: "Holds \(to { Kind.holds(b.kind, $0) }) more. \(h)"
        case .green: "Room for \(to(Kind.room)) troops. \(h)"
        case .hut: "Room for \(to(Kind.helpRoom)) helps. \(h)"
        case .drill: next.flatMap { n in Troop.allCases.first { $0.yard == n } }.map { "Next: \($0.name). \($0.strong)" } ?? h
        case .smithy: "Makes troops better up to rank \(to { min(Rules.top, $0 + 1) }). \(h)"
        default: "\(b.kind == .sunglass ? "Harm a second, at first" : "Harm a second") \(to(b.kind.harm)). \(h)"
        }
    }
    private var wall: some View {
        HStack(spacing: 16) {
            PicturePlate(image: Thumbs.building(.wall, r.base.wallLevel), stuff: .stone).frame(width: 76, height: 72)
            VStack(alignment: .leading, spacing: 4) {
                Text("Wall, level \(r.base.wallLevel)").font(Craft.font(18)).inked(); Text("\(r.base.walls.count) of \(Kind.wall.count(keep: r.level)) pieces. All have the same level.").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded)
                if let w = r.whyNotRaiseWalls { Text(w.text).font(Craft.font(11, .semibold)).foregroundStyle(Tone.warning) } else { r.wallPrice.view(r) }
            }
            Button("Raise all walls") { model.raiseWalls() }.buttonStyle(GameButton(rank: .primary)).disabled(r.whyNotRaiseWalls != nil)
            Button("Set more") { model.choose(.wall) }.buttonStyle(GameButton())
            Button("Take this one away") { model.takeWall() }.buttonStyle(GameButton(rank: .danger))
        }
        .board(20).accessibilityElement(children: .contain)
    }
}

/// Buildings, troops or the Smithy, at the right of the field.
struct SidePanel: View {
    let model: AppModel, panel: AppModel.Panel
    private var r: Realm { model.realm }
    var body: some View {
        GamePanel(title: panel == .build ? "Build" : panel == .army ? "Troops" : "Smithy", close: { model.panel = nil }) {
            ScrollViewReader { reader in
                Group { switch panel { case .build: build; case .army: army; case .smithy: smithy } }.onChange(of: model.row) { if let r = model.row { reader.scrollTo(r) } }
            }
            .padding(.top, 8)
        }
        .frame(width: 396).frame(maxHeight: .infinity, alignment: .top)
    }
    private var build: some View {
        SteadyScroll(margin: 14) { _ in
            VStack(spacing: 8) {
                ForEach(AppModel.buildRows, id: \.self) { k in
                    let why = r.whyNotBuild(k), have = r.base.count(k), most = k.count(keep: r.level)
                    Button { model.choose(k) } label: {
                        HStack(spacing: 10) {
                            Thumb(image: Thumbs.building(k, k == .wall ? r.base.wallLevel : 1)).frame(width: 58, height: 50).saturation(most == 0 ? 0 : 1)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack { Text(k.name).font(.system(size: 14, weight: .semibold)); Spacer(); Text("\(have)/\(most)").font(.system(size: 12)).monospacedDigit().foregroundStyle(Tone.secondary) }
                                Text(why.map { if case .keep(let n) = $0 { have > 0 ? "More with a Keep of level \(n)." : $0.text } else { k.about } } ?? k.about).font(.system(size: 11)).foregroundStyle(Tone.secondary).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                                if most > have { k.price(1).view(r, hasTimes: false, size: 12) }
                            }
                        }
                        .padding(8).frame(maxWidth: .infinity, alignment: .leading).background(.white.opacity(why == nil ? 0.12 : 0.05), in: .rect(cornerRadius: 12)).opacity(why == nil ? 1 : 0.75).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).modifier(Row(number: AppModel.buildRows.firstIndex(of: k)!, now: model.row))
                    .accessibilityLabel("\(k.name), \(have) of \(most). \(why?.text ?? k.about)")
                }
            }
        }
    }
    private var army: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 8) {
                HStack { Text("Room \(r.army.room) of \(r.troopRoom)").font(.system(size: 13, weight: .medium)).monospacedDigit(); Spacer(); Goods(honey: r.honey) }
                Button("Same army as last time") { model.trainAgain() }.buttonStyle(.chip).disabled(r.last.isEmpty || r.raid != nil)
                if r.raid != nil { Text(Realm.Refusal.busy.text).font(.system(size: 12)).foregroundStyle(Tone.warning) }
            }
            .padding(.horizontal, 14)
            SteadyScroll(margin: 14) { _ in
                VStack(spacing: 8) {
                    ForEach(Troop.allCases, id: \.self) { t in
                        TrainRow(name: t.name, image: Thumbs.troop(t), count: r.army[t], price: t.price, note: r.knows(t) ? "\(t.strong) Weak: \(t.weak)" : Realm.Refusal.yard(t.yard).text, about: "Goes for: \(t.goesFor). Rank \(r.ranks[t.number]), strength \(t.health(r.ranks[t.number])), \(t == .herb ? "heals" : t == .ram ? "one blow of" : "harm") \(t.harm(r.ranks[t.number]))\(t == .ram ? "" : " a second"). Takes room for \(t.room).",
                                 isKnown: r.knows(t), canAdd: r.whyNotTrain(t) == nil, canTake: r.army[t] > 0 && r.raid == nil) { model.train(t) } take: { model.dismiss(t) }.modifier(Row(number: t.number, now: model.row))
                    }
                    Text("Helps: \(r.army.helpRoom) of \(r.helpRoom)").font(.system(size: 13, weight: .medium)).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
                    if r.helpRoom == 0 { Text("A Herb Hut brings Balm, Ward and Roots. It needs a Keep of level \(Kind.hut.first).").font(.system(size: 11)).foregroundStyle(Tone.secondary).frame(maxWidth: .infinity, alignment: .leading) }
                    ForEach(Help.allCases, id: \.self) { h in
                        TrainRow(name: h.name, image: Thumbs.help(h), count: r.army[h], price: h.price, note: h.about, about: h.about, isKnown: r.helpRoom > 0, canAdd: r.whyNotTrain(h) == nil, canTake: r.army[h] > 0 && r.raid == nil) { model.train(h) } take: { model.dismiss(h) }.modifier(Row(number: 8 + h.number, now: model.row))
                    }
                }
            }
        }
    }
    private var smithy: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(r.troopJob.map { "At work on: \($0.troop.name). Ready in \(Goods.time(max(1, Int($0.job.left.rounded(.up)))))" } ?? "Each rank makes a troop stronger in everything. Your Smithy can go up to rank \(r.topRank).").font(.system(size: 12)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 14)
            if let j = r.troopJob { ProgressView(value: j.job.part).tint(Tone.warning).padding(.horizontal, 14) }
            SteadyScroll(margin: 14) { _ in
                VStack(spacing: 8) {
                    ForEach(Troop.allCases, id: \.self) { t in
                        let n = r.ranks[t.number], why = r.whyNotRaise(t)
                        HStack(spacing: 10) {
                            Thumb(image: Thumbs.troop(t)).frame(width: 44, height: 48).saturation(r.knows(t) ? 1 : 0)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(t.name), rank \(n)").font(.system(size: 14, weight: .semibold))
                                Text(n < Rules.top ? "Strength \(t.health(n)) → \(t.health(n + 1)), \(t == .herb ? "healing" : "harm") \(t.harm(n)) → \(t.harm(n + 1))" : "The highest rank").font(.system(size: 11)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true)
                                if let why, why != .top { Text(why.text).font(.system(size: 11)).foregroundStyle(Tone.warning).fixedSize(horizontal: false, vertical: true) } else if why == nil { Troop.rankPrice(n + 1).view(r, hasTimes: model.settings.hasTimes, size: 12) }
                            }
                            Spacer(minLength: 0)
                            Button("Better") { model.raise(t) }.buttonStyle(.chip).disabled(why != nil).accessibilityLabel("Make \(t.name) better")
                        }
                        .padding(8).background(.white.opacity(0.07), in: .rect(cornerRadius: 12)).modifier(Row(number: t.number, now: model.row))
                    }
                }
            }
        }
    }
}
/// A row of a list, with a frame when the keys have chosen it.
private struct Row: ViewModifier {
    let number: Int, now: Int?
    func body(content: Content) -> some View { content.overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white, lineWidth: now == number ? 2.5 : 0)).id(number) }
}
private struct TrainRow: View {
    let name: String, image: CGImage, count: Int, price: Int, note: String, about: String, isKnown: Bool, canAdd: Bool, canTake: Bool, add: () -> Void, take: () -> Void
    var body: some View {
        HStack(spacing: 8) {
            Thumb(image: image).frame(width: 40, height: 46).saturation(isKnown ? 1 : 0).opacity(isKnown ? 1 : 0.6)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) { Text(name).font(.system(size: 14, weight: .semibold)); if isKnown { Goods(honey: price, size: 12) } }
                Text(note).font(.system(size: 11)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if isKnown {
                HStack(spacing: 4) {
                    round("minus", "Send \(name) home for the full price", canTake, take)
                    Text("\(count)").font(.system(size: 15, weight: .semibold)).monospacedDigit().frame(width: 26).accessibilityLabel("\(count) \(name)")
                    round("plus", "Train \(name)", canAdd, add)
                }
            }
        }
        .padding(8).background(.white.opacity(0.07), in: .rect(cornerRadius: 12)).help(about)
    }
    private func round(_ icon: String, _ label: String, _ isOn: Bool, _ work: @escaping () -> Void) -> some View {
        Button(action: work) { Image(systemName: icon).font(.system(size: 12, weight: .bold)).frame(width: 26, height: 26).background(.white.opacity(isOn ? 0.24 : 0.08), in: .circle).opacity(isOn ? 1 : 0.5).contentShape(Circle()) }
            .buttonStyle(.plain).disabled(!isOn).buttonRepeatBehavior(.enabled).accessibilityLabel(label)
    }
}

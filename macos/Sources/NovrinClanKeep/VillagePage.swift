import KeepCore
import NovrinUI
import SwiftUI

struct VillagePage: View {
    @Bindable var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var calm
    private var r: Realm { model.realm }

    var body: some View {
        VStack(spacing: 10) {
            if model.plan != nil { planBar } else { bar }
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
            .overlay(alignment: .bottomLeading) { VStack(alignment: .leading, spacing: 10) { ZoomButtons(field: model.field) }.padding(12) }
            .overlay(alignment: .topLeading) {
                if model.panel == nil && !model.showsWelcome && !model.areRaidersNear {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("THE FELLS").font(.system(size: 10, weight: .bold)).tracking(2).foregroundStyle(.white.opacity(0.75))
                        Text("Birch Vale").font(.system(size: 18, weight: .semibold, design: .serif)).foregroundStyle(.white)
                        Text(model.hover ?? "Clan village · Keep level \(r.level)")
                            .font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.85))
                    }
                    .modifier(Pill()).padding(12).allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topTrailing) {
                if model.panel == nil && model.plan == nil && model.hand == nil && !model.showsWelcome && !model.areRaidersNear {
                    GeometryReader { g in
                        if FieldCompass.hasRoom(g.size) { FieldCompass(base: r.base).padding(12).frame(maxWidth: .infinity, alignment: .trailing) }
                    }.allowsHitTesting(false)
                }
            }
            .overlay(alignment: .bottom) { bottom.padding(12).padding(.horizontal, 44) }
        }
        .padding(EdgeInsets(top: 0, leading: 6, bottom: 14, trailing: 16))
        .animation(calm ? nil : .easeOut(duration: 0.22), value: model.panel)
    }

    // MARK: The row above

    private var bar: some View {
        HStack(spacing: 8) {
            StoreMeter(name: "Stone", icon: "cube.fill", color: Color(hex: 0xD8D2C4), have: r.stone, room: r.stoneRoom, flow: r.stoneFlow)
            StoreMeter(name: "Honey", icon: "drop.fill", color: Color(hex: 0xF7B23C), have: r.honey, room: r.honeyRoom, flow: r.honeyFlow)
            HStack(spacing: 5) { Image(systemName: "hammer.fill").foregroundStyle(Tone.secondary); Text("\(r.crewsFree)/\(Realm.crews)").monospacedDigit() }
                .font(.system(size: 13, weight: .semibold)).help("Building crews that are free").accessibilityElement(children: .ignore).accessibilityLabel("\(r.crewsFree) of \(Realm.crews) building crews free").padding(.horizontal, 6)
            Spacer(minLength: 4)
            ToolButton(title: "Build", icon: "house.fill", help: "New buildings and walls (B)", isOn: model.panel == .build) { model.panel = model.panel == .build ? nil : .build }
            ToolButton(title: "Troops \(r.army.room)/\(r.troopRoom)", icon: "figure.walk", help: "Train troops and helps (T)", isOn: model.panel == .army) { model.panel = model.panel == .army ? nil : .army }
            if r.level(.smithy) > 0 { ToolButton(title: "Smithy", icon: "wrench.adjustable.fill", help: "Make troops better (S)", isOn: model.panel == .smithy) { model.panel = model.panel == .smithy ? nil : .smithy } }
            ToolButton(title: "Plan", icon: "square.grid.3x3.square", help: "Try another layout (L)") { model.startPlan() }.disabled(model.areRaidersNear)
            Menu {
                Button("Practice with your own troops") { model.practise() }
                Button("Call raiders now") { model.meetRaiders() }
            } label: { HStack(spacing: 6) { Image(systemName: "shield.lefthalf.filled"); Text("Defence").fixedSize() }.font(.system(size: 13, weight: .semibold)) }
                .menuStyle(.button).buttonStyle(.chip).menuIndicator(.hidden).fixedSize().help("Test how well your village holds").accessibilityLabel("Defence")
        }
        .frame(height: 40).padding(.leading, 6)
    }
    private var planBar: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) { Text("Planning").font(.system(size: 15, weight: .semibold)); Text("Nothing changes until you use the plan.").font(.system(size: 12)).foregroundStyle(Tone.secondary) }.layoutPriority(-1)
            Spacer(minLength: 4)
            ToolButton(title: "Move", icon: "hand.draw", help: "Drag buildings", isOn: model.plan?.isWalls == false) { model.planWalls(false) }
            ToolButton(title: "Walls, \(model.plan?.inHand ?? 0) in hand", icon: "square.stack.3d.up", help: "Draw walls, or click walls to take them up", isOn: model.plan?.isWalls == true) { model.planWalls(true) }
            ToolButton(title: "Take up all walls", icon: "tray.and.arrow.up", help: "All walls into your hand (K)") { model.planTakeAllWalls() }.disabled(model.plan?.base.walls.isEmpty != false)
            ToolButton(title: "Undo", icon: "arrow.uturn.backward", help: "One step back (⌘Z)", showsTitle: false) { model.planUndo() }.disabled(model.plan?.undo.isEmpty != false)
            ToolButton(title: "Redo", icon: "arrow.uturn.forward", help: "One step forth (⇧⌘Z)", showsTitle: false) { model.planRedo() }.disabled(model.plan?.redo.isEmpty != false)
            Button("Cancel") { model.endPlan(uses: false) }.buttonStyle(.chip)
            Button("Use this plan") { model.endPlan(uses: true) }.buttonStyle(.chip).disabled(model.plan.map { $0.base == $0.start } ?? true)
        }
        .frame(height: 40).padding(.leading, 6)
    }

    // MARK: Over the field

    @ViewBuilder private var bottom: some View {
        VStack(spacing: 8) {
            Notice(model: model)
            if let h = model.hand, model.plan == nil { handBar(h) } else if model.picked != nil { PickedCard(model: model) } else if model.settings.showsElder, model.plan == nil, model.panel == nil, !model.areRaidersNear, !model.showsWelcome { elder }
        }
    }
    private func handBar(_ h: AppModel.Hand) -> some View {
        HStack(spacing: 14) {
            if case .placing(let k) = h {
                Thumb(image: Thumbs.building(k, k == .wall ? r.base.wallLevel : 1)).frame(width: 44, height: 40)
                VStack(alignment: .leading, spacing: 3) { Text(k == .wall ? "Walls: \(r.base.walls.count) of \(Kind.wall.count(keep: r.level))" : k.name).font(.system(size: 14, weight: .semibold)); k.price(1).view(r, hasTimes: false) }
            } else { Text("Choose the new place").font(.system(size: 14, weight: .semibold)) }
            Button(h == .placing(.wall) ? "Done" : "Put away") { model.letGo() }.buttonStyle(.chip)
        }
        .modifier(Pill())
    }
    private var elder: some View {
        let a = r.advice
        return HStack(spacing: 12) {
            Image(systemName: "lightbulb.fill").foregroundStyle(Tone.warning).accessibilityHidden(true)
            Text(a.text).font(.system(size: 13, weight: .medium)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            if a.what != .wait { Button("Show me") { model.follow(a.what) }.buttonStyle(.chip).help("Show me (E)") }
        }
        .frame(maxWidth: 560).fixedSize(horizontal: false, vertical: true).modifier(Pill()).accessibilityElement(children: .contain).accessibilityLabel("The Elder’s advice")
    }
    private var raiders: some View {
        VStack(spacing: 14) {
            Text("Raiders are at the border").font(.system(size: 24, weight: .light)).accessibilityAddTraits(.isHeader)
            Text("Your village defends itself; you watch. If the Keep holds, the clan gets a gift. If it falls, they take at most a tenth of your stores. Buildings stand again at once.").font(.system(size: 14)).foregroundStyle(Tone.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Button("Send them away") { model.sendRaidersAway() }.buttonStyle(.chip).keyboardShortcut(.cancelAction)
                Button("Let them come") { model.meetRaiders() }.buttonStyle(.chip).keyboardShortcut(.defaultAction)
            }
        }
        .modifier(Sheet_())
    }
    private var welcome: some View {
        VStack(spacing: 14) {
            Text("Welcome to the Fells").font(.system(size: 28, weight: .light)).accessibilityAddTraits(.isHeader)
            Text("You lead a small clan. Cut stone, gather honey, build round your Keep, and raid thirty villages between the reed shore and the snow. Nobody gets hurt: whoever is beaten runs home, and a raided village stands again at once.").font(.system(size: 14)).foregroundStyle(Tone.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Button("Look round first") { model.hidesWelcome = true }.buttonStyle(.chip).keyboardShortcut(.cancelAction)
                Button("Play the short lesson") { model.startLesson(1) }.buttonStyle(.chip).keyboardShortcut(.defaultAction)
            }
        }
        .modifier(Sheet_())
    }
    private var dropPlan: some View {
        VStack(spacing: 14) {
            Text("Drop this plan?").font(.system(size: 22, weight: .medium)).accessibilityAddTraits(.isHeader)
            Text("Your village stays as it is now.").font(.system(size: 14)).foregroundStyle(Tone.secondary)
            HStack(spacing: 12) { Button("Keep planning") { model.question = nil }.buttonStyle(.chip).keyboardShortcut(.cancelAction); Button("Drop it") { model.endPlan(uses: false, isSure: true) }.buttonStyle(.chip).keyboardShortcut(.defaultAction) }
        }
        .modifier(Sheet_(width: 380))
    }
}

struct StoreMeter: View {
    let name: String, icon: String, color: Color, have: Int, room: Int, flow: Int
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 15)).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) { Text(have.formatted()).font(.system(size: 14, weight: .semibold)); Text("/ \(room.formatted())").font(.system(size: 11)).foregroundStyle(Tone.secondary) }.monospacedDigit().fixedSize()
                GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.black.opacity(0.35)); Capsule().fill(color).frame(width: max(3, g.size.width * min(1, Double(have) / Double(max(1, room))))) } }.frame(height: 5)
            }
            .frame(width: 104)
        }
        .padding(.horizontal, 10).frame(height: 38).background(.black.opacity(0.18), in: .rect(cornerRadius: 11))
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
        return HStack(alignment: .center, spacing: 16) {
            Thumb(image: Thumbs.building(b.kind, b.level)).frame(width: 74, height: 66)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(b.kind.name), level \(b.level)").font(.system(size: 16, weight: .semibold)).accessibilityAddTraits(.isHeader)
                Text(b.kind.about).font(.system(size: 12)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true)
                Text(facts(b, isTop ? nil : b.level + 1)).font(.system(size: 12, weight: .medium)).fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 330, alignment: .leading)
            VStack(alignment: .trailing, spacing: 7) {
                if let job { ProgressView(value: job.part).frame(width: 150).tint(Tone.warning); Text("Ready in \(Goods.time(max(1, Int(job.left.rounded(.up)))))").font(.system(size: 12, weight: .medium)).monospacedDigit() } else if isTop { Text("As high as it goes").font(.system(size: 12)).foregroundStyle(Tone.secondary) } else {
                    b.kind.price(b.level + 1).view(r, hasTimes: model.settings.hasTimes)
                    Button("Raise to level \(b.level + 1)") { model.raise(b.id) }.buttonStyle(.chip).help("Raise it (R)").disabled(why != nil)
                    if let why { Text(why.text).font(.system(size: 11)).foregroundStyle(Tone.warning).multilineTextAlignment(.trailing).frame(width: 200, alignment: .trailing).fixedSize(horizontal: false, vertical: true) }
                }
                HStack(spacing: 8) {
                    if b.kind == .green || b.kind == .drill || b.kind == .hut { Button("Troops") { model.panel = .army }.buttonStyle(.chip) }
                    if b.kind == .smithy { Button("Make troops better") { model.panel = .smithy }.buttonStyle(.chip) }
                    Button("Move") { model.startMoving(b.id) }.buttonStyle(.chip).help("Another place (M)")
                }
            }
        }
        .modifier(Pill()).accessibilityElement(children: .contain)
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
            Thumb(image: Thumbs.building(.wall, r.base.wallLevel)).frame(width: 60, height: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text("Wall, level \(r.base.wallLevel)").font(.system(size: 16, weight: .semibold)); Text("\(r.base.walls.count) of \(Kind.wall.count(keep: r.level)) pieces. All have the same level.").font(.system(size: 12)).foregroundStyle(Tone.secondary)
                if let w = r.whyNotRaiseWalls { Text(w.text).font(.system(size: 11)).foregroundStyle(Tone.warning) } else { r.wallPrice.view(r) }
            }
            Button("Raise all walls") { model.raiseWalls() }.buttonStyle(.chip).disabled(r.whyNotRaiseWalls != nil)
            Button("Set more") { model.choose(.wall) }.buttonStyle(.chip)
            Button("Take this one away") { model.takeWall() }.buttonStyle(.chip)
        }
        .modifier(Pill()).accessibilityElement(children: .contain)
    }
}

/// Buildings, troops or the Smithy, at the right of the field.
struct SidePanel: View {
    let model: AppModel, panel: AppModel.Panel
    private var r: Realm { model.realm }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(panel == .build ? "Build" : panel == .army ? "Troops" : "Smithy").font(.system(size: 18, weight: .semibold)).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { model.panel = nil } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).frame(width: 28, height: 28).background(.white.opacity(0.12), in: .circle).contentShape(Circle()) }.buttonStyle(.plain).help("Close (Esc)").accessibilityLabel("Close")
            }
            .padding(.horizontal, 14).padding(.top, 14)
            ScrollViewReader { reader in
                Group { switch panel { case .build: build; case .army: army; case .smithy: smithy } }.onChange(of: model.row) { if let r = model.row { reader.scrollTo(r) } }
            }
        }
        .foregroundStyle(.white).frame(width: 350).frame(maxHeight: .infinity, alignment: .top)
        .background(Color(hex: 0x0C1C24, opacity: 0.95), in: .rect(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.2)))
        .accessibilityElement(children: .contain)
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

import KeepCore
import NovrinUI
import SwiftUI

struct VillagePage: View {
    @Bindable var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var calm
    private var r: Realm { model.realm }

    private var isAsked: Bool { model.showsWelcome || model.isWarned }
    var body: some View {
        VStack(spacing: 8) {
            Group { if model.plan != nil { planBar } else { bar } }.frame(height: 72).zIndex(1)
            ZStack {
                FieldHolder(field: model.field)
                if model.panel == nil, model.plan == nil, let f = r.feast { Bunting(season: f.season).frame(maxHeight: .infinity, alignment: .top) }
                if let p = model.panel { Group { switch p { case .build: BuildShelf(model: model); case .army: TroopShelf(model: model); case .smithy: SmithyShelf(model: model); case .life: LifePanel(model: model); case .guild: GuildShelf(model: model); case .tale: TalePage(model: model); case .talebook: TaleBook(model: model); case .yard: YardShelf(model: model) } }.padding(12).transition(calm ? .opacity : .move(edge: .top).combined(with: .opacity)) }
                if model.areRaidersNear { raiders }
                if model.areBeastsNear, let p = model.prowl { beasts(p) }
                if model.showsWelcome { welcome }
                switch model.question {
                case .dropPlan: dropPlan
                case .letGo(let n): if let all = r.companions, all.indices.contains(n) { YardAsk(model: model, n: n, troop: all[n].troop) }
                case .sell(let id): if let b = r.base.building(id) { sell(b) }
                case .land: land
                case .hire: hire
                case .callHome, nil: EmptyView()
                }
            }
            .clipShape(.rect(cornerRadius: 18, style: .continuous))
            .overlay(alignment: .bottomLeading) { if model.panel == nil { ZoomButtons(field: model.field).padding(12) } }
            .overlay(alignment: .topLeading) {
                if model.panel == nil && !isAsked {
                    VStack(alignment: .leading, spacing: 6) {
                        NamePlaque(land: "HOME", name: "Birch Vale", line: model.hover ?? "Clan village · Keep level \(r.level)", level: r.level)
                        SkySign(sky: r.sky ?? Sky()).padding(.leading, 20)
                    }.padding(12).allowsHitTesting(false)
                }
            }
            .overlay(alignment: .top) { if model.panel == nil, !isAsked, model.plan == nil, LifeStrip.isNeeded(r) || WildWords.hiding(r) != nil {
                VStack(spacing: 6) {
                    if LifeStrip.isNeeded(r) { LifeStrip(model: model) }
                    if let t = WildWords.hiding(r) { Text(t).font(Craft.font(12.5, .semibold)).foregroundStyle(.white).padding(.horizontal, 13).frame(height: 28).background(Craft.ink.opacity(0.78), in: .capsule).allowsHitTesting(false) }
                }
                .padding(12)
            } }
            .overlay(alignment: .topTrailing) {
                if model.panel == nil && !isAsked {
                    GeometryReader { g in
                        if FieldCompass.hasRoom(g.size) { FieldCompass(base: r.base, view: model.sight, turn: model.turn) { model.field.look(at: $0, $1) }.padding(12).frame(maxWidth: .infinity, alignment: .trailing) }
                    }
                }
            }
            .overlay(alignment: .trailing) { TravellerCard(model: model) }
            .overlay(alignment: .bottom) { bottom.padding(12).padding(.horizontal, 44) }
        }
        .padding(EdgeInsets(top: 0, leading: 6, bottom: 14, trailing: 16))
        .animation(calm ? nil : .spring(duration: 0.3, bounce: 0.15), value: model.panel)
    }

    // MARK: Stores and actions

    private var bar: some View { HStack(spacing: 12) { stores; Spacer(minLength: 0); actions }.padding(.trailing, 4) }
    private var stores: some View {
        HStack(spacing: 8) {
            Button { model.askHire() } label: {
                ResourceBar(token: .crews, have: r.crewsFree, room: r.crews, colors: (0x6FDCCB, 0x178A7D)).frame(width: 88).contentShape(.rect)
            }
                .buttonStyle(.plain).disabled(model.isWarned)
                .help("Building crews that are free. Click to hire more").accessibilityLabel("\(r.crewsFree) of \(r.crews) building crews free. Hire more")
            StoreMeter(name: "Stone", token: .stone, colors: (0xE4DCCB, 0x9C8F78), have: r.stone, room: r.stoneRoom, flow: r.stoneFlow)
            StoreMeter(name: "Honey", token: .honey, colors: (0xFFCF55, 0xE08A12), have: r.honey, room: r.honeyRoom, flow: r.honeyFlow)
        }
    }
    private var actions: some View {
        HStack(spacing: 7) {
            action("Build", .build, "New buildings and walls (B)", .build)
            action("Troops", .troops, "Train troops and helps (T)", .army, count: "\(r.army.room)/\(r.troopRoom)")
            if r.level(.smithy) > 0 { action("Smithy", .smithy, "Make troops better (S)", .smithy) }
            Button("Land") { model.askLand() }.buttonStyle(ActionStyle(token: .land, title: "Land")).help("Buy more land to build on (N)").accessibilityLabel("More land").disabled(model.isWarned)
            Button("Plan") { model.startPlan() }.buttonStyle(ActionStyle(token: .plan, title: "Plan")).help("Try another layout (L)").accessibilityLabel("Plan").disabled(model.isWarned)
            Menu {
                Button("Practice with your own troops") { model.practise() }
                Button("Call raiders now") { model.letRaidersCome() }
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
            if let h = model.hand, model.plan == nil { handBar(h) } else if model.picked != nil { if model.panel == nil { PickedCard(model: model) } } else if model.settings.showsElder, model.plan == nil, model.panel == nil, !model.isWarned, !model.showsWelcome { elder }
        }
    }
    private func handBar(_ h: AppModel.Hand) -> some View {
        HStack(spacing: 14) {
            if h == .roads { RoadBar(model: model) } else if case .placing(let k) = h {
                Thumb(image: Thumbs.building(k, k.isWall ? r.base.wallLevel : 1)).frame(width: 44, height: 40)
                VStack(alignment: .leading, spacing: 3) { Text(k.isWall ? "\(k == .wall ? "Walls" : "Fences"): \(r.base.count(k))" : k.name).font(Craft.font(15)).inked(); r.price(k).view(r, hasTimes: false) }
            } else if case .laying(let g) = h {
                let i = AppModel.BuildItem.ground(g)
                Thumb(image: Thumbs.ground(g)).frame(width: 52, height: 36)
                VStack(alignment: .leading, spacing: 3) { Text(i.name).font(Craft.font(15)).inked(); Text("Hold the button and draw").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded) }
            } else { Text("Choose the new place").font(Craft.font(15)).inked() }
            if case .placing(let k) = h, !k.isWall, !k.isSingle {
                Toggle("Place several", isOn: $model.placesMany).toggleStyle(.checkbox).font(Craft.font(12.5, .semibold)).help("Keep it in hand after each one. Or hold ⇧ while you click")
            }
            let isDrawn = switch h { case .laying: true; case .placing(let k): k.isWall; default: false }
            if h != .roads { Button(isDrawn ? "Done" : "Put away") { model.letGo() }.buttonStyle(GameButton(rank: isDrawn ? .primary : .secondary)) }
        }
        .board()
    }
    private var elder: some View {
        let a = r.advice, isRoads = model.advisesRoads
        return HStack(spacing: 12) {
            Image(systemName: "lightbulb.fill").foregroundStyle(Tone.warning).accessibilityHidden(true)
            Text(isRoads ? AppModel.roadAdvice : a.text).font(Craft.font(13, .semibold)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            if isRoads { Button("Not now") { model.settings.hasHeardOfRoads = true }.buttonStyle(GameButton()) }
            if isRoads || a.what != .wait { Button("Show me") { model.followAdvice() }.buttonStyle(GameButton(rank: .primary)).help("Show me (E)") }
        }
        .frame(maxWidth: 560).fixedSize(horizontal: false, vertical: true).board().accessibilityElement(children: .contain).accessibilityLabel("The Elder’s advice")
    }
    private var raiders: some View {
        GameDialog(title: "Raiders are at the border", text: "\(HeroWords.with(model.raiderHeroes).map { "They come \($0). " } ?? "")Your village defends itself; you watch. If the Keep holds, the clan gets a gift. If it falls, they take at most a tenth of your stores. Buildings stand again at once.\n\nYour guard: \(GuardWords.now(r))\(r.guards.isEmpty ? "" : " They go out to meet the raiders, and nobody is lost by it.")", token: .defence) {
            Button("Send them away") { model.sendRaidersAway() }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("Let them come") { model.letRaidersCome() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
    private func beasts(_ p: Realm.Prowl) -> some View {
        GameDialog(title: "Beasts at the edge of the woods", text: "\(WildWords.who(p.battle.setup.beasts)).\n\nYour village defends itself; you watch. If the Keep holds, they leave hides and horns behind, which bring coins. If it falls, they eat at most a twentieth of your stores. Buildings stand again at once.\n\nYour guard: \(GuardWords.now(r))", width: 540, token: .defence, faces: BeastFaces(p.battle.setup.beasts)) {
            Button("Send them away") { model.sendBeastsAway() }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("Defend") { model.letBeastsCome() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
    private var welcome: some View {
        GameDialog(title: "Welcome to the Fells", text: "You lead a small clan. Cut stone, gather honey, build round your Keep, and raid thirty villages between the reed shore and the snow. Nobody gets hurt: whoever is beaten runs home, and a raided village stands again at once.", width: 540, token: .village) {
            Button("Look round first") { model.hidesWelcome = true }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("Play the short lesson") { model.startLesson(1) }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
    private func sell(_ b: Building) -> some View {
        let worth = Realm.worth(b)
        return GameDialog(title: "Sell this \(b.kind.name)?", text: "Level \(b.level). You get back half of its plain price: \(AppModel.words(worth)). To have it again you would have to build and raise it anew.", width: 440) {
            Button("Keep it") { model.question = nil }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            Button("Sell it") { model.sell(b.id) }.buttonStyle(GameButton(rank: .danger, size: 14)).keyboardShortcut(.defaultAction)
        }
    }
    private var land: some View {
        let now = r.base.land.count, why = r.whyNotEnlarge
        return GameDialog(title: "More land", text: r.landPrice.map { "Your land is \(now) by \(now) squares. The next strip makes it \(now + 4) by \(now + 4), and costs \($0.stone.formatted()) stone and \($0.honey.formatted()) honey. Everything stays where it is.\(why.map { "\n\n" + $0.text } ?? "")" } ?? "Your land is \(now) by \(now) squares. That is all the land there is. Buildings, walls, troops and the towns of the country can still grow.", width: 480, token: .land) {
            Button(why == nil ? "Not now" : "Close") { model.question = nil }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            if why == nil { Button("Buy the land") { model.buyLand() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction) }
        }
    }
    private var hire: some View {
        let why = r.whyNotHire, next = r.skill + 1 < Realm.skills.count ? Realm.skills[r.skill + 1] : nil
        let skill = "Your crews are \(Realm.skillNames[r.skill].lowercased())" + (r.skill > 0 ? " and need \(8 * r.skill)% less time." : ".") + (next.map { " After \($0 - r.worksDone) more finished works they will be quicker." } ?? "")
        return GameDialog(title: "Building crews", text: (r.crewPrice.map { "You have \(r.crews) crews. Each one raises a building while the others raise theirs. The next one costs \($0.stone.formatted()) stone and \($0.honey.formatted()) honey." } ?? "You have \(r.crews) crews, all there are.") + "\n\n" + skill + (r.crewPrice != nil && why != nil ? "\n\n\(why!.text)" : ""), token: .crews) {
            Button(why == nil ? "Not now" : "Close") { model.question = nil }.buttonStyle(GameButton(size: 14)).keyboardShortcut(.cancelAction)
            if why == nil { Button("Hire a crew") { model.hire() }.buttonStyle(GameButton(rank: .primary, size: 14)).keyboardShortcut(.defaultAction) }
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
                if let job { WorkBar(part: job.part).frame(width: 160); Text("Ready in \(GoodsLine.time(max(1, Int(job.left.rounded(.up)))))").font(Craft.font(12.5, .bold)).monospacedDigit() } else if isTop { Text("Level \(b.level) is the highest. \(b.kind.isSingle ? "Your other buildings, troops and land can still grow." : "You can still build more of these.")").font(Craft.font(12, .bold)).foregroundStyle(Craft.faded).multilineTextAlignment(.trailing).frame(width: 200, alignment: .trailing).fixedSize(horizontal: false, vertical: true) } else {
                    b.kind.price(b.level + 1).view(r, hasTimes: model.settings.hasTimes)
                    Button("Raise to level \(b.level + 1)") { model.raise(b.id) }.buttonStyle(GameButton(rank: .primary, size: 14)).help("Raise it (R)").disabled(why != nil)
                    if let why { Text(why.text).font(Craft.font(11, .semibold)).foregroundStyle(Tone.warning).multilineTextAlignment(.trailing).frame(width: 200, alignment: .trailing).fixedSize(horizontal: false, vertical: true) }
                }
                HStack(spacing: 8) {
                    if b.kind == .green || b.kind == .drill || b.kind == .hut { Button("Troops") { model.panel = .army }.buttonStyle(GameButton()) }
                    if b.kind.way != nil || b.kind == .market { Button("Trade") { model.page = .trade }.buttonStyle(GameButton()) }
                    if [.house, .townhall, .hospital, .school, .well, .park].contains(b.kind) { Button("Village life") { model.panel = .life }.buttonStyle(GameButton()) }
                    if b.kind == .keep, !r.taleBook.isEmpty { Button("Book of tales") { model.panel = .talebook }.buttonStyle(GameButton()) }
                    if b.kind == .guildhall { Button("Heroes") { model.panel = .guild }.buttonStyle(GameButton()) }
                    if b.kind == .beastyard { Button("Companions") { model.panel = .yard }.buttonStyle(GameButton()) }
                    if b.kind == .smithy { Button("Make troops better") { model.panel = .smithy }.buttonStyle(GameButton()) }
                    Button("Move") { model.startMoving(b.id) }.buttonStyle(GameButton()).help("Another place (M)")
                    if b.kind != .keep { Button("Sell") { model.askSell(b.id) }.buttonStyle(GameButton(rank: .danger)).help("Sell it for \(AppModel.words(Realm.worth(b))) (Delete)") }
                }
            }
        }
        .board(20).accessibilityElement(children: .contain)
    }
    private func facts(_ b: Building, _ next: Int?) -> String {
        func to(_ f: (Int) -> Int) -> String { next.map { f($0) != f(b.level) ? "\(f(b.level).formatted()) → \(f($0).formatted())" : f(b.level).formatted() } ?? f(b.level).formatted() }
        let h = "Strength \(to(b.kind.health))"
        if b.kind.isWorld, !b.kind.isDefence, b.kind != .hangar, b.kind != .motorpool {
            let now = switch r.work(b) {
            case .makes(let g, let n): "Makes \(n) \(g.name.lowercased()) a minute. "
            case .lacks(let g): "Waits for \(g.name.lowercased()). \(g.from) "
            case .full(let g): "The stores are full of \(g.name.lowercased()). "
            case .serves: "Enough for \(to(b.kind.serves)) people. "
            case .power: "Gives \(to(b.kind.power)) power. "
            case .noCoal: "Waits for coal. "
            case .homes: "\(to { Kind.homes(.house, $0) }) people live here. "
            case .cut(let w): w.missing + " "
            case .ready: "\(Vehicle(b.kind, b.level)!.name)s on the way: \(r.routes.count { $0.from == b.id }) of \(r.vehicles(b.id)). "
            case .none: switch b.kind { case .warehouse: "Room for \(to { Kind.holdsGoods(.warehouse, $0) }) more of each of the goods. "; case .firehouse: "Raiders take \(8 * b.level)% less. "; case .townhall: "Keeps \(to { 1 + $0 / 2 }) laws. "; default: "" }
            }
            let hands = b.kind.places(b.level)
            return now + (hands > 0 ? "Work for \(to(b.kind.places)). " : "") + h
        }
        return switch b.kind {
        case .quarry: "Brings \(to(Kind.brings)) stone a minute. \(h)"
        case .hive: "Brings \(to(Kind.brings)) honey a minute. \(h)"
        case .keep: "Holds \(to { Kind.holds(.keep, $0) }) of each. \(h)"
        case .stoneyard, .cellar: "Holds \(to { Kind.holds(b.kind, $0) }) more. \(h)"
        case .green: "Room for \(to(Kind.room)) troops. \(h)"
        case .hut: "Room for \(to(Kind.helpRoom)) helps. \(h)"
        case .drill: next.flatMap { n in Troop.allCases.first { $0.yard == n } }.map { "Next: \($0.name). \($0.strong)" } ?? h
        case .hangar, .motorpool: "Against raiders: \(GuardWords.sends(b, next)). \(h)"
        case .smithy: "Makes troops better up to rank \(to { min(Rules.top, $0 + 1) }). \(h)"
        default: "\(b.kind == .sunglass ? "Harm a second, at first" : "Harm a second") \(to(b.kind.harm)). \(h)"
        }
    }
    private var wall: some View {
        let isLive = if case .wall(let s)? = model.picked { r.base.live.contains(s) } else { false }, kind = isLive ? Kind.fence : .wall
        return HStack(spacing: 16) {
            PicturePlate(image: Thumbs.building(kind, r.base.wallLevel), stuff: .stone).frame(width: 76, height: 72)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(kind.name), level \(r.base.wallLevel)").font(Craft.font(18)).inked(); Text("\(r.base.walls.count) pieces. All have the same level.").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded)
                if let w = r.whyNotRaiseWalls { Text(w == .top ? "Level \(r.base.wallLevel) is the highest. You can still set more." : w.text).font(Craft.font(11, .semibold)).foregroundStyle(w == .top ? Craft.faded : Tone.warning) } else { r.wallPrice.view(r) }
            }
            Button("Raise all walls") { model.raiseWalls() }.buttonStyle(GameButton(rank: .primary)).disabled(r.whyNotRaiseWalls != nil)
            Button("Set more") { model.choose(kind) }.buttonStyle(GameButton())
            Button("Sell this one for \(AppModel.words(Purse(stone: kind.price(1).stone, honey: kind.price(1).honey)))") { model.takeWall() }.buttonStyle(GameButton(rank: .danger))
        }
        .board(20).accessibilityElement(children: .contain)
    }
}

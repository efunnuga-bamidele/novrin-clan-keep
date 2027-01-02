import KeepCore
import NovrinUI
import SwiftUI

// Travellers at the gate: the card that says so, the page with the tale, and the book of all that were lived.

extension AppModel {
    /// What came of a tale, kept while its page is open.
    struct Told: Equatable { let tale: Tale, end: String, terms: String }

    /// A traveller waits, and nothing else is going on. The card waits as long as the player likes.
    var showsTraveller: Bool { realm.tales?.waiting != nil && fight == nil && panel == nil && picked == nil && hand == nil && plan == nil && question == nil && !isWarned && !showsWelcome }
    func hearTale() { guard showsTraveller else { return }; panel = .tale; sound(.tap); if let t = realm.tales?.waiting { announce("\(t.tale.title). \(t.tale.text)") } }
    /// One more second in which somebody plays.
    func wander() {
        guard realm.wander(1) else { return }
        saveSoon()
        if let t = realm.tales?.waiting { announce("A traveller waits at the gate: \(t.tale.title).") }
    }
    static func spoken(_ n: Int, of t: Realm.Tales.Waiting, _ r: Realm) -> String { [t.tale.ways[n].title + ".", t.tale.ways[n].terms(keep: t.keep), r.whyNotChoose(n)?.text].compactMap { $0 }.joined(separator: " ") }

    func takeWay(_ n: Int) {
        guard !isDeciding, fight == nil, let t = realm.tales?.waiting, t.tale.ways.indices.contains(n) else { return }
        if let r = realm.whyNotChoose(n) { say(r.text, .no); return }
        let way = t.tale.ways[n], end = Told(tale: t.tale, end: way.end, terms: way.terms(keep: t.keep))
        guard case .bout? = way.extra else {
            if attempt(.done, { try realm.choose(n) }) { told = end; announce(way.end) }
            return
        }
        // The fight is worked out beside the main thread. The clock of the village waits for it, and then catches up
        isDeciding = true
        let before = realm
        Task { [weak self] in
            let after = await Task.detached(priority: .userInitiated) { () -> (Realm, Replay, Battle)? in
                var r = before
                guard let f = try? r.choose(n) else { return nil }
                return (r, f, f.battle(at: f.step))
            }.value
            guard let self else { return }
            isDeciding = false
            guard let (r, whole, last) = after, panel == .tale, fight == nil else { return }
            // Something was done meanwhile: once more, with the village as it is now
            guard realm == before else { takeWay(n); return }
            realm = r
            told = end
            saveSoon()
            open(Fight(.defence, page: .village, title: t.tale.title, replay: whole, end: last))
            sound(.horn)
        }
    }

    // MARK: The feast of the season

    func bring(toFeast n: Int) {
        let had = realm.feast?.done[n] ?? 0
        guard realm.bring(toFeast: n) > 0 else { say("There is nothing to bring yet.", .no); return }
        sound(.done); saveSoon(); refresh()
        if let f = realm.feast { announce("\(f.done[n] - had) brought. \(f.done[n]) of \(f.goals[n]).") }
    }
    func claimFeast(_ n: Int) {
        guard let gift = realm.feast?.gifts[n], realm.claimFeast(n) else { return }
        saveSoon(); refresh()
        say("A gift of the feast: \(gift.text).", .done)
    }
}

/// A sheet of old paper.
struct Parchment: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(RadialGradient(colors: [Color(hex: 0xFBF1D9), Color(hex: 0xF0DDB2), Color(hex: 0xD6B57C)], center: .center, startRadius: 60, endRadius: 620))
            .overlay { RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color(hex: 0x8A5F2C), lineWidth: 2) }
            .overlay { RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color(hex: 0x8A5F2C, opacity: 0.45), lineWidth: 1).padding(6) }
            .accessibilityHidden(true)
    }
}

/// A picture for a tale, put together from what the game has.
struct TaleScene: View {
    let tale: Tale
    enum Air { case day, dusk, night, rain }
    /// Where it stands: the middle and the foot, and its height, as shares of the picture.
    struct Prop { let image: Wish, x: Double, foot: Double, high: Double }
    private static func thing(_ n: String) -> Wish { Thumbs.art("tale \(n)", n, 3, in: CGSize(width: 440, height: 440)) }
    private static func folkOf(_ n: Int) -> Wish { thing("folk\(n)-front-stand") }
    static func air(_ t: Tale) -> Air {
        switch t { case .fallingStar, .doorInTheRuin: .night; case .witchInTheWood, .wolfWager, .oldSoldier, .wizardReturns: .dusk; case .cubAtTheGate: .rain; default: .day }
    }
    static func props(_ t: Tale) -> [Prop] {
        func p(_ w: Wish, _ x: Double, _ foot: Double, _ high: Double) -> Prop { Prop(image: w, x: x, foot: foot, high: high < 0.35 && w.key.contains("folk") ? high * 1.35 : high * 1.06) }
        let oak = thing("vale.oak0"), birch = thing("vale.birch1"), fir = thing("fells.fir0"), fir2 = thing("fells.fir1"), bush = thing("vale.bush0"), rock = thing("vale.rock0"), dolmen = thing("moor.dolmen0")
        let house = Thumbs.building(.house, 3), tower = Thumbs.building(.nest, 3), hive = Thumbs.building(.hive, 3)
        switch t {
        case .lostWizard: return [p(tower, 0.2, 0.74, 0.5), p(oak, 0.85, 0.72, 0.5), p(Thumbs.hero(.mage), 0.52, 0.96, 0.72), p(bush, 0.82, 0.93, 0.16)]
        case .wizardReturns: return [p(house, 0.8, 0.74, 0.46), p(birch, 0.13, 0.74, 0.5), p(Thumbs.hero(.mage), 0.46, 0.96, 0.72), p(folkOf(1), 0.77, 0.95, 0.3)]
        case .witchInTheWood: return [p(fir, 0.12, 0.76, 0.62), p(fir2, 0.33, 0.68, 0.48), p(fir, 0.88, 0.78, 0.64), p(Thumbs.hero(.witch), 0.56, 0.96, 0.7), p(thing("vale.stump0"), 0.24, 0.92, 0.16)]
        case .tourney: return [p(Thumbs.building(.keep, 5), 0.5, 0.66, 0.5), p(Thumbs.hero(.knight), 0.25, 0.97, 0.66), p(Thumbs.hero(.paladin), 0.75, 0.97, 0.66)]
        case .merchantOfWonders: return [p(Thumbs.building(.market, 3), 0.7, 0.76, 0.5), p(thing("waggon-front"), 0.32, 0.93, 0.42), p(folkOf(2), 0.62, 0.95, 0.32), p(folkOf(1), 0.8, 0.96, 0.3)]
        case .dragonsEgg: return [p(birch, 0.14, 0.74, 0.56), p(bush, 0.86, 0.78, 0.2), p(folkOf(1), 0.23, 0.94, 0.32), p(folkOf(2), 0.79, 0.95, 0.32)]
        case .hatchling: return [p(house, 0.16, 0.74, 0.46), p(Thumbs.troop(.dragon), 0.58, 0.95, 0.6), p(folkOf(1), 0.22, 0.95, 0.32)]
        case .fallingStar: return [p(Thumbs.building(.orchard, 3), 0.2, 0.78, 0.42), p(oak, 0.88, 0.74, 0.5), p(folkOf(2), 0.27, 0.96, 0.3)]
        case .oldRuin: return [p(dolmen, 0.5, 0.82, 0.48), p(thing("moor.stone0"), 0.18, 0.84, 0.28), p(bush, 0.85, 0.8, 0.22), p(rock, 0.78, 0.94, 0.16), p(folkOf(1), 0.3, 0.96, 0.3)]
        case .doorInTheRuin: return [p(dolmen, 0.48, 0.84, 0.58), p(thing("vale.flower0"), 0.2, 0.93, 0.16), p(thing("vale.flower1"), 0.72, 0.95, 0.16), p(thing("moor.stone1"), 0.88, 0.82, 0.26)]
        case .cubAtTheGate: return [p(tower, 0.16, 0.78, 0.56), p(tower, 0.84, 0.78, 0.56), p(Thumbs.troop(.wolf), 0.5, 0.94, 0.42)]
        case .minstrels: return [p(thing("waggon-front"), 0.77, 0.8, 0.36), p(Thumbs.hero(.bard), 0.42, 0.96, 0.68), p(folkOf(1), 0.15, 0.94, 0.32), p(folkOf(2), 0.8, 0.97, 0.3)]
        case .beekeeper: return [p(hive, 0.22, 0.8, 0.44), p(oak, 0.87, 0.74, 0.5), p(folkOf(2), 0.56, 0.94, 0.42), p(thing("vale.flower0"), 0.8, 0.94, 0.15)]
        case .wolfWager: return [p(fir, 0.1, 0.74, 0.56), p(fir2, 0.9, 0.74, 0.56), p(folkOf(1), 0.24, 0.94, 0.34), p(folkOf(2), 0.36, 0.96, 0.34), p(Thumbs.troop(.wolf), 0.62, 0.9, 0.34), p(Thumbs.troop(.wolf), 0.8, 0.97, 0.38)]
        case .riddlingTroll: return [p(rock, 0.14, 0.8, 0.24), p(fir, 0.88, 0.76, 0.56), p(Thumbs.troop(.troll), 0.5, 0.95, 0.68)]
        case .clockmaker: return [p(Thumbs.building(.smithy, 3), 0.24, 0.78, 0.48), p(folkOf(2), 0.52, 0.95, 0.38), p(Thumbs.troop(.magpie), 0.77, 0.66, 0.34)]
        case .honeyBear: return [p(hive, 0.2, 0.78, 0.42), p(hive, 0.85, 0.76, 0.38), p(Thumbs.troop(.bear), 0.52, 0.96, 0.56)]
        case .weatherWife: return [p(Thumbs.building(.turbine, 1), 0.82, 0.74, 0.6), p(Thumbs.hero(.frost), 0.42, 0.96, 0.72), p(bush, 0.12, 0.86, 0.2)]
        case .oldSoldier: return [p(house, 0.2, 0.76, 0.48), p(Thumbs.troop(.spear), 0.55, 0.95, 0.52), p(folkOf(1), 0.8, 0.95, 0.32), p(thing("vale.log0"), 0.3, 0.93, 0.13)]
        }
    }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .topLeading) {
                Canvas { c, s in Self.paint(&c, s, tale) }
                // Far trees, so that no scene stands in the open
                ForEach(0..<5, id: \.self) { n in Thumb(image: Self.thing(n % 2 == 0 ? "vale.oak1" : "vale.birch0")).frame(height: h * (n % 2 == 0 ? 0.24 : 0.2)).opacity(0.85).position(x: w * [0.03, 0.27, 0.46, 0.68, 0.96][n], y: h * [0.5, 0.45, 0.5, 0.53, 0.5][n]) }
                ForEach(Array(Self.props(tale).enumerated()), id: \.offset) { _, p in
                    Ellipse().fill(.black.opacity(0.2)).frame(width: p.high * h * 0.6, height: p.high * h * 0.1).position(x: p.x * w, y: p.foot * h - p.high * h * 0.07)
                    Thumb(image: p.image).frame(maxWidth: w * 0.62).frame(height: p.high * h).position(x: p.x * w, y: (p.foot - p.high / 2) * h)
                }
                Canvas { c, s in Self.paintOver(&c, s, tale) }
            }
        }
        .clipShape(.rect(cornerRadius: 8)).overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Color(hex: 0x6B4520), lineWidth: 2.5) }
        .accessibilityHidden(true)
    }
    private static func paint(_ c: inout GraphicsContext, _ s: CGSize, _ t: Tale) {
        let (top, low, far, near): (UInt32, UInt32, UInt32, UInt32) = switch air(t) {
        case .day: (0x7FC3DC, 0xF6EBC4, 0x9CC07A, 0x7FAE55)
        case .dusk: (0x58557F, 0xF2B277, 0x7C8A5C, 0x66783F)
        case .night: (0x101A3D, 0x3F5485, 0x33524F, 0x29463B)
        case .rain: (0x61727F, 0xB7C0BC, 0x7F9677, 0x67835A)
        }
        c.fill(Path(CGRect(origin: .zero, size: s)), with: .linearGradient(Gradient(colors: [Color(hex: top), Color(hex: low)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: s.height * 0.62)))
        if air(t) == .night { for n in 0..<34 { let x = Double(n * 73 % 101) / 101 * s.width, y = Double(n * 37 % 53) / 53 * s.height * 0.5, d = n % 5 == 0 ? 2.6 : 1.5; c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(.white.opacity(0.8))) } }
        func hill(_ y: Double, _ bend: Double, _ k: UInt32) {
            c.fill(Path { p in p.move(to: CGPoint(x: 0, y: y * s.height)); p.addCurve(to: CGPoint(x: s.width, y: y * s.height), control1: CGPoint(x: s.width * 0.3, y: (y - bend) * s.height), control2: CGPoint(x: s.width * 0.7, y: (y + bend) * s.height)); p.addLine(to: CGPoint(x: s.width, y: s.height)); p.addLine(to: CGPoint(x: 0, y: s.height)); p.closeSubpath() }, with: .color(Color(hex: k)))
        }
        hill(0.56, 0.14, far); hill(0.68, -0.07, near)
    }
    /// What the game has no picture of: an egg, a star, the rain.
    private static func paintOver(_ c: inout GraphicsContext, _ s: CGSize, _ t: Tale) {
        let w = s.width, h = s.height
        switch t {
        case .dragonsEgg:
            let egg = CGRect(x: w * 0.5 - h * 0.17, y: h * 0.48, width: h * 0.34, height: h * 0.44)
            c.fill(Path(ellipseIn: CGRect(x: egg.minX - h * 0.08, y: egg.maxY - h * 0.09, width: egg.width + h * 0.16, height: h * 0.14)), with: .color(Color(hex: 0xC99B45)))
            let shell = Path { p in p.move(to: CGPoint(x: egg.midX, y: egg.minY)); p.addCurve(to: CGPoint(x: egg.midX, y: egg.maxY), control1: CGPoint(x: egg.maxX + h * 0.02, y: egg.minY + h * 0.06), control2: CGPoint(x: egg.maxX + h * 0.07, y: egg.maxY)); p.addCurve(to: CGPoint(x: egg.midX, y: egg.minY), control1: CGPoint(x: egg.minX - h * 0.07, y: egg.maxY), control2: CGPoint(x: egg.minX - h * 0.02, y: egg.minY + h * 0.06)) }
            c.fill(shell, with: .radialGradient(Gradient(colors: [Color(hex: 0xFFF0C9), Color(hex: 0xE08D55), Color(hex: 0x8E3B33)]), center: CGPoint(x: egg.midX - h * 0.06, y: egg.minY + h * 0.14), startRadius: 2, endRadius: h * 0.36))
            for (x, y, r) in [(-0.06, 0.16, 0.022), (0.07, 0.13, 0.016), (0.02, 0.25, 0.028), (-0.09, 0.3, 0.018), (0.1, 0.31, 0.022)] { c.fill(Path(ellipseIn: CGRect(x: egg.midX + (x - r) * h, y: egg.minY + (y - r) * h, width: 2 * r * h, height: 2 * r * h)), with: .color(Color(hex: 0x6E2A2A, opacity: 0.55))) }
            c.stroke(shell, with: .color(Craft.ink.opacity(0.7)), lineWidth: 1.5)
        case .fallingStar:
            let m = CGPoint(x: w * 0.56, y: h * 0.8)
            c.fill(Path { p in p.addLines([CGPoint(x: w * 0.97, y: 0), CGPoint(x: m.x + 9, y: m.y), CGPoint(x: m.x - 7, y: m.y - 6)]); p.closeSubpath() }, with: .linearGradient(Gradient(colors: [.clear, Color(hex: 0xBFE6FF, opacity: 0.6)]), startPoint: CGPoint(x: w * 0.97, y: 0), endPoint: m))
            c.fill(Path(ellipseIn: CGRect(x: m.x - h * 0.4, y: m.y - h * 0.4, width: h * 0.8, height: h * 0.8)), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFF3B0, opacity: 0.75), .clear]), center: m, startRadius: 0, endRadius: h * 0.4))
            let star = Path { p in p.addLines((0..<10).map { let a = Double($0) * .pi / 5 - .pi / 2, r = $0 % 2 == 0 ? h * 0.13 : h * 0.058; return CGPoint(x: m.x + cos(a) * r, y: m.y + sin(a) * r) }); p.closeSubpath() }
            c.fill(star, with: .color(Color(hex: 0xFFE27A))); c.stroke(star, with: .color(Color(hex: 0xB8741A)), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
        case .doorInTheRuin:
            let m = CGPoint(x: w * 0.48, y: h * 0.72)
            c.fill(Path(ellipseIn: CGRect(x: m.x - h * 0.3, y: m.y - h * 0.3, width: h * 0.6, height: h * 0.6)), with: .radialGradient(Gradient(colors: [Color(hex: 0xC9FFE0, opacity: 0.7), .clear]), center: m, startRadius: 0, endRadius: h * 0.3))
        case .cubAtTheGate:
            for n in 0..<70 { let x = Double(n * 61 % 97) / 97 * w, y = Double(n * 43 % 89) / 89 * h; c.stroke(Path { p in p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x - 3, y: y + 12)) }, with: .color(.white.opacity(0.4)), lineWidth: 1) }
        default: break
        }
    }
}

/// Small and at the side: somebody is at the gate, and has time.
struct TravellerCard: View {
    let model: AppModel
    var body: some View {
        if model.showsTraveller, let t = model.realm.tales?.waiting {
            VStack(spacing: 8) {
                TaleScene(tale: t.tale).frame(width: 156, height: 92)
                VStack(spacing: 1) { Text("A traveller at the gate").font(Craft.font(10.5, .bold)).foregroundStyle(Color(hex: 0xFFE2A0)); Text(t.tale.title).font(Craft.font(13.5)).inked().multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true) }.frame(width: 156)
                Button("Hear the tale") { model.hearTale() }.buttonStyle(GameButton(rank: .primary, size: 12.5)).keyboardShortcut("j", modifiers: []).help("Hear the tale (J). There is no hurry")
            }
            .board().padding(12).accessibilityElement(children: .contain).transition(.opacity)
        }
    }
}

/// The tale that waits with its ways on, or what came of it.
struct TalePage: View {
    let model: AppModel
    var body: some View {
        GeometryReader { g in
            GamePanel(title: title, close: { model.panel = nil }) {
                Group { if let t = model.told { after(t, g.size) } else if let t = model.realm.tales?.waiting { before(t, g.size) } }
                    .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 10)
            }
            .frame(width: min(940, g.size.width - 12)).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    private var title: String { model.told?.tale.title ?? model.realm.tales?.waiting?.tale.title ?? "A Tale" }
    private func sheet(_ t: Tale, _ s: CGSize, _ text: String, _ more: some View) -> some View {
        let high = min(250, max(150, s.height - 270))
        return HStack(alignment: .center, spacing: 20) {
            TaleScene(tale: t).frame(width: high * 1.45, height: high)
            VStack(alignment: .leading, spacing: 10) {
                Text(text).font(.system(size: s.height > 600 ? 19 : 17, weight: .medium, design: .serif)).lineSpacing(3).foregroundStyle(Craft.ink).fixedSize(horizontal: false, vertical: true)
                more
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16).background(Parchment())
    }
    private func before(_ t: Realm.Tales.Waiting, _ s: CGSize) -> some View {
        VStack(spacing: 10) {
            sheet(t.tale, s, t.tale.text, EmptyView())
            HStack(spacing: 10) { ForEach(t.tale.ways.indices, id: \.self) { way($0, t) } }.fixedSize(horizontal: false, vertical: true)
            Text(model.isDeciding ? "Everybody gets ready…" : "The traveller has time. Close the page to think it over.").font(Craft.font(12, .semibold)).foregroundStyle(Craft.paper)
        }
    }
    private func way(_ n: Int, _ t: Realm.Tales.Waiting) -> some View {
        let w = t.tale.ways[n], why = model.realm.whyNotChoose(n), isOn = model.row(in: .tale) == n
        return Button { model.takeWay(n) } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .top, spacing: 8) {
                    Text("\(n + 1)").font(Craft.font(13)).foregroundStyle(Craft.ink).frame(width: 22, height: 22).background(Craft.gold, in: .circle)
                    Text(w.title).font(Craft.font(14.5)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                }
                Text(w.terms(keep: t.keep)).font(Craft.font(12, .semibold)).foregroundStyle(Craft.paper).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if let why { Label(why.text, systemImage: "lock.fill").font(Craft.font(11.5, .bold)).foregroundStyle(Color(hex: 0xFFC9A0)).fixedSize(horizontal: false, vertical: true) }
            }
            .multilineTextAlignment(.leading).padding(12).padding(.bottom, 4).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Carved(stuff: why == nil ? .teal : .slate, corner: 13, isGilded: true))
            .overlay { if isOn { RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(.white, lineWidth: 3) } }
            .contentShape(.rect)
        }
        .buttonStyle(CardStyle()).disabled(model.isDeciding).accessibilityLabel(AppModel.spoken(n, of: t, model.realm)).onHover { if $0 { model.point(at: n, in: .tale) } }
    }
    private func after(_ t: AppModel.Told, _ s: CGSize) -> some View {
        VStack(spacing: 12) {
            sheet(t.tale, s, t.end, Text(t.terms).font(Craft.font(12.5, .bold)).foregroundStyle(Craft.umber).fixedSize(horizontal: false, vertical: true))
            HStack(spacing: 12) {
                Button("Book of tales") { model.panel = .talebook }.buttonStyle(GameButton(size: 14))
                Button("Back to the village") { model.panel = nil }.buttonStyle(GameButton(rank: .primary, size: 14))
            }
        }
    }
}

/// Every tale that was lived, the newest first: the list on the left page, the tale on the right one.
struct TaleBook: View {
    let model: AppModel
    var body: some View {
        let all = Array(model.realm.taleBook.reversed()), n = min(model.row(in: .talebook) ?? 0, max(0, all.count - 1))
        GeometryReader { g in
            GamePanel(title: "Book of Tales", close: { model.panel = nil }) {
                Group {
                    if all.isEmpty {
                        Text("Nobody has come by yet. Travellers find the gate by themselves, while you play.").font(.system(size: 17, design: .serif)).foregroundStyle(Craft.ink).padding(40).frame(maxWidth: .infinity, maxHeight: .infinity).background(Parchment())
                    } else {
                        HStack(spacing: 4) {
                            ScrollViewReader { to in
                                ScrollView { LazyVStack(spacing: 2) { ForEach(all.indices, id: \.self) { entry($0, all[$0], isOn: $0 == n) } }.padding(12) }
                                    .onChange(of: n) { _, k in to.scrollTo(k) }
                            }
                            .frame(width: 270).background(Parchment())
                            page(all[n], g.size).frame(maxWidth: .infinity, maxHeight: .infinity).background(Parchment())
                        }
                    }
                }
                .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 10)
            }
            .frame(width: min(940, g.size.width - 12), height: min(620, g.size.height - 12)).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    private func entry(_ n: Int, _ p: Realm.Tales.Page, isOn: Bool) -> some View {
        Button { model.point(at: n, in: .talebook) } label: {
            VStack(alignment: .leading, spacing: 1) { Text(p.tale.title).font(.system(size: 14, weight: .semibold, design: .serif)); Text(Season.allCases[p.season % 4].name).font(Craft.font(11, .semibold)).opacity(0.75) }
                .foregroundStyle(Craft.ink).padding(.horizontal, 10).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
                .background(isOn ? Color(hex: 0xB98A3E, opacity: 0.38) : .clear, in: .rect(cornerRadius: 7)).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
    }
    private func page(_ p: Realm.Tales.Page, _ s: CGSize) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 16) {
                    TaleScene(tale: p.tale).frame(width: s.height > 600 ? 330 : 236, height: s.height > 600 ? 228 : 163)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(p.tale.title).font(.system(size: 22, weight: .bold, design: .serif)).accessibilityAddTraits(.isHeader)
                        Text(Season.allCases[p.season % 4].name).font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.umber)
                    }
                }
                Text(p.tale.text)
                Text(p.chosen.title).italic().foregroundStyle(Color(hex: 0x17645A)).fontWeight(.semibold)
                Text(p.chosen.end)
            }
            .font(.system(size: 14.5, weight: .medium, design: .serif)).lineSpacing(2).foregroundStyle(Craft.ink).fixedSize(horizontal: false, vertical: true).padding(18)
        }
    }
}

import KeepCore
import NovrinUI
import SwiftUI

// What the village is beyond its walls: life at home, the Market and its roads, and the country.

/// People, joy, pace, power and coins, over the field. Leads to the panel about them.
struct LifeStrip: View {
    let model: AppModel
    private var r: Realm { model.realm }
    /// A fortress without people has nothing to show here.
    static func isNeeded(_ r: Realm) -> Bool { r.age > .fortress || r.coins > 0 || r.base.buildings.contains { $0.kind.isWorld } }
    var body: some View {
        let p = r.power
        Button { model.panel = .life } label: {
            HStack(spacing: 11) {
                one(.people, "\(r.people)/\(r.homes)"); one(.joy, "\(r.joy)"); one(.speed, "\(r.pace)%")
                if p.made > 0 { one(.power, "\(p.made)/\(p.used)") }
                one(.coin, r.coins.formatted())
            }
            .padding(.horizontal, 13).frame(height: 34).background(Craft.ink.opacity(0.78), in: .capsule).overlay { Capsule().strokeBorder(Craft.gold, lineWidth: 1.5) }.contentShape(.capsule)
        }
        .buttonStyle(.plain).help("Life in your \(r.age.name.lowercased()) (V)")
        .accessibilityLabel("Village life. \(r.people) of \(r.homes) people, joy \(r.joy), work at \(r.pace) percent, \(r.coins) coins")
    }
    private func one(_ t: Token, _ text: String) -> some View { HStack(spacing: 4) { TokenArt(token: t).frame(width: 20, height: 20); Text(text).font(Craft.font(13)).monospacedDigit().foregroundStyle(.white).fixedSize() } }
}

/// Why people are as glad and as quick as they are, what the next age needs, and the laws.
struct LifePanel: View {
    let model: AppModel
    private var r: Realm { model.realm }
    var body: some View {
        GeometryReader { g in
            GamePanel(title: "Life in your \(r.age.name)", close: { model.panel = nil }) {
                ScrollView {
                    VStack(spacing: 10) {
                        HStack(alignment: .top, spacing: 10) {
                            causes("Joy", "\(r.joy) of 100", r.joyCauses)
                            VStack(spacing: 10) { causes("How fast work is done", "\(r.pace)%", r.paceCauses); homes }
                            VStack(spacing: 10) { age; laws }
                        }
                        stores
                    }
                    .padding(.horizontal, 14).padding(.top, 4).padding(.bottom, 12)
                }
                .scrollBounceBehavior(.basedOnSize).frame(maxHeight: g.size.height - 74).fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: min(1100, g.size.width)).frame(maxWidth: .infinity)
        }
    }
    private func box<C: View>(_ title: String, _ value: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack { Text(title).font(Craft.font(15)).inked().accessibilityAddTraits(.isHeader); Spacer(minLength: 4); Text(value).font(Craft.font(14)).monospacedDigit().foregroundStyle(Color(hex: 0xFFE2A0)) }
            content()
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .topLeading).hollow()
    }
    private func causes(_ title: String, _ value: String, _ all: [Realm.Cause]) -> some View {
        box(title, value) {
            ForEach(all) { c in
                VStack(alignment: .leading, spacing: 2) {
                    HStack { Text(c.name); Spacer(minLength: 4); Text("\(c.has) of \(c.most)").monospacedDigit().foregroundStyle(c.has == c.most ? Color(hex: 0x8FE3A0) : Craft.paper) }.font(Craft.font(12, .bold))
                    if c.has < c.most { Text(c.help).font(Craft.font(11, .semibold)).foregroundStyle(Craft.faded).fixedSize(horizontal: false, vertical: true) }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
    private var homes: some View {
        let food = Double(r.hungerTenths) / 10
        return box("People", "\(r.people) of \(r.homes)") {
            Text("There is work for \(r.workPlaces). They eat \(food.formatted(.number.precision(.fractionLength(0...1)))) meals a minute." + (r.people < r.homes ? r.isFed ? " New people are coming." : " More will come when there is food for all." : " Every home is taken."))
                .font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded).fixedSize(horizontal: false, vertical: true)
        }
    }
    private var age: some View {
        box(r.age.next.map { "On the way to a \($0.name)" } ?? "A Country", r.age.next.map { "+\($0.gift.formatted()) coins" } ?? "") {
            if let a = r.age.next {
                ForEach(r.needs(a)) { n in
                    HStack(spacing: 6) {
                        Image(systemName: n.isMet ? "checkmark.circle.fill" : "circle").foregroundStyle(n.isMet ? Color(hex: 0x8FE3A0) : Craft.faded).accessibilityLabel(n.isMet ? "Done" : "Missing")
                        Text(n.text); Spacer(minLength: 4); if n.of > 1 { Text("\(min(n.has, n.of)) of \(n.of)").monospacedDigit() }
                    }
                    .font(Craft.font(12, .bold)).accessibilityElement(children: .combine)
                }
            } else { Text("From a fortress to a country. \(r.allPeople.formatted()) people live in it.").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded) }
        }
    }
    private var laws: some View {
        box("Laws", "\(r.laws.count) of \(r.lawRoom)") {
            if r.lawRoom == 0 { Text("A Town Hall keeps the laws of your country.").font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded) } else {
                ForEach(Law.allCases, id: \.self) { l in
                    let isOn = r.laws.contains(l)
                    Button { model.toggle(l) } label: {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: isOn ? "checkmark.square.fill" : "square").foregroundStyle(isOn ? Color(hex: 0xFFD56B) : Craft.faded)
                            VStack(alignment: .leading, spacing: 0) { Text(l.name).font(Craft.font(12, .bold)); Text(l.about).font(Craft.font(10.5, .semibold)).foregroundStyle(Craft.faded).fixedSize(horizontal: false, vertical: true) }
                            Spacer(minLength: 0)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : []).disabled(!isOn && r.laws.count >= r.lawRoom).opacity(!isOn && r.laws.count >= r.lawRoom ? 0.55 : 1)
                }
            }
        }
    }
    private var stores: some View {
        box("Goods in store", "room for \(r.goodsRoom) of each") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 9), spacing: 6) {
                ForEach(Goods.allCases, id: \.self) { g in
                    HStack(spacing: 4) { GoodsIcon(goods: g).frame(width: 24, height: 24); VStack(alignment: .leading, spacing: 0) { Text("\(r.have(g))").font(Craft.font(13)).monospacedDigit(); Text(g.name).font(Craft.font(10, .semibold)).foregroundStyle(Craft.faded) }; Spacer(minLength: 0) }
                        .opacity(r.have(g) == 0 ? 0.55 : 1).help(g.from).accessibilityElement(children: .ignore).accessibilityLabel("\(g.name): \(r.have(g)). \(g.from)")
                }
            }
        }
    }
}

// MARK: Trade

struct TradePage: View {
    let model: AppModel
    @State private var from: Int?
    @State private var village = 1
    @State private var gives = Goods.wood
    @State private var wants: Goods?
    private var r: Realm { model.realm }
    private var senders: [Building] { r.base.buildings.filter { $0.kind.way != nil } }
    var body: some View {
        GamePage(title: "Trade", note: "\(r.coins.formatted()) coins. The Market brings \(r.coinFlow) a minute.") {
            SteadyScroll(margin: 14) { width in
                HStack(alignment: .top, spacing: 12) { market.frame(width: (width - 12) * 0.54); roads.frame(width: (width - 12) * 0.46) }.padding(.top, 2)
            }
        }
    }
    private func small(_ text: String) -> some View { Text(text).font(Craft.font(12, .semibold)).foregroundStyle(Craft.faded).fixedSize(horizontal: false, vertical: true) }
    private var market: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("The Market").font(Craft.font(18)).inked().accessibilityAddTraits(.isHeader)
            small(r.level(.market) == 0 ? "Build a Market to sell and buy here." : "The more you sell at once, the less the next ones bring. It passes after some minutes.")
            ForEach(Goods.allCases, id: \.self, content: row)
        }
        .padding(13).frame(maxWidth: .infinity, alignment: .topLeading).hollow()
    }
    private func row(_ g: Goods) -> some View {
        let have = r.have(g), mood = r.mood(g), n = min(10, max(1, have))
        return HStack(spacing: 7) {
            GoodsIcon(goods: g).frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 0) {
                Text(g.name).font(Craft.font(13)); Text("\(have) of \(r.goodsRoom)" + (r.flow(g) > 0 ? ", +\(r.flow(g)) a minute" : "")).font(Craft.font(10.5, .semibold)).monospacedDigit().foregroundStyle(Craft.faded).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 2)
            if mood != 0 { Text("\(mood > 0 ? "+" : "−")\(abs(mood))%").font(Craft.font(11)).monospacedDigit().foregroundStyle(mood > 0 ? Color(hex: 0x8FE3A0) : Tone.warning) }
            Button("Sell \(n) for \(r.pays(g, n))") { model.sell(g, n) }.buttonStyle(GameButton(size: 11.5)).disabled(r.whyNotSell(g, n) != nil).help(r.whyNotSell(g, n)?.text ?? "Sell \(n)").accessibilityLabel("Sell \(n) \(g.name.lowercased()) for \(r.pays(g, n)) coins")
            Button("Buy 10 for \(r.asks(g, 10))") { model.buy(g, 10) }.buttonStyle(GameButton(size: 11.5)).disabled(r.whyNotBuy(g, 10) != nil).help(r.whyNotBuy(g, 10)?.text ?? "Buy 10").accessibilityLabel("Buy 10 \(g.name.lowercased()) for \(r.asks(g, 10)) coins")
        }
        .frame(height: 36)
    }

    // MARK: Routes

    private var roads: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("On the way").font(Craft.font(18)).inked().accessibilityAddTraits(.isHeader)
            if senders.isEmpty { small("Carts, boats, trains and aircraft carry goods to villages you have beaten, and come back with coins or with other goods. Build a Depot, a Harbour, a Railway Station or an Airport.") }
            else if !(1...Campaign.villages.count).contains(where: { r.starCount($0) > 0 }) { small("Beat a village first. Then you can trade with it.") }
            else { composer }
            ForEach(r.routes, content: route)
        }
        .padding(13).frame(maxWidth: .infinity, alignment: .topLeading).hollow()
    }
    private func picker(_ title: String, _ now: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack { Text(title).font(Craft.font(12, .bold)).foregroundStyle(Craft.faded).frame(width: 56, alignment: .leading); Menu { content() } label: { Text(now).font(Craft.font(12.5, .bold)).lineLimit(1) }.menuStyle(.button).buttonStyle(GameButton(size: 12)).fixedSize().accessibilityLabel("\(title): \(now)"); Spacer(minLength: 0) }
    }
    private var composer: some View {
        let b = senders.first { $0.id == from } ?? senders[0], v = r.vehicle(b.id)!, known = Campaign.villages.filter { r.starCount($0.id) > 0 }, to = known.first { $0.id == village } ?? known[0]
        let brings = wants == gives ? nil : wants, why = r.whyNotSend(from: b.id, to: to.id, gives, for: brings), gain = r.gain(gives, v.cargo, village: to.id, for: brings)
        return VStack(alignment: .leading, spacing: 7) {
            picker("With", "\(b.kind.name) (\(v.name))") { ForEach(senders) { s in Button("\(s.kind.name), level \(s.level): \(r.routes.count { $0.from == s.id }) of \(r.vehicles(s.id)) on the way") { from = s.id } } }
            picker("To", to.name) { ForEach(known) { k in Button(k.name) { village = k.id } } }
            picker("Carry", gives.name) { ForEach(Goods.allCases, id: \.self) { g in Button("\(g.name) (\(r.have(g)))") { gives = g } } }
            picker("Bring", brings?.name ?? "Coins") { Button("Coins") { wants = nil }; ForEach(Goods.allCases.filter { $0 != gives }, id: \.self) { g in Button(g.name) { wants = g } } }
            small("\(to.name) pays double for \(to.wants.map { $0.name.lowercased() }.joined(separator: " and ")), and has \(to.offers.map { $0.name.lowercased() }.joined(separator: " and ")) cheaply.")
            Text("\(v.cargo) \(gives.name.lowercased()) bring \(gain.formatted()) \(brings?.name.lowercased() ?? "coins") every \(GoodsLine.time(r.journey(from: b.id, to: to.id))).").font(Craft.font(12.5, .bold)).foregroundStyle(Color(hex: 0xFFE2A0)).fixedSize(horizontal: false, vertical: true)
            if let why { Text(why.text).font(Craft.font(11.5, .semibold)).foregroundStyle(Tone.warning).fixedSize(horizontal: false, vertical: true) }
            Button("Send it") { model.send(from: b.id, to: to.id, gives, for: brings) }.buttonStyle(GameButton(rank: .primary, size: 13)).disabled(why != nil)
        }
    }
    private func route(_ t: Route) -> some View {
        let v = r.vehicle(t.from), name = Campaign.villages[t.village - 1].name
        return HStack(spacing: 8) {
            GoodsIcon(goods: t.gives).frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text("\(v?.name ?? "") to \(name)").font(Craft.font(12.5)).lineLimit(1)
                if t.isAway { WorkBar(part: t.part, name: name).frame(height: 12) } else { small(r.isFull(t) ? "Waits for room for \(t.wants?.name.lowercased() ?? "coins")" : "Waits for \(v?.cargo ?? 0) \(t.gives.name.lowercased())") }
            }
            if let w = t.wants { GoodsIcon(goods: w).frame(width: 26, height: 26) } else { TokenArt(token: .coin).frame(width: 26, height: 26) }
            Button("Stop") { model.stop(t) }.buttonStyle(GameButton(size: 11.5)).help("What is on the way comes back")
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: The country

struct CountryPage: View {
    let model: AppModel
    @State private var chosen = Site.woodham
    private var r: Realm { model.realm }
    var body: some View {
        GamePage(title: "Country", note: "\(r.allPeople.formatted()) people in \(r.towns.count + 1) \(r.towns.isEmpty ? "place" : "places")") {
            GeometryReader { g in
                HStack(alignment: .top, spacing: 12) { map(CGSize(width: g.size.width - 300, height: g.size.height)); detail.frame(width: 288) }
            }
            .padding(.horizontal, 14).padding(.bottom, 14)
        }
        .onAppear { if let s = model.site { chosen = s } }
    }
    private func map(_ s: CGSize) -> some View {
        ZStack {
            CountryMap(towns: r.towns)
            place(name: "Birch Vale", image: Thumbs.building(.keep, r.level), size: 104, isOn: false, isThere: true).position(x: s.width * 0.5, y: s.height * 0.48).accessibilityElement(children: .ignore).accessibilityLabel("Birch Vale, your home")
            ForEach(Site.allCases, id: \.self) { site in
                let t = r.town(site)
                Button { chosen = site } label: { place(name: t.map { "\(site.name) \($0.level)" } ?? site.name, image: Thumbs.building(Self.sign(site), t?.level ?? 1), size: 76, isOn: chosen == site, isThere: t != nil) }
                    .buttonStyle(.plain).position(x: s.width * site.place.x, y: s.height * site.place.y).accessibilityLabel("\(site.name), \(t.map { "level \($0.level)" } ?? "not founded")").accessibilityAddTraits(chosen == site ? .isSelected : [])
            }
        }
        .frame(width: s.width, height: s.height).clipShape(.rect(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Craft.ink, lineWidth: 4); RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Craft.gold, lineWidth: 2) }
    }
    /// What the place is known for.
    static func sign(_ s: Site) -> Kind { switch s { case .woodham: .woodcutter; case .millbrook: .mill; case .saltmere: .fishery; case .irondale: .ironmine; case .kilnford: .foundry; case .goldacre: .cowshed } }
    private func place(name: String, image: CGImage, size: Double, isOn: Bool, isThere: Bool) -> some View {
        VStack(spacing: -4) {
            Thumb(image: image).frame(width: size, height: size * 0.86).saturation(isThere ? 1 : 0.15).opacity(isThere ? 1 : 0.7)
            Text(name).font(Craft.font(12)).foregroundStyle(isOn ? Craft.ink : .white).padding(.horizontal, 9).frame(height: 21).background(isOn ? AnyShapeStyle(Craft.gold) : AnyShapeStyle(Craft.ink.opacity(0.82)), in: .capsule).fixedSize()
        }
        .contentShape(.rect)
    }
    private func cost(_ p: (price: Kind.Price, coins: Int)) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            p.price.view(r, hasTimes: false)
            HStack(spacing: 9) { HStack(spacing: 3) { TokenArt(token: .coin).frame(width: 18, height: 18); Text(p.coins.formatted()).font(Craft.font(13)).monospacedDigit().foregroundStyle(r.coins < p.coins ? Tone.warning : .white) }; if !p.price.goods.isEmpty { GoodsRow(goods: p.price.goods, isShort: { r.have($0) < p.price.goods[$0]! }) } }
        }
    }
    private func why(_ t: Realm.Refusal?) -> some View { Group { if let t { Text(t.text).font(Craft.font(11, .semibold)).foregroundStyle(Tone.warning).fixedSize(horizontal: false, vertical: true) } } }
    private var detail: some View {
        let s = chosen, t = r.town(s)
        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(t.map { "\(s.name), level \($0.level)" } ?? s.name).font(Craft.font(19)).inked().accessibilityAddTraits(.isHeader)
                Text(s.about + ".").font(Craft.font(12.5, .semibold)).foregroundStyle(Craft.faded)
                HStack(spacing: 8) { ForEach(s.makes, id: \.self) { g in HStack(spacing: 3) { GoodsIcon(goods: g).frame(width: 24, height: 24); Text(g.name).font(Craft.font(11.5, .bold)) } } }
                if let t {
                    Text("\(t.people) people. " + (t.way.map { !r.isJoined(t) ? "\($0.kind.name) or the way from it is gone, so nothing comes home." : "\($0.name) brings home \(Kind.makes(t.level) * $0.share / 100) of each in a minute." } ?? "No way leads there yet, so nothing comes home.")).font(Craft.font(12.5, .bold)).foregroundStyle(Color(hex: 0xFFE2A0)).fixedSize(horizontal: false, vertical: true)
                    if t.level < Rules.top {
                        cost(s.price(t.level + 1)); why(r.whyNotRaise(s))
                        Button("Raise to level \(t.level + 1)") { model.raise(s) }.buttonStyle(GameButton(rank: .primary, size: 13)).disabled(r.whyNotRaise(s) != nil)
                    }
                    Text("A way home").font(Craft.font(15)).inked().padding(.top, 4)
                    ForEach(Lane.allCases, id: \.self) { w in
                        let no = r.whyNotJoin(s, w)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack { Text("\(w.name), \(w.share)%").font(Craft.font(13)); Spacer(); if t.way == w { Text("In use").font(Craft.font(12)).foregroundStyle(Color(hex: 0x8FE3A0)) } else { Button("Lay it") { model.join(s, w) }.buttonStyle(GameButton(size: 11.5)).disabled(no != nil).accessibilityLabel("Join by \(w.name)") } }
                            if t.way != w { cost(r.wayPrice(s, w)); why(no) }
                        }
                        .padding(9).hollow()
                    }
                } else {
                    Text("Found a settlement here. It grows when you raise it, and sends home what it makes once a way leads there.").font(Craft.font(12.5, .semibold)).fixedSize(horizontal: false, vertical: true)
                    cost(s.price(1)); why(r.whyNotFound(s))
                    Button("Found \(s.name)") { model.found(s) }.buttonStyle(GameButton(rank: .primary, size: 14)).disabled(r.whyNotFound(s) != nil)
                }
            }
            .padding(13).frame(maxWidth: .infinity, alignment: .leading)
        }
        .hollow()
    }
}
/// Hills, woods, a river to the sea, and the ways that were laid. Painted once for its size.
private struct CountryMap: View {
    let towns: [Town]
    var body: some View {
        Canvas { c, s in
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * s.width, y: y * s.height) }
            c.fill(Path(CGRect(origin: .zero, size: s)), with: .linearGradient(Gradient(colors: [Color(hex: 0x9CC45A), Color(hex: 0x7FB043)]), startPoint: .zero, endPoint: p(0, 1)))
            var d = Dice(7)
            func any(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(d.below(1000)) / 1000 }
            // Fields and meadows
            for _ in 0..<46 { let x = any(0, 1), y = any(0, 1), w = any(0.05, 0.13) * s.width; c.fill(Path(ellipseIn: CGRect(x: x * s.width - w, y: y * s.height - w * 0.4, width: w * 2, height: w * 0.8)), with: .color(Color(hex: [0xB4D26A, 0x8DBB4C, 0xC9CE6C][d.below(3)], opacity: 0.35))) }
            // The sea in the lower right, and the river that runs into it
            let sea = Path { q in q.move(to: p(1, 0.5)); q.addCurve(to: p(0.9, 0.82), control1: p(0.93, 0.58), control2: p(0.98, 0.74)); q.addCurve(to: p(0.72, 1), control1: p(0.84, 0.89), control2: p(0.76, 0.9)); q.addLine(to: p(1, 1)); q.closeSubpath() }
            c.stroke(sea, with: .color(Color(hex: 0xEBD9A0)), lineWidth: 16); c.fill(sea, with: .linearGradient(Gradient(colors: [Color(hex: 0x4FB3C9), Color(hex: 0x1F7FA6)]), startPoint: p(0.85, 0.6), endPoint: p(1, 1)))
            let river = Path { q in q.move(to: p(0.42, 0)); q.addCurve(to: p(0.38, 0.5), control1: p(0.34, 0.16), control2: p(0.46, 0.32)); q.addCurve(to: p(0.92, 0.86), control1: p(0.32, 0.72), control2: p(0.62, 0.6)) }
            c.stroke(river, with: .color(Color(hex: 0xD9C98E)), style: StrokeStyle(lineWidth: 19, lineCap: .round)); c.stroke(river, with: .color(Color(hex: 0x3E9DBB)), style: StrokeStyle(lineWidth: 13, lineCap: .round)); c.stroke(river, with: .color(.white.opacity(0.25)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [14, 22]))
            // Mountains
            for (x, y, k) in [(0.6, 0.1, 1.0), (0.67, 0.14, 0.8), (0.47, 0.09, 0.75), (0.73, 0.09, 0.9), (0.92, 0.12, 0.8)] {
                let w = 0.075 * k * s.width, h = w * 1.15, t = p(x, y)
                c.fill(Path { q in q.addLines([CGPoint(x: t.x - w, y: t.y + h * 0.5), CGPoint(x: t.x, y: t.y - h * 0.5), CGPoint(x: t.x + w, y: t.y + h * 0.5)]) }, with: .linearGradient(Gradient(colors: [Color(hex: 0xC9BBA0), Color(hex: 0x8D8A72)]), startPoint: CGPoint(x: t.x - w, y: t.y), endPoint: CGPoint(x: t.x + w, y: t.y)))
                c.fill(Path { q in q.addLines([CGPoint(x: t.x - w * 0.3, y: t.y - h * 0.2), CGPoint(x: t.x, y: t.y - h * 0.5), CGPoint(x: t.x + w * 0.3, y: t.y - h * 0.2), CGPoint(x: t.x + w * 0.1, y: t.y - h * 0.26), CGPoint(x: t.x - w * 0.08, y: t.y - h * 0.14)]) }, with: .color(.white.opacity(0.9)))
            }
            // Woods, denser round Woodham
            for n in 0..<120 {
                let x = n < 70 ? any(0.03, 0.34) : any(0, 1), y = n < 70 ? any(0.06, 0.46) : any(0, 1), r = any(5, 9), q = p(x, y)
                guard !sea.contains(q), !Site.allCases.contains(where: { hypot($0.place.x - x, $0.place.y - y) < 0.075 }), hypot(x - 0.5, y - 0.48) > 0.12 else { continue }
                c.fill(Path(ellipseIn: CGRect(x: q.x - r, y: q.y, width: r * 2, height: r * 0.8)), with: .color(.black.opacity(0.16)))
                c.fill(Path(ellipseIn: CGRect(x: q.x - r, y: q.y - r * 1.5, width: r * 2, height: r * 2)), with: .linearGradient(Gradient(colors: [Color(hex: 0x6FAE3E), Color(hex: 0x2F6B2C)]), startPoint: CGPoint(x: q.x, y: q.y - r * 1.5), endPoint: CGPoint(x: q.x, y: q.y + r * 0.5)))
            }
            for t in towns {
                guard let w = t.way else { continue }
                let a = p(0.5, 0.52), b = p(t.site.place.x, t.site.place.y + 0.03), bend = w == .air ? 0.22 : 0.08
                let way = Path { q in q.move(to: a); q.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2 + (b.y - a.y) * bend, y: (a.y + b.y) / 2 - abs(b.x - a.x) * bend)) }
                switch w {
                case .road: c.stroke(way, with: .color(Color(hex: 0x8A6B42)), style: StrokeStyle(lineWidth: 9, lineCap: .round)); c.stroke(way, with: .color(Color(hex: 0xDCC08A)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                case .rail: c.stroke(way, with: .color(Color(hex: 0x5B3A22)), style: StrokeStyle(lineWidth: 10, dash: [3, 6])); c.stroke(way, with: .color(Color(hex: 0x4A4F58)), lineWidth: 3)
                case .water: c.stroke(way, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 9]))
                case .air: c.stroke(way, with: .color(.white), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [11, 8]))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

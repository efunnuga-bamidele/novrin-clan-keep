import KeepCore
import NovrinUI
import SwiftUI

/// The look of the game's controls: carved timber, pale stone, gold edges, teal cloth.
enum Craft {
    static let ink = Color(hex: 0x24140B), paper = Color(hex: 0xF5EAD3), faded = Color(hex: 0xE9D9BC), umber = Color(hex: 0x5B3A22)
    static let gold = LinearGradient(colors: [Color(hex: 0xFFE9A6), Color(hex: 0xEDB23C), Color(hex: 0xA9690F)], startPoint: .top, endPoint: .bottom)
    static func font(_ size: Double, _ weight: Font.Weight = .heavy) -> Font { .system(size: size, weight: weight, design: .rounded) }

    /// What a piece is made of: its light, its shade, and the lip below.
    enum Stuff {
        case timber, dark, stone, teal, clay, honey, slate
        /// Deeper teal and clay, for white words.
        case sea, brick
        var tones: (UInt32, UInt32, UInt32) {
            switch self {
            case .timber: (0xB9793F, 0x86502A, 0x50290F)
            case .dark: (0x55331D, 0x3B2213, 0x24130A)
            case .stone: (0xF8EFDC, 0xD8C6A3, 0x94805D)
            case .teal: (0x2FB9AA, 0x0F8479, 0x07504B)
            case .clay: (0xEC8362, 0xBE4529, 0x702012)
            case .honey: (0xFFD56B, 0xEF9F22, 0x9A5A0C)
            case .slate: (0xB0AAA0, 0x857E74, 0x544E47)
            case .sea: (0x1A8A7E, 0x0A625A, 0x053E3A)
            case .brick: (0xCC5238, 0x98301E, 0x5A180D)
            }
        }
    }
}

/// A thick rounded piece: dark line, lip, lit face.
struct Carved: View {
    var stuff = Craft.Stuff.timber, corner = 14.0, lip = 4.0, isGilded = false, isDown = false
    var body: some View {
        let t = stuff.tones, face = RoundedRectangle(cornerRadius: max(2, corner - 1.5), style: .continuous)
        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous).fill(Craft.ink).padding(.top, isDown ? 2 : 0)
            face.fill(Color(hex: t.2)).padding(1.5).padding(.top, isDown ? 2 : 0)
            ZStack {
                face.fill(LinearGradient(colors: [Color(hex: t.0), Color(hex: t.1)], startPoint: .top, endPoint: .bottom))
                if stuff == .timber || stuff == .dark { Grain().clipShape(face) }
                if isGilded { face.strokeBorder(Craft.gold, lineWidth: 2.5); face.inset(by: 2.5).stroke(Craft.ink.opacity(0.45), lineWidth: 1) }
                else { face.strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.06), .clear], startPoint: .top, endPoint: .bottom), lineWidth: 1.5) }
            }
            .padding(1.5).padding(.top, isDown ? 2 : 0).padding(.bottom, isDown ? max(0, lip - 2) : lip)
        }
        .compositingGroup().shadow(color: .black.opacity(0.35), radius: isDown ? 2 : 5, y: isDown ? 1 : 4)
    }
}
/// Lines in wood, always the same.
private struct Grain: View {
    var body: some View {
        Canvas { c, s in
            var y = 7.0, n = 0
            while y < s.height {
                let sway = Double(n * 37 % 5) - 2, from = Double(n * 53 % 40) / 100 * s.width, long = (0.35 + Double(n * 29 % 50) / 100) * s.width
                let p = Path { p in p.move(to: CGPoint(x: from - 10, y: y)); p.addQuadCurve(to: CGPoint(x: from + long, y: y + sway / 2), control: CGPoint(x: from + long / 2, y: y + sway * 2)) }
                c.stroke(p, with: .color(.black.opacity(0.16)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                c.stroke(p.offsetBy(dx: 0, dy: 1.2), with: .color(.white.opacity(0.07)), lineWidth: 1)
                y += 8 + Double(n * 17 % 7); n += 1
            }
        }
    }
}

/// White letters with a dark line round them.
private struct Inked: ViewModifier {
    var width = 1.0
    func body(content: Content) -> some View {
        content.foregroundStyle(.white)
            .shadow(color: Craft.ink, radius: 0, x: width, y: width).shadow(color: Craft.ink, radius: 0, x: -width, y: 0)
            .shadow(color: Craft.ink, radius: 0, x: 0, y: -width).shadow(color: Craft.ink.opacity(0.7), radius: 0, x: 0, y: width * 0.6)
    }
}
extension View {
    func inked(_ width: Double = 1) -> some View { modifier(Inked(width: width)) }
    /// A small dark board over the field.
    func board(_ corner: Double = 16) -> some View { foregroundStyle(.white).padding(.horizontal, 16).padding(.vertical, 12).padding(.bottom, 4).background(Carved(stuff: .dark, corner: corner, isGilded: true)) }
}

// MARK: Buttons

/// A wide button. Primary for what is most likely wanted, danger for what loses something.
struct GameButton: ButtonStyle {
    enum Rank { case primary, secondary, danger }
    var rank = Rank.secondary, size = 13.0
    func makeBody(configuration: Configuration) -> some View { Face(configuration: configuration, rank: rank, size: size) }
    private struct Face: View {
        let configuration: Configuration, rank: Rank, size: Double
        @Environment(\.isEnabled) private var isEnabled
        @State private var isOver = false
        var body: some View {
            let isDown = configuration.isPressed, isPale = rank == .secondary || !isEnabled
            Group {
                if isPale { configuration.label.foregroundStyle(isEnabled ? Craft.umber : Craft.ink) } else { configuration.label.inked() }
            }
            .font(Craft.font(size)).lineLimit(1).fixedSize().padding(.horizontal, size * 1.05).frame(height: size * 2.1).padding(.bottom, 4).offset(y: isDown ? 2 : 0)
            .background(Carved(stuff: !isEnabled ? .slate : rank == .primary ? .sea : rank == .danger ? .brick : .stone, corner: size * 0.85, isDown: isDown))
            .brightness(isOver && isEnabled ? 0.05 : 0).contentShape(Rectangle()).onHover { isOver = $0 }.modifier(Bounce(isDown: isDown))
        }
    }
}
/// Gives a little under the finger and springs back.
struct Bounce: ViewModifier {
    let isDown: Bool
    @Environment(\.accessibilityReduceMotion) private var calm
    func body(content: Content) -> some View { content.scaleEffect(isDown && !calm ? 0.97 : 1).animation(calm ? nil : .spring(duration: 0.28, bounce: 0.5), value: isDown) }
}
/// Small and round, of stone: zoom, more and less, close.
struct RoundButton: ButtonStyle {
    var stuff = Craft.Stuff.stone, size = 34.0
    func makeBody(configuration: Configuration) -> some View { Face(configuration: configuration, stuff: stuff, size: size) }
    private struct Face: View {
        let configuration: Configuration, stuff: Craft.Stuff, size: Double
        @Environment(\.isEnabled) private var isEnabled
        @State private var isOver = false
        var body: some View {
            let isDown = configuration.isPressed
            configuration.label.foregroundStyle(stuff == .stone ? Craft.umber : .white).opacity(isEnabled ? 1 : 0.45)
                .frame(width: size, height: size).padding(.bottom, 3).offset(y: isDown ? 2 : 0)
                .background(Carved(stuff: isEnabled ? stuff : .slate, corner: size / 2, lip: 3, isDown: isDown))
                .brightness(isOver && isEnabled ? 0.05 : 0).contentShape(Circle()).onHover { isOver = $0 }.modifier(Bounce(isDown: isDown))
        }
    }
}
/// Plain signs for round buttons.
struct Glyph: View {
    enum Kind { case plus, minus, cross, wide, left, right }
    let kind: Kind
    var size = 14.0
    private var isTurn: Bool { kind == .left || kind == .right }
    var body: some View {
        Canvas { c, s in
            let w = s.width, m = w / 2, e = w * 0.12
            var p = Path()
            if isTurn {
                // Round clockwise to a filled head, with lines as strong as those of the plus; the other way is its mirror picture
                if kind == .left { c.translateBy(x: w, y: 0); c.scaleBy(x: -1, y: 1) }
                let r = w * 0.34, end = Angle.degrees(-20), tip = Angle.degrees(44)
                func at(_ a: Angle, _ r: Double) -> CGPoint { CGPoint(x: m + cos(a.radians) * r, y: m + sin(a.radians) * r) }
                p.addArc(center: CGPoint(x: m, y: m), radius: r, startAngle: .degrees(100), endAngle: end, clockwise: false)
                c.stroke(p, with: .foreground, style: StrokeStyle(lineWidth: w * 0.18, lineCap: .round))
                var head = Path()
                head.move(to: at(end, r - w * 0.25)); head.addLine(to: at(end, r + w * 0.25)); head.addLine(to: at(tip, r * 1.06)); head.closeSubpath()
                c.fill(head, with: .foreground); c.stroke(head, with: .foreground, style: StrokeStyle(lineWidth: w * 0.06, lineJoin: .round))
                return
            }
            func line(_ a: Double, _ b: Double, _ x: Double, _ y: Double) { p.move(to: CGPoint(x: a, y: b)); p.addLine(to: CGPoint(x: x, y: y)) }
            switch kind {
            case .plus: line(e, m, w - e, m); line(m, e, m, w - e)
            case .minus: line(e, m, w - e, m)
            case .cross: line(e * 1.4, e * 1.4, w - e * 1.4, w - e * 1.4); line(w - e * 1.4, e * 1.4, e * 1.4, w - e * 1.4)
            case .left, .right: break
            case .wide: for (x, y) in [(e, e), (w - e, e), (e, w - e), (w - e, w - e)] { let k = w * 0.27, dx = x < m ? k : -k, dy = y < m ? k : -k; p.move(to: CGPoint(x: x + dx, y: y)); p.addLine(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x, y: y + dy)) }
            }
            c.stroke(p, with: .foreground, style: StrokeStyle(lineWidth: w * 0.22, lineCap: .round, lineJoin: .round))
        }
        .frame(width: isTurn ? size * 1.25 : size, height: isTurn ? size * 1.25 : size)
    }
}

/// The big square buttons beside the field.
struct ActionStyle: ButtonStyle {
    let token: Token, title: String
    var count: String?, isOn = false, letters = 13.0
    static let side = 66.0
    func makeBody(configuration: Configuration) -> some View { Face(style: self, configuration: configuration) }
    private struct Face: View {
        let style: ActionStyle, configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var isOver = false
        var body: some View {
            let isDown = configuration.isPressed
            ZStack(alignment: .bottom) {
                RadialGradient(colors: [Color(hex: style.isOn ? 0xFFF0B8 : 0xFFE1A8, opacity: style.isOn ? 0.85 : 0.4), .clear], center: .center, startRadius: 2, endRadius: 34).padding(.bottom, 6)
                TokenArt(token: style.token).frame(width: 46, height: 46).padding(.bottom, 18).scaleEffect(isOver && isEnabled ? 1.05 : 1)
                Text(style.title).font(Craft.font(style.letters)).inked(1.2).fixedSize().padding(.bottom, 7)
            }
            .frame(width: ActionStyle.side, height: ActionStyle.side).saturation(isEnabled ? 1 : 0).offset(y: isDown ? 2 : 0)
            .background(Carved(stuff: !isEnabled ? .slate : style.isOn ? .sea : .timber, corner: 17, lip: 5, isGilded: true, isDown: isDown))
            .overlay(alignment: .topTrailing) {
                if let n = style.count { Text(n).font(Craft.font(10)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 6).frame(height: 16).background(Craft.ink, in: .capsule).overlay(Capsule().strokeBorder(Craft.gold, lineWidth: 1)).fixedSize().offset(x: 4, y: -5) }
            }
            .contentShape(Rectangle()).onHover { isOver = $0 }.modifier(Bounce(isDown: isDown))
        }
    }
}

// MARK: What lies over the field

/// A store: its emblem on a coin over a fat bar, the number on top.
struct ResourceBar: View {
    let token: Token, have: Int, room: Int, colors: (UInt32, UInt32)
    /// What comes in by itself does not make the coin jump every second.
    var flow = 0
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var isBig = false
    static func isWorthAPulse(from: Int, to: Int, flow: Int) -> Bool { to - from > max(3, flow / 20) }
    var body: some View {
        let part = min(1, Double(have) / Double(max(1, room)))
        ZStack(alignment: .leading) {
            ZStack(alignment: .leading) {
                Capsule().fill(Craft.ink)
                Capsule().fill(Color(hex: 0x4A2C18)).padding(2)
                GeometryReader { g in
                    let w = 18 + (g.size.width - 18) * part
                    Capsule().fill(LinearGradient(colors: [Color(hex: colors.0), Color(hex: colors.1)], startPoint: .top, endPoint: .bottom))
                        .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.45)).frame(height: 6).padding(.horizontal, 9).padding(.top, 3) }
                        .frame(width: w)
                }
                .padding(3.5)
                Capsule().strokeBorder(Craft.gold, lineWidth: 2)
            }
            .frame(height: 30).shadow(color: .black.opacity(0.35), radius: 4, y: 3)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(have.formatted()).font(Craft.font(16))
                Text("/\(room.formatted())").font(Craft.font(10.5, .bold))
            }
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.45).inked(1.1).padding(.leading, 28).padding(.trailing, 7).frame(maxWidth: .infinity)
            Coin(token: token).frame(width: 44, height: 44).offset(x: -18).scaleEffect(isBig ? 1.18 : 1, anchor: UnitPoint(x: 0.03, y: 0.5))
        }
        .padding(.leading, 18).frame(height: 44)
        .onChange(of: have) { old, new in
            guard !calm, Self.isWorthAPulse(from: old, to: new, flow: flow) else { return }
            withAnimation(.spring(duration: 0.16)) { isBig = true } completion: { withAnimation(.spring(duration: 0.4, bounce: 0.6)) { isBig = false } }
        }
    }
}
/// An emblem on a gold-rimmed disc.
struct Coin: View {
    let token: Token
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack {
                Circle().fill(Craft.ink)
                Circle().fill(Craft.gold).padding(w * 0.035)
                Circle().fill(LinearGradient(colors: [Color(hex: 0x1E9C90), Color(hex: 0x084F4C)], startPoint: .top, endPoint: .bottom)).padding(w * 0.11)
                TokenArt(token: token).padding(w * 0.15)
            }
            .compositingGroup().shadow(color: .black.opacity(0.35), radius: 3, y: 2)
        }
    }
}
/// The village's name beside its Keep level on a shield.
struct NamePlaque: View {
    let land: String, name: String, line: String, level: Int
    var body: some View {
        ZStack(alignment: .leading) {
            VStack(alignment: .leading, spacing: 0) {
                Text(land).font(Craft.font(9.5)).tracking(1.6).foregroundStyle(Color(hex: 0xFFE2A0))
                Text(name).font(Craft.font(18)).inked()
                Text(line).font(Craft.font(11, .bold)).foregroundStyle(Craft.paper).lineLimit(1)
            }
            .padding(.leading, 46).padding(.trailing, 16).padding(.top, 7).padding(.bottom, 12).frame(minWidth: 206, alignment: .leading).fixedSize()
            .background(Carved(stuff: .timber, corner: 15, isGilded: true)).padding(.leading, 20)
            LevelShield(level: level)
        }
    }
}
/// A level on a gold-rimmed shield.
struct LevelShield: View {
    let level: Int
    var tones: (UInt32, UInt32) = (0x2FB9AA, 0x0A5B55)
    var body: some View {
        ZStack {
            ShieldShape().fill(Craft.ink)
            ShieldShape().fill(Craft.gold).padding(2)
            ShieldShape().fill(LinearGradient(colors: [Color(hex: tones.0), Color(hex: tones.1)], startPoint: .top, endPoint: .bottom)).padding(5.5)
            Text("\(level)").font(Craft.font(level > 9 ? 24 : 27)).monospacedDigit().lineLimit(1).fixedSize().inked(1.5).offset(y: -2)
        }
        .frame(width: 58, height: 68).compositingGroup().shadow(color: .black.opacity(0.35), radius: 4, y: 3)
    }
}
struct ShieldShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + r.width * x, y: r.minY + r.height * y) }
            p.move(to: at(0.5, 0)); p.addQuadCurve(to: at(1, 0.12), control: at(0.74, 0.13)); p.addCurve(to: at(0.5, 1), control1: at(1.02, 0.6), control2: at(0.86, 0.85))
            p.addCurve(to: at(0, 0.12), control1: at(0.14, 0.85), control2: at(-0.02, 0.6)); p.addQuadCurve(to: at(0.5, 0), control: at(0.26, 0.13)); p.closeSubpath()
        }
    }
}

// MARK: Cards

extension Craft.Stuff {
    /// The colour behind a building: clay for defence, honey and stone for goods, teal for the clan.
    static func of(_ t: Troop) -> Self { switch t.school { case .works, .hangar: .clay; default: .teal } }
    static func of(_ k: Kind) -> Self { switch k { case .hive, .cellar: .honey; case .quarry, .stoneyard, .wall: .slate; default: k.isDefence ? .clay : .teal } }
}
/// A picture on a coloured plate, lit from behind.
struct PicturePlate: View {
    let image: Wish, stuff: Craft.Stuff
    var body: some View {
        ZStack {
            Carved(stuff: stuff, corner: 13, lip: 3)
            RadialGradient(colors: [.white.opacity(0.6), .white.opacity(0)], center: .center, startRadius: 2, endRadius: 48).clipShape(.rect(cornerRadius: 11)).padding(3)
            Thumb(image: image).padding(.horizontal, 7).padding(.top, 6).padding(.bottom, 9)
        }
    }
}
/// How far a work has come.
struct WorkBar: View {
    let part: Double
    var name = "Work"
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Craft.ink)
                Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFD56B), Color(hex: 0xE08A12)], startPoint: .top, endPoint: .bottom)).frame(width: 10 + max(0, g.size.width - 14) * min(1, max(0, part))).padding(2)
                Capsule().strokeBorder(Craft.gold, lineWidth: 1)
            }
        }
        .frame(height: 14).accessibilityElement().accessibilityLabel(name).accessibilityValue("\(Int(part * 100)) percent")
    }
}

// MARK: Panels

/// Teal cloth with a gold seam. Its lower edge hangs in points.
struct Cloth: Shape {
    var points = 0
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            guard points > 0 else { p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath(); return }
            let w = r.width / Double(points), up = r.maxY - 8
            p.addLine(to: CGPoint(x: r.maxX, y: up))
            for n in 0..<points { let x = r.maxX - Double(n) * w; p.addQuadCurve(to: CGPoint(x: x - w, y: up), control: CGPoint(x: x - w / 2, y: r.maxY + 8)) }
            p.closeSubpath()
        }
    }
}
struct ClothHeader: View {
    let title: String
    var size = 19.0, stuff = Craft.Stuff.sea
    var close: (() -> Void)?
    var body: some View {
        Text(title).font(Craft.font(size)).inked(1.2).accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity).frame(height: size * 2).padding(.bottom, 8)
            .background {
                ZStack {
                    Cloth(points: 13).fill(Craft.ink.opacity(0.5)).offset(y: 3)
                    Cloth(points: 13).fill(Craft.gold)
                    Cloth(points: 13).fill(LinearGradient(colors: [Color(hex: stuff.tones.0), Color(hex: stuff.tones.1)], startPoint: .top, endPoint: .bottom)).padding(.bottom, 3)
                }
            }
            .overlay(alignment: .trailing) {
                if let close { Button(action: close) { Glyph(kind: .cross, size: 12) }.buttonStyle(RoundButton(stuff: .clay, size: 28)).help("Close (Esc)").accessibilityLabel("Close").padding(.trailing, 8).padding(.bottom, 5) }
            }
    }
}
/// A timber frame with a cloth header.
struct GamePanel<Content: View>: View {
    let title: String
    var stuff = Craft.Stuff.sea
    var close: (() -> Void)?
    @ViewBuilder let content: Content
    var body: some View {
        VStack(spacing: 0) { ClothHeader(title: title, stuff: stuff, close: close); content }
            .foregroundStyle(.white).clipShape(.rect(cornerRadius: 15, style: .continuous)).padding(5).padding(.bottom, 5)
            .background(Carved(stuff: .dark, corner: 20, lip: 5, isGilded: true))
            .accessibilityElement(children: .contain)
    }
}
/// A whole page on wood: cloth with its title, a line below it, then the content.
struct GamePage<Content: View>: View {
    let title: String
    var note: String?
    @ViewBuilder let content: Content
    var body: some View {
        GamePanel(title: title) {
            VStack(spacing: 10) {
                if let note { Text(note).font(Craft.font(13, .semibold)).foregroundStyle(Craft.paper).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true) }
                content
            }
            .padding(.top, 2).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .fontDesign(.rounded).padding(EdgeInsets(top: 0, leading: 6, bottom: 14, trailing: 16))
    }
}
/// A hollow in the wood that holds what belongs together.
struct Niche<Content: View>: View {
    var title: String?
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { if let title { GroupTitle(text: title) }; content }
            .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).hollow()
    }
}
extension View {
    func hollow(_ corner: Double = 13) -> some View { background(Craft.ink.opacity(0.62), in: .rect(cornerRadius: corner)).overlay(RoundedRectangle(cornerRadius: corner).strokeBorder(Craft.gold, lineWidth: 1).opacity(0.4)) }
}
/// A question in the middle of the field.
struct GameDialog<Buttons: View>: View {
    let title: String, text: String
    var width = 460.0, token: Token?, faces: BeastFaces?
    @ViewBuilder let buttons: Buttons
    var body: some View {
        GamePanel(title: title) {
            VStack(spacing: 18) {
                HStack(spacing: 16) {
                    if let faces { faces } else if let token { Coin(token: token).frame(width: 64, height: 64).accessibilityHidden(true) }
                    Text(text).font(Craft.font(14, .semibold)).foregroundStyle(Craft.paper).multilineTextAlignment(token == nil ? .center : .leading).fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 12) { buttons }
            }
            .padding(.horizontal, 24).padding(.top, 14).padding(.bottom, 20)
        }
        .frame(maxWidth: width).padding(16).accessibilityAddTraits(.isModal)
    }
}

// MARK: Emblems

/// Own drawings for goods and actions. A hundred units wide and high.
enum Token: CaseIterable { case stone, honey, crews, time, build, troops, smithy, land, plan, defence, village, raids, battles, learn, festival, settings, star, trade, country, people, joy, speed, power, coin }
struct TokenArt: View {
    let token: Token
    var body: some View {
        Canvas { c, s in
            c.scaleBy(x: s.width / 100, y: s.height / 100)
            TokenPen(c: c, line: s.width < 24 ? 5 : 6.5).draw(token)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
private struct TokenPen {
    let c: GraphicsContext, line: Double
    private func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
    private func poly(_ v: [(Double, Double)]) -> Path { Path { q in q.addLines(v.map { p($0.0, $0.1) }); q.closeSubpath() } }
    private func round(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path { Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r) }
    private func disc(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
    private func turned(_ q: Path, _ degrees: Double, _ x: Double, _ y: Double) -> Path { q.applying(CGAffineTransform(translationX: x, y: y).rotated(by: degrees * .pi / 180).translatedBy(x: -x, y: -y)) }
    /// A piece with a dark line round it, light above and shade below.
    private func put(_ q: Path, _ light: UInt32, _ shade: UInt32) {
        let b = q.boundingRect
        c.stroke(q, with: .color(Craft.ink), style: StrokeStyle(lineWidth: line, lineJoin: .round))
        c.fill(q, with: .linearGradient(Gradient(colors: [Color(hex: light), Color(hex: shade)]), startPoint: p(b.midX, b.minY), endPoint: p(b.midX, b.maxY)))
    }
    private func flat(_ q: Path, _ k: UInt32, _ o: Double = 1) { c.fill(q, with: .color(Color(hex: k, opacity: o))) }
    private func block(_ x: Double, _ y: Double, _ a: Double, _ h: Double) {
        let d = a * 0.52
        put(poly([(x - a, y), (x, y - d), (x + a, y), (x + a, y + h), (x, y + h + d), (x - a, y + h)]), 0xB9AD96, 0xB9AD96)
        flat(poly([(x - a, y), (x, y + d), (x, y + h + d), (x - a, y + h)]), 0xDCCFB4); flat(poly([(x + a, y), (x, y + d), (x, y + h + d), (x + a, y + h)]), 0xA39376)
        flat(poly([(x - a, y), (x, y - d), (x + a, y), (x, y + d)]), 0xFFF8E8)
    }
    private func hammer(_ x: Double, _ y: Double, _ k: Double, _ turn: Double) {
        put(turned(round(x - 5 * k, y, 10 * k, 52 * k, 4 * k), turn, x, y), 0xD5924F, 0x8C5226)
        put(turned(round(x - 23 * k, y - 13 * k, 46 * k, 25 * k, 6 * k), turn, x, y), 0xF6EEDD, 0xA99C86)
        flat(turned(round(x - 7 * k, y - 13 * k, 14 * k, 25 * k, 1), turn, x, y), 0xF0B53D)
    }
    private func spear(_ from: (Double, Double), _ turn: Double) {
        let (x, y) = from
        put(turned(round(x - 3.5, y, 7, 84, 3), turn, x, y), 0xD5924F, 0x8C5226)
        put(turned(poly([(x, y - 14), (x + 9, y + 4), (x, y + 13), (x - 9, y + 4)]), turn, x, y), 0xFFFFFF, 0xA9B9BC)
    }
    private func star(_ x: Double, _ y: Double, _ r: Double) -> Path { poly((0..<10).map { n in let a = Double(n) * .pi / 5 - .pi / 2, k = n % 2 == 0 ? r : r * 0.5; return (x + k * cos(a), y + k * sin(a)) }) }
    private func sword(_ turn: Double) {
        func t(_ q: Path) -> Path { turned(q, turn, 50, 52) }
        put(t(round(45.5, 72, 9, 24, 4)), 0xD5924F, 0x8C5226)
        put(t(poly([(50, -6), (58, 8), (57, 68), (43, 68), (42, 8)])), 0xFFFFFF, 0xA9B9BC)
        flat(t(poly([(50, 2), (53, 9), (52, 66), (50, 66)])), 0x7F9298, 0.6)
        put(t(round(33, 66, 34, 9, 4)), 0xFFDB73, 0xCB8418)
    }
    func draw(_ t: Token) {
        switch t {
        case .village:
            put(poly([(50, 1), (76, 8), (50, 16)]), 0xFF9A72, 0xC7452A); put(round(47, 1, 6, 22, 2), 0xD5924F, 0x8C5226)
            put(poly([(5, 62), (5, 52), (17, 52), (17, 60), (83, 60), (83, 52), (95, 52), (95, 62), (95, 93), (5, 93)]), 0xF3E5C6, 0xB7A57F)
            put(round(28, 42, 44, 51, 2), 0xFFF8E6, 0xD3BF96)
            put(poly([(50, 17), (80, 44), (76, 51), (24, 51), (20, 44)]), 0x3ED0BE, 0x0D7A70)
            put(round(41, 64, 18, 29, 9), 0x9C6133, 0x5E3417)
            for x in [11.0, 79] { flat(round(x, 72, 10, 5, 2), 0x8D7A57) }
        case .raids:
            put(ShieldShape().path(in: CGRect(x: 19, y: 12, width: 62, height: 76)), 0xF58B62, 0xA83820)
            sword(-45); sword(45)
        case .battles:
            put(disc(50, 50, 45), 0xFFDB73, 0xCB8418); put(disc(50, 50, 34), 0x35BFB0, 0x0A5B55)
            put(poly([(41, 31), (41, 69), (71, 50)]), 0xFFFFFF, 0xE2D3B0)
            put(poly([(2, 30), (30, 34), (14, 56)]), 0xFF9A72, 0xC7452A)
        case .learn:
            put(poly([(4, 22), (96, 22), (96, 88), (4, 88)]), 0xF58B62, 0xA83820)
            for m in [1.0, -1] {
                put(Path { q in q.move(to: p(50, 24)); q.addCurve(to: p(50 + 40 * m, 15), control1: p(50 + 10 * m, 12), control2: p(50 + 26 * m, 10)); q.addLine(to: p(50 + 40 * m, 77)); q.addCurve(to: p(50, 86), control1: p(50 + 26 * m, 72), control2: p(50 + 10 * m, 74)); q.closeSubpath() }, 0xFFFBEF, 0xDCC595)
                for y in [34.0, 47, 60] { flat(round(m > 0 ? 59 : 19, y, 22, 5, 2), 0x8C5A2B, 0.75) }
            }
        case .festival:
            put(star(50, 64, 33), 0xFFE58A, 0xE8911A)
            let cord = Path { q in q.move(to: p(2, 10)); q.addQuadCurve(to: p(98, 10), control: p(50, 34)) }
            c.stroke(cord, with: .color(Craft.ink), lineWidth: line)
            for (x, y, k, d) in [(6.0, 11.0, 0x3ED0BE as UInt32, 0x0D7A70 as UInt32), (38, 20, 0xFF9A72, 0xC7452A), (70, 11, 0x3ED0BE, 0x0D7A70)] { put(poly([(x, y), (x + 24, y), (x + 12, y + 27)]), k, d) }
        case .settings:
            put(poly((0..<32).map { n in let a = (Double(n) - 0.5) * .pi / 16, r = n % 4 < 2 ? 46.0 : 34; return (50 + r * cos(a), 50 + r * sin(a)) }), 0xDCE6E8, 0x6F828B)
            put(disc(50, 50, 16), 0xFFDB73, 0xCB8418); flat(disc(50, 50, 7), 0x24140B)
        case .trade:
            put(poly([(6, 48), (40, 34), (74, 48), (74, 82), (40, 96), (6, 82)]), 0xD5924F, 0x8C5226); flat(poly([(6, 48), (40, 34), (74, 48), (40, 62)]), 0xF0C078); flat(round(37, 60, 6, 35, 1), 0x5E3417, 0.6)
            put(disc(70, 30, 27), 0xFFE58A, 0xD98A17); put(disc(70, 30, 17), 0xFFD04F, 0xE8A42A); flat(round(67, 20, 6, 20, 3), 0x9A5A0C)
        case .country:
            put(poly([(4, 22), (34, 12), (66, 22), (96, 12), (96, 80), (66, 90), (34, 80), (4, 90)]), 0xC6E07C, 0x7FAE43)
            flat(poly([(34, 12), (66, 22), (66, 90), (34, 80)]), 0x5E9431, 0.35)
            c.stroke(Path { q in q.move(to: p(12, 74)); q.addCurve(to: p(88, 60), control1: p(34, 40), control2: p(58, 92)) }, with: .color(Color(hex: 0x2F93B5)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
            put(Path { q in q.move(to: p(62, 62)); q.addCurve(to: p(62, 6), control1: p(28, 30), control2: p(38, 6)); q.addCurve(to: p(62, 62), control1: p(86, 6), control2: p(96, 30)) }, 0xFF9A72, 0xC7452A); flat(disc(62, 26, 9), 0xFFF8E8)
        case .people:
            for (x, y, k, a, b) in [(67.0, 30.0, 0.85, 0xFFB98A as UInt32, 0xC7452A as UInt32), (36, 36, 1.0, 0x3ED0BE, 0x0D7A70)] {
                put(Path { q in q.move(to: p(x - 30 * k, 96)); q.addCurve(to: p(x + 30 * k, 96), control1: p(x - 30 * k, y + 14 * k), control2: p(x + 30 * k, y + 14 * k)); q.closeSubpath() }, a, b)
                put(disc(x, y, 19 * k), 0xFFE0BD, 0xDFA070)
            }
        case .joy:
            put(disc(50, 50, 45), 0xFFE58A, 0xF0A62A); flat(disc(35, 42, 6), 0x24140B); flat(disc(65, 42, 6), 0x24140B)
            c.stroke(Path { q in q.move(to: p(27, 58)); q.addQuadCurve(to: p(73, 58), control: p(50, 88)) }, with: .color(Craft.ink), style: StrokeStyle(lineWidth: 8, lineCap: .round))
        case .speed:
            put(poly((0..<32).map { n in let a = (Double(n) - 0.5) * .pi / 16, r = n % 4 < 2 ? 46.0 : 35; return (50 + r * cos(a), 50 + r * sin(a)) }), 0xB7E3DC, 0x4F8F88); put(disc(50, 50, 21), 0xFFF8E8, 0xD3BF96)
            flat(poly([(46, 50), (50, 30), (54, 50)]), 0xC7452A)
        case .power: put(poly([(58, 2), (16, 56), (44, 56), (36, 98), (84, 38), (54, 38)]), 0xFFF08A, 0xF0A01C)
        case .coin: put(disc(50, 50, 45), 0xFFE58A, 0xD98A17); put(disc(50, 50, 31), 0xFFD04F, 0xE8A42A); flat(round(45, 32, 10, 36, 4), 0x9A5A0C)
        case .star: put(star(50, 53, 47), 0xFFE58A, 0xE8911A); flat(star(50, 50, 22), 0xFFFFFF, 0.35)
        case .stone: block(29, 50, 22, 23); block(71, 50, 22, 23); block(50, 25, 22, 21)
        case .honey:
            let drop = Path { q in q.move(to: p(50, 5)); q.addCurve(to: p(84, 62), control1: p(56, 26), control2: p(84, 40)); q.addCurve(to: p(16, 62), control1: p(84, 106), control2: p(16, 106)); q.addCurve(to: p(50, 5), control1: p(16, 40), control2: p(44, 26)) }
            put(drop, 0xFFDC6E, 0xE78A12)
            let cell = poly((0..<6).map { n in let a = Double(n) * .pi / 3 + .pi / 6; return (50 + 19 * cos(a), 62 + 19 * sin(a)) })
            flat(cell, 0xB65F08, 0.55)
            c.stroke(Path { q in q.move(to: p(28, 62)); q.addQuadCurve(to: p(42, 30), control: p(27, 46)) }, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        case .land:
            put(poly([(50, 26), (96, 50), (50, 74), (4, 50)]), 0xB4DC62, 0x5E9431)
            flat(poly([(50, 36), (77, 50), (50, 64), (23, 50)]), 0xF6E7B4, 0.55)
            for (x, y, m, n) in [(50.0, 1.0, 0.0, 1.0), (50, 99, 0, -1)] { put(poly([(x, y), (x + 15, y + 17 * n), (x + 5, y + 17 * n), (x + 5, y + 30 * n), (x - 5, y + 30 * n), (x - 5, y + 17 * n), (x - 15, y + 17 * n)].map { ($0.0 + m, $0.1) }), 0xFFDB73, 0xCB8418) }
        case .crews: hammer(62, 32, 1.12, 42)
        case .time:
            put(poly([(24, 14), (76, 14), (72, 32), (55, 50), (72, 68), (76, 86), (24, 86), (28, 68), (45, 50), (28, 32)]), 0xE9FBF6, 0x9CCFC8)
            flat(poly([(32, 30), (68, 30), (50, 48)]), 0xEFA528); flat(poly([(50, 62), (70, 84), (30, 84)]), 0xEFA528)
            put(round(16, 6, 68, 12, 5), 0xD5924F, 0x8C5226); put(round(16, 82, 68, 12, 5), 0xD5924F, 0x8C5226)
        case .build:
            put(poly([(18, 46), (68, 46), (68, 90), (18, 90)]), 0xFFF4DC, 0xCDB88F)
            put(round(33, 62, 20, 28, 9), 0x9C6133, 0x5E3417)
            put(poly([(43, 8), (82, 46), (76, 56), (10, 56), (4, 46)]), 0x3ED0BE, 0x0D7A70)
            c.stroke(Path { q in q.move(to: p(22, 42)); q.addLine(to: p(43, 21)); q.addLine(to: p(64, 42)) }, with: .color(.white.opacity(0.4)), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            hammer(82, 54, 0.66, 32)
        case .troops:
            spear((16, 18), -38); spear((84, 18), 38)
            put(Path { q in q.move(to: p(50, 26)); q.addCurve(to: p(74, 2), control1: p(50, 8), control2: p(62, 0)); q.addCurve(to: p(62, 30), control1: p(80, 14), control2: p(70, 26)) ; q.closeSubpath() }, 0x45D6C4, 0x0D7A70)
            put(Path { q in q.move(to: p(22, 60)); q.addCurve(to: p(78, 60), control1: p(22, 12), control2: p(78, 12)); q.addLine(to: p(76, 90)); q.addLine(to: p(58, 94)); q.addLine(to: p(58, 66)); q.addLine(to: p(42, 66)); q.addLine(to: p(42, 94)); q.addLine(to: p(24, 90)); q.closeSubpath() }, 0xFBF7EC, 0x9DA6A4)
            put(round(18, 53, 64, 13, 5), 0xFFDB73, 0xCB8418)
            flat(round(43, 67, 14, 20, 2), 0x24140B); put(round(46, 53, 8, 30, 3), 0xFFDB73, 0xCB8418)
        case .smithy:
            put(poly([(4, 50), (26, 46), (92, 46), (92, 58), (70, 70), (66, 78), (80, 92), (24, 92), (38, 78), (34, 68), (16, 62)]), 0x8FA3AC, 0x3D4B55)
            flat(poly([(30, 48), (90, 48), (90, 53), (30, 53)]), 0xFFFFFF, 0.55)
            hammer(42, 24, 0.86, -62)
            for (x, y) in [(14.0, 30.0), (24, 12), (8, 12)] { put(poly([(x, y - 7), (x + 6, y), (x, y + 7), (x - 6, y)]), 0xFFE58A, 0xF08A1C) }
        case .plan:
            put(round(13, 16, 74, 68, 4), 0xFFF4DA, 0xDCC595)
            for (x, y, k) in [(24.0, 30.0, 0x1FA294 as UInt32), (58, 30, 0xE06A3A), (24, 56, 0xE06A3A), (58, 56, 0x1FA294)] { flat(round(x, y, 18, 15, 3), k) }
            c.stroke(round(44, 42, 12, 16, 2), with: .color(Color(hex: 0x8C5A2B)), lineWidth: 4)
            put(round(6, 7, 88, 15, 7), 0xFFFBEF, 0xC9AE78); put(round(6, 78, 88, 15, 7), 0xFFFBEF, 0xC9AE78)
        case .defence:
            put(poly([(4, 30), (4, 12), (20, 12), (20, 22), (34, 22), (34, 12), (66, 12), (66, 22), (80, 22), (80, 12), (96, 12), (96, 30), (96, 74), (4, 74)]), 0xFFF4DC, 0xB7A57F)
            for (x, y) in [(8.0, 40.0), (82, 50), (8, 60)] { flat(round(x, y, 12, 5, 2), 0x8D7A57) }
            let s = ShieldShape()
            put(s.path(in: CGRect(x: 20, y: 24, width: 60, height: 72)), 0xFFDF83, 0xC07C14)
            let inner = s.path(in: CGRect(x: 28, y: 33, width: 44, height: 54))
            flat(inner, 0x139285)
            var half = c; half.clip(to: Path(CGRect(x: 50, y: 0, width: 50, height: 100))); half.fill(inner, with: .color(Color(hex: 0xF5EAD3)))
            put(disc(50, 56, 8), 0xFFE591, 0xD08D1E)
        }
    }
}

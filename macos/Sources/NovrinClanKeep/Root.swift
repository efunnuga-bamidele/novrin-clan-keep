import KeepCore
import NovrinUI
import SwiftUI

struct RootView: View {
    @Bindable var model: AppModel
    static let sections = [
        AppSection("village", "Village", emblem: .keep, palette: .teal), AppSection("trade", "Trade", emblem: .trade, palette: .orange), AppSection("country", "Country", emblem: .country, palette: .teal),
        AppSection("raids", "Raids", emblem: .raids, palette: .orange),
        AppSection("battles", "Battles", emblem: .battles, palette: .blue), AppSection("learn", "How to Play", emblem: .learn, palette: .pink),
        AppSection("festivals", "Festival", emblem: .festival, palette: .orange),
        AppSection("settings", "Settings", emblem: .settings, palette: .violet, atBottom: true),
    ]
    var body: some View {
        GameShell(sections: Self.sections, current: Binding { model.page.rawValue } set: { model.page = .init(rawValue: $0) ?? .village }, showsTitle: model.page == .village || model.shownBattle != nil) { id in
            if let f = model.shownBattle, f.page.rawValue == id { FightPage(model: model, fight: f) } else {
                switch id {
                case "raids": RaidsPage(model: model)
                case "trade": TradePage(model: model)
                case "country": CountryPage(model: model)
                case "battles": BattlesPage(model: model)
                case "festivals": FestivalPage(model: model)
                case "learn": LearnPage(model: model)
                case "settings": SettingsPage(model: model)
                default: VillagePage(model: model)
                }
            }
        }
        .overlay(alignment: .bottom) { if let t = model.troubles.first { TroubleBar(text: t) { model.closeTrouble() } } }
    }
}

/// The window: the coloured air of the page behind, a rail of painted buttons, the page.
struct GameShell<Page: View>: View {
    let sections: [AppSection]
    @Binding var current: String
    /// Working pages have no heading of their own.
    let showsTitle: Bool
    @ViewBuilder let page: (String) -> Page
    @Environment(\.accessibilityReduceMotion) private var calm
    static var rail: Double { 84 }

    var body: some View {
        let on = sections.first { $0.id == current } ?? sections[0]
        ZStack(alignment: .top) {
            Backdrop(on.palette)
            HStack(spacing: 0) {
                VStack(spacing: 7) {
                    ForEach(sections.filter { !$0.atBottom }) { entry($0, $0.id == on.id) }
                    Spacer(minLength: 0)
                    ForEach(sections.filter(\.atBottom)) { entry($0, $0.id == on.id) }
                }
                .padding(.top, 54).padding(.bottom, 20).frame(width: Self.rail).accessibilityElement(children: .contain).accessibilityLabel("Sections")
                page(on.id).id(on.id).transition(.opacity).frame(maxWidth: .infinity, maxHeight: .infinity).padding(.top, 44)
            }
            if showsTitle { Text(on.title).font(Craft.font(13, .bold)).foregroundStyle(.white).frame(height: 44).allowsHitTesting(false).accessibilityHidden(true) }
        }
        .ignoresSafeArea().foregroundStyle(.white).tint(on.palette.bright).environment(\.palette, on.palette).environment(\.colorScheme, .dark)
        .animation(calm ? nil : .easeOut(duration: 0.25), value: current)
    }
    private func entry(_ s: AppSection, _ isOn: Bool) -> some View {
        Button { current = s.id } label: { Text(s.title) }.buttonStyle(ActionStyle(token: .of(s.id), title: s.title, isOn: isOn, letters: s.title.count > 9 ? 10 : 12))
            .overlay { if isOn { RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(.white, lineWidth: 3).padding(-3).allowsHitTesting(false) } }
            .help(s.title).accessibilityLabel(s.title).accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
extension Token {
    /// The emblem of a page.
    static func of(_ page: String) -> Token { switch page { case "trade": .trade; case "country": .country; case "raids": .raids; case "battles": .battles; case "learn": .learn; case "festivals": .festival; case "settings": .settings; default: .village } }
}

/// Something about saved files that the user must know.
struct TroubleBar: View {
    let text: String, close: () -> Void
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Tone.warning).accessibilityHidden(true)
            Text(text).font(Craft.font(13, .semibold)).fixedSize(horizontal: false, vertical: true)
            Button("OK", action: close).buttonStyle(GameButton(rank: .primary)).help("Close (O)")
        }
        .board()
        .frame(maxWidth: 640).padding(20)
    }
}

/// The field inside SwiftUI. The model keeps the view, so it stays when pages change.
struct FieldHolder: NSViewRepresentable {
    let field: FieldView
    func makeNSView(context: Context) -> NSView {
        let box = NSView()
        box.wantsLayer = true
        box.layer?.cornerRadius = 18; box.layer?.cornerCurve = .continuous; box.layer?.masksToBounds = true
        box.layer?.borderWidth = 1; box.layer?.borderColor = CGColor(gray: 1, alpha: 0.2)
        field.removeFromSuperview()
        field.frame = box.bounds
        field.autoresizingMask = [.width, .height]
        box.addSubview(field)
        DispatchQueue.main.async { [weak field] in if let field { field.window?.makeFirstResponder(field) } }
        return box
    }
    func updateNSView(_ box: NSView, context: Context) {}
}

/// Zoom buttons in the corner of the field.
struct ZoomButtons: View {
    let field: FieldView
    var body: some View {
        VStack(spacing: 7) {
            one("Larger", .plus) { field.zoom(by: 1.3) }; one("Smaller", .minus) { field.zoom(by: 1 / 1.3) }; one("Show everything", .wide) { field.fit() }
            VStack(spacing: 7) { turn("Turn left", "rotate.left") { field.onTurn?(-1) }; turn("Turn right", "rotate.right") { field.onTurn?(1) } }.padding(.top, 9)
        }
    }
    private func turn(_ name: String, _ symbol: String, _ work: @escaping () -> Void) -> some View {
        Button(action: work) { Image(systemName: symbol).font(.system(size: 14, weight: .semibold)) }.buttonStyle(RoundButton()).help(name).accessibilityLabel(name)
    }
    private func one(_ name: String, _ glyph: Glyph.Kind, _ work: @escaping () -> Void) -> some View {
        Button(action: work) { Glyph(kind: glyph) }.buttonStyle(RoundButton()).help(name).accessibilityLabel(name)
    }
}
/// Scrolls up and down. Its content gets a width that does not depend on whether there is a scroll bar; otherwise the window may never come to rest.
struct SteadyScroll<Content: View>: View {
    var margin = 28.0
    @ViewBuilder let content: (Double) -> Content
    var body: some View {
        GeometryReader { g in
            let width = max(100, g.size.width - margin * 2)
            ScrollView { content(width).frame(width: width).padding(.bottom, 20).padding(.leading, margin).frame(maxWidth: .infinity, alignment: .leading) }
        }
    }
}
struct Notice: View {
    let model: AppModel
    @Environment(\.accessibilityReduceMotion) private var calm
    var body: some View {
        Group { if let n = model.notice { Text(n).font(Craft.font(13, .bold)).fixedSize(horizontal: false, vertical: true).frame(maxWidth: 520).fixedSize().board().allowsHitTesting(false).transition(.opacity) } }
            .animation(calm ? nil : .easeOut(duration: 0.2), value: model.notice)
    }
}

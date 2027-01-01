import KeepCore
import NovrinUI
import SwiftUI

struct RootView: View {
    @Bindable var model: AppModel
    private static let sections = [
        AppSection("village", "Village", emblem: .keep, palette: .teal), AppSection("raids", "Raids", emblem: .raids, palette: .orange),
        AppSection("battles", "Battles", emblem: .battles, palette: .blue), AppSection("learn", "How to Play", emblem: .learn, palette: .pink),
        AppSection("festivals", "Festival", emblem: .keep, palette: .orange),
        AppSection("settings", "Settings", emblem: .settings, palette: .violet, atBottom: true),
    ]
    var body: some View {
        Shell(Self.sections, current: Binding { model.page.rawValue } set: { model.page = .init(rawValue: $0) ?? .village }, compact: model.page == .village || model.shownBattle != nil) { id in
            if let f = model.shownBattle, f.page.rawValue == id { FightPage(model: model, fight: f) } else {
                switch id {
                case "raids": RaidsPage(model: model)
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

/// Something about saved files that the user must know.
struct TroubleBar: View {
    let text: String, close: () -> Void
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Tone.warning).accessibilityHidden(true)
            Text(text).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            Button("OK", action: close).buttonStyle(.chip).help("Close (O)")
        }
        .foregroundStyle(.white).padding(14)
        .background(Color(hex: 0x1B1430, opacity: 0.97), in: .rect(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Tone.edge))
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

/// A button in the row above the field: a picture and a word.
struct ToolButton: View {
    let title: String, icon: String, help: String
    var isOn = false, showsTitle = true
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled
    @State private var isOver = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold)).frame(width: 17)
                if showsTitle { Text(title).font(.system(size: 13, weight: .semibold)).fixedSize() }
            }
            .padding(.horizontal, showsTitle ? 11 : 8).frame(height: 32)
            .background(.white.opacity(isOn ? 0.34 : isOver ? 0.24 : 0.13), in: .rect(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(isOn ? 0.5 : 0.16))).contentShape(Rectangle())
        }
        .buttonStyle(.plain).opacity(isEnabled ? 1 : 0.5).onHover { isOver = $0 && isEnabled }.help(help)
        .accessibilityLabel(title).accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
struct Pill: ViewModifier {
    func body(content: Content) -> some View {
        content.foregroundStyle(.white).padding(.horizontal, 16).padding(.vertical, 10)
            .background(Color(hex: 0x0C1C24, opacity: 0.93), in: .rect(cornerRadius: 15)).overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(.white.opacity(0.2)))
            .shadow(color: .black.opacity(0.3), radius: 12, y: 5)
    }
}
/// A card over the field.
struct Sheet_: ViewModifier {
    var width = 460.0
    func body(content: Content) -> some View {
        content.foregroundStyle(.white).padding(26).frame(maxWidth: width)
            .background(Color(hex: 0x0C1C24, opacity: 0.96), in: .rect(cornerRadius: 22)).overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.22)))
            .shadow(color: .black.opacity(0.45), radius: 30, y: 12).padding(16)
            .accessibilityElement(children: .contain).accessibilityAddTraits(.isModal)
    }
}
/// Zoom buttons in the corner of the field.
struct ZoomButtons: View {
    let field: FieldView
    var body: some View {
        VStack(spacing: 6) {
            one("Larger", "plus") { field.zoom(by: 1.3) }; one("Smaller", "minus") { field.zoom(by: 1 / 1.3) }; one("Show everything", "arrow.up.left.and.arrow.down.right") { field.fit() }
        }
    }
    private func one(_ name: String, _ icon: String, _ work: @escaping () -> Void) -> some View {
        Button(action: work) { Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundStyle(.white).frame(width: 30, height: 30).background(Color(hex: 0x0C1C24, opacity: 0.8), in: .rect(cornerRadius: 9)).overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.2))).contentShape(Rectangle()) }
            .buttonStyle(.plain).help(name).accessibilityLabel(name)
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
        Group { if let n = model.notice { Text(n).font(.system(size: 13, weight: .medium)).fixedSize(horizontal: false, vertical: true).frame(maxWidth: 520).fixedSize().modifier(Pill()).allowsHitTesting(false).transition(.opacity) } }
            .animation(calm ? nil : .easeOut(duration: 0.2), value: model.notice)
    }
}

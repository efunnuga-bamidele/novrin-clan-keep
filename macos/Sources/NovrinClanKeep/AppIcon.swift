import AppKit
import NovrinUI
import SwiftUI

/// The app's icon: the rendered Keep on the family's rounded square, on a green hill.
struct AppIcon: View {
    let keep: CGImage
    private let tile = RoundedRectangle(cornerRadius: 185, style: .continuous)
    var body: some View {
        ZStack {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x3CC0B2), Color(hex: 0x14707A)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color(hex: 0xFFE6A0).opacity(0.8), .clear], center: .init(x: 0.5, y: 0.42), startRadius: 20, endRadius: 430)
                Ellipse().fill(LinearGradient(colors: [Color(hex: 0x9AD552), Color(hex: 0x2F7A36)], startPoint: .top, endPoint: .bottom)).frame(width: 1240, height: 620).offset(y: 430)
            }
            .frame(width: 824, height: 824).clipShape(tile)
            .overlay(tile.strokeBorder(LinearGradient(colors: [.white.opacity(0.6), .white.opacity(0.1)], startPoint: .top, endPoint: .bottom), lineWidth: 6))
            Image(decorative: keep, scale: 1).resizable().interpolation(.high).scaledToFit().frame(width: 800, height: 800).shadow(color: .black.opacity(0.35), radius: 18, y: 14)
        }
        .frame(width: 1024, height: 1024)
    }

    /// `App --export-icon icon.png` draws the icon and stops. Without the picture, which the packaging script adds later, it is the emblem.
    @MainActor static func runIfAsked() {
        let a = CommandLine.arguments
        if a.count == 3, a[1] == "--export-icon", let keep = Art.icon() {
            let r = ImageRenderer(content: AppIcon(keep: keep))
            guard let i = r.cgImage, let d = NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:]), (try? d.write(to: URL(fileURLWithPath: a[2]))) != nil else { exit(1) }
            exit(0)
        }
        IconExport.runIfAsked(emblem: .keep, palette: .teal)
    }
}

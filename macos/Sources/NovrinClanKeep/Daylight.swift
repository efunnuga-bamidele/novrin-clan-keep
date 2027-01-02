import KeepCore
import KeepView
import SwiftUI

/// The light over the field: the time of day, and how much of the next one there is already. There are pictures for the day and for the evening; the four times are made of them by two colours: everything on the field is multiplied with the tint, and then the haze is added as light.
struct DayLight: Equatable, Sendable {
    var time = DayTime.noon, turning = 0.0
    /// Whether the pictures of the day belong to it. They change in the middle of dusk and dawn.
    var isLight: Bool { Self.isDay(turning < 0.5 ? time : time.next) }
    private static func isDay(_ t: DayTime) -> Bool { t == .morning || t == .noon }
    private static func tint(_ t: DayTime) -> RGB {
        switch t { case .morning: RGB(0.97, 0.82, 0.68); case .noon: RGB(1, 1, 1); case .evening: RGB(1, 0.92, 0.8); case .night: RGB(0.76, 0.8, 0.98) }
    }
    private static func haze(_ t: DayTime) -> RGB {
        switch t { case .morning: RGB(0.07, 0.035, 0.03); case .noon: .zero; case .evening: RGB(0.2, 0.095, 0.03); case .night: RGB(0, 0.01, 0.045) }
    }
    /// With it the pictures of the day are about as dark as those of the evening, so that hardly more than the lamps is new when they change places.
    private static func middle(_ isLight: Bool) -> RGB { isLight ? RGB(0.48, 0.52, 0.72) : RGB(1, 1, 1) }
    /// The colour for the pictures that are seen just now. The new ones may come later than the light asks for them.
    func tint(on isLight: Bool) -> RGB { blend(on: isLight, Self.tint, Self.middle(isLight)) }
    func haze(on isLight: Bool) -> RGB { blend(on: isLight, Self.haze, .zero) }
    private func blend(on isLight: Bool, _ of: (DayTime) -> RGB, _ middle: RGB) -> RGB {
        func blend(_ a: RGB, _ b: RGB, _ t: Double) -> RGB { a + (b - a) * min(1, max(0, t)) }
        let isFrom = Self.isDay(time) == isLight, isTo = Self.isDay(time.next) == isLight
        return switch (isFrom, isTo) {
        case (true, true): blend(of(time), of(time.next), turning)
        case (true, false): blend(of(time), middle, turning * 2)
        case (false, true): blend(middle, of(time.next), turning * 2 - 1)
        case (false, false): middle
        }
    }
}

/// What the sky does over the field.
struct FieldSky: Equatable, Sendable { var light = DayLight(), season = Season.spring, weather = Weather.clear }

extension AppModel {
    /// The light is the one that was chosen, or that of the battle that is shown, or of the clock of the village. Season and weather are always those of the battle or the village.
    var sky: FieldSky {
        let own = realm.sky ?? Sky(), b = shownBattle?.battle.setup
        let light = switch settings.light {
        case .system: DayLight(time: isSystemLight ? .noon : .evening)
        case .morning: DayLight(time: .morning)
        case .light: DayLight(time: .noon)
        case .dark: DayLight(time: .evening)
        case .night: DayLight(time: .night)
        case .cycle: b.map { DayLight(time: $0.time ?? .noon) } ?? DayLight(time: own.time, turning: own.turning)
        }
        return FieldSky(light: light, season: b.map { $0.season ?? .spring } ?? own.season, weather: b == nil ? own.weather : .clear)
    }
}

/// Season and time of day by the clock of the village, whatever light was chosen.
struct SkySign: View {
    let sky: Sky
    static func words(_ s: Sky) -> String { "\(s.season.name), \(s.time.name.lowercased()). \(s.season.about)" }
    private var icon: (name: String, color: UInt32) {
        switch sky.time { case .morning: ("sunrise.fill", 0xFFD27A); case .noon: ("sun.max.fill", 0xFFE066); case .evening: ("sunset.fill", 0xFF9C5A); case .night: ("moon.stars.fill", 0xBFD4FF) }
    }
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon.name).font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: icon.color)).frame(width: 20)
            Text("\(sky.season.name) · \(sky.time.name)").font(Craft.font(13)).foregroundStyle(.white).fixedSize()
        }
        .padding(.horizontal, 12).frame(height: 28).background(Craft.ink.opacity(0.78), in: .capsule).overlay { Capsule().strokeBorder(Craft.gold, lineWidth: 1.5) }
        .accessibilityElement(children: .ignore).accessibilityLabel(Self.words(sky))
    }
}

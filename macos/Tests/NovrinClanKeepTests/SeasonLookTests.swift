import AppKit
import KeepCore
import KeepView
@testable import NovrinClanKeep
import SpriteKit
import Testing

/// The seasons and the weather as they are seen.
@MainActor @Suite struct SeasonLookTests {
    /// The middle colour of what is solid in a picture.
    private func middle(_ p: NovrinClanKeep.Picture) -> SIMD3<Double> {
        let w = p.image.width, h = p.image.height, c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(p.image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let d = c.data!.assumingMemoryBound(to: UInt8.self)
        var s = SIMD3<Double>.zero, n = 0.0
        for i in stride(from: 0, to: w * h * 4, by: 4) where d[i + 3] > 250 { s += SIMD3(Double(d[i]), Double(d[i + 1]), Double(d[i + 2])); n += 255 }
        return s / max(1, n)
    }
    @Test func eachSeasonGivesItsLook() throws {
        let oak = try #require(Art.picture("vale.oak0", scale: 1, isNight: false))
        func look(_ s: Season) -> SIMD3<Double> { middle(Seasons.painted(oak, "thing oak 0", s, isNight: false)) }
        let summer = middle(oak), spring = look(.spring), autumn = look(.autumn), winter = look(.winter)
        #expect(look(.summer) == summer)
        #expect(spring.z > summer.z + 0.1, "blossom")
        #expect(autumn.x > autumn.y * 1.2 && summer.y > summer.x, "red and golden leaves")
        #expect(winter.z > summer.z + 0.15 && abs(winter.x - winter.y) < 0.12, "snow")
        // Snow by night is not as bright as by day
        let dark = try #require(Art.picture("vale.oak0", scale: 1, isNight: true))
        #expect(middle(Seasons.painted(dark, "thing oak 0", .winter, isNight: true)).y < winter.y * 0.75)
    }
    @Test func otherLandsAndPeopleHaveNoSeason() {
        for s in Season.allCases { #expect(Seasons.seen(.shore, s) == .summer && Seasons.seen(.vale, s) == s) }
        #expect(Seasons.part("fx.puff0") == nil && Seasons.part("archer-front-stand") == nil)
        #expect(Seasons.part("house 3") == .house && Seasons.part("thing oak 1") == .leaves(1) && Seasons.part("farm2.young") == .field)
        #expect(Grounds.Key(.shore, sharpness: 1, isNight: false, season: .winter) == Grounds.Key(.shore, sharpness: 1, isNight: false))
    }
    private func field() -> (FieldScene, FieldLook) {
        let f = FieldScene(grounds: Grounds { _ in .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in } })
        var l = FieldLook(); l.base = Demo.realm(4).base; l.season = .winter
        return (f, l)
    }
    @Test func withReduceMotionNothingFalls() {
        let (f, l) = field()
        var isCalm = false
        f.isCalm = { isCalm }
        f.sky = FieldSky(season: .winter, weather: .snow); f.show(l, sharpness: 1); f.isAlive = true
        #expect(f.weather.fall == .snow && f.weather.emitters >= 2)
        isCalm = true; f.isAlive = false
        #expect(f.weather.fall == nil && f.weather.emitters == 0 && f.weather.state.weather == .snow)
        f.sky.weather = .storm
        #expect(f.weather.fall == nil && f.weather.air.childNode(withName: "//lightning") == nil)
        isCalm = false; f.isAlive = true
        #expect(f.weather.fall == .rain && f.weather.air.childNode(withName: "//lightning") != nil && FieldWeather.brightest <= 0.3)
    }
    @Test func whatFallsGoesWithTheSeason() {
        #expect(FieldWeather.fall(.clear, .spring) == .petals && FieldWeather.fall(.clear, .autumn) == .leaves && FieldWeather.fall(.clear, .summer) == nil && FieldWeather.fall(.clear, .winter) == nil)
        #expect(FieldWeather.fall(.rain, .spring) == .rain && FieldWeather.fall(.mist, .winter) == nil)
    }
    @Test func aNewSeasonIsPaintedBesideTheMainThreadAndComesAtOnce() async throws {
        var (f, l) = field()
        func wait() async throws { for _ in 0..<6000 where !(f.isFinished && f.isGrounded) { try await Task.sleep(for: .milliseconds(5)) }; #expect(f.isFinished && f.isGrounded) }
        l.season = .summer; f.show(l, sharpness: 1); try await wait()
        f.isPatient = true
        f.isAlive = true
        let old = f.houseTextures, drawn = f.drawn.here, here = f.pathsDrawn.here
        var steps = 0
        f.onLight = { steps += 1; #expect(f.houseTextures == old && f.coverTime > 0.5, "softly") }
        l.season = .winter; f.show(l, sharpness: 1)
        #expect(f.seenSeason == .summer && f.houseTextures == old)
        try await wait()
        #expect(steps == 1 && f.seenSeason == .winter && f.drawn.here == drawn && f.pathsDrawn.here == here)
        for _ in 0..<400 where f.weather.emitters == 0 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(f.weather.emitters > 0 && f.weather.fall == nil, "smoke over the houses")
        #expect(Set(f.houseTextures.map(ObjectIdentifier.init)).isDisjoint(with: old.map(ObjectIdentifier.init)))
    }
}

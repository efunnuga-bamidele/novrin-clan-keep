import AppKit
import KeepCore
import KeepView
@testable import NovrinClanKeep
import SpriteKit
import Testing

/// The times of day as they are seen.
@MainActor @Suite struct SkyTests {
    @Test func everySettingGivesItsLight() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-sky-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false) { 1_000_000 }; m.hidesWelcome = true
        for (s, t, isLight) in [(Settings.Light.morning, DayTime.morning, true), (.light, .noon, true), (.dark, .evening, false), (.night, .night, false)] {
            m.settings.light = s
            #expect(m.sky.light == DayLight(time: t) && m.isLight == isLight && m.field.field.sky == m.sky && m.field.field.look.isLight == isLight, "\(s)")
        }
        m.settings.light = .system
        for isLight in [true, false] { m.isSystemLight = isLight; #expect(m.sky.light.time == (isLight ? .noon : .evening) && m.isLight == isLight) }
        // By itself it goes with the clock
        m.settings.light = .cycle
        for (t, isLight) in [(DayTime.morning, true), (.noon, true), (.evening, false), (.night, false)] {
            m.set(Demo.city(at: t, 180, now: m.now()))
            #expect(m.sky.light == DayLight(time: t) && m.isLight == isLight, "\(t)")
        }
    }
    @Test func theLightGoesOverWithoutAStep() {
        func light(_ s: Double) -> DayLight { let k = Sky(clock: s); return DayLight(time: k.time, turning: k.turning) }
        for s in stride(from: 0.0, to: Sky.day, by: 0.5) {
            let a = light(s), b = light(s + 0.5)
            #expect(a.isLight != b.isLight || abs(a.tint(on: a.isLight) - b.tint(on: b.isLight)).max() < 0.02 && abs(a.haze(on: a.isLight) - b.haze(on: b.isLight)).max() < 0.02, "\(s)")
            if a.isLight != b.isLight { #expect(abs(a.haze(on: a.isLight)).max() < 0.01 && abs(b.haze(on: b.isLight)).max() < 0.01) }
        }
        // The pictures change in the middle of dusk and dawn, and nowhere else
        #expect(light(689).isLight && !light(691).isLight && !light(1409).isLight && light(1411).isLight)
    }
    @Test func thePicturesOfTheEveningComeAllAtOnce() async throws {
        let f = FieldScene(grounds: Grounds { _ in .draw(CGRect(x: -2, y: -2, width: 4, height: 4), scale: 1, isNight: false) { _ in } })
        var l = FieldLook(); l.base = Demo.realm(4).base
        func wait() async throws { for _ in 0..<6000 where !(f.isFinished && f.isGrounded) { try await Task.sleep(for: .milliseconds(5)) }; #expect(f.isFinished && f.isGrounded) }
        f.show(l, sharpness: 1); try await wait()
        f.isPatient = true
        let old = f.houseTextures, paths = f.paths
        var steps = 0
        f.onLight = { steps += 1; #expect(f.houseTextures == old && f.paths === paths && f.isSeenLight, "until then all are old") }
        f.sky.light = DayLight(time: .evening)
        l.isLight = false; f.show(l, sharpness: 1)
        #expect(f.isSeenLight && f.houseTextures == old && !f.isFinished)
        try await wait()
        #expect(steps == 1 && !f.isSeenLight && f.paths !== paths && f.tone == f.sky.light.tint(on: false))
        #expect(Set(f.houseTextures.map(ObjectIdentifier.init)).isDisjoint(with: old.map(ObjectIdentifier.init)))
    }
    @Test func theGroundTurnsWithTheSeason() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clan-keep-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let m = AppModel(folder: folder, isReal: false) { 1000 }
        m.settings.hasRaiders = false
        var r = Realm(); r.pass(to: 999); r.pass(to: 1000)
        var d = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as? [String: Any])
        d["sky"] = ["clock": Sky.season - 5, "number": 7]
        m.set(try JSONDecoder().decode(Realm.self, from: JSONSerialization.data(withJSONObject: d)))
        let wasLight = m.isLight
        #expect(m.field.field.look.season == .spring)
        m.now = { 1010 }; m.tick()
        #expect(m.isLight == wasLight && m.sky.season == .summer && m.field.field.look.season == .summer)
    }
    @Test func theSignIsSpoken() { #expect(SkySign.words(Sky()) == "Spring, morning. Animals give 10% more.") }
}

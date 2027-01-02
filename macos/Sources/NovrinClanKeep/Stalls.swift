#if DEBUG
import AppKit
import KeepCore
import os

@_silgen_name("swift_demangle") private func demangled(_ name: UnsafePointer<CChar>, _ length: Int, _ out: UnsafeMutablePointer<CChar>?, _ size: UnsafeMutablePointer<Int>?, _ flags: UInt32) -> UnsafeMutablePointer<CChar>?

/// Finds out when the main thread does not answer, and what it does then. A thread of its own asks it every few milliseconds.
final class StallFinder: @unchecked Sendable {
    struct Block { let during: String, ms: Double, doing: String }
    private let lock = NSLock(), main: thread_t, top: UInt
    private var name = "start", blocks: [Block] = [], isOver = false
    /// From this many milliseconds on a block is noted.
    private let least: Double
    @MainActor init(least: Double = 30) {
        self.least = least
        main = pthread_mach_thread_np(pthread_self()); top = UInt(bitPattern: pthread_get_stackaddr_np(pthread_self()))
        let t = Thread { [self] in run() }
        t.qualityOfService = .userInteractive; t.start()
    }
    func begin(_ what: String) { lock.withLock { name = what } }
    func end() -> [Block] { lock.withLock { isOver = true; return blocks } }
    private func run() {
        let frames = UnsafeMutablePointer<UInt>.allocate(capacity: 200)
        while !lock.withLock({ isOver }) {
            let answer = DispatchSemaphore(value: 0), asked = DispatchTime.now(), what = lock.withLock { name }
            DispatchQueue.main.async { answer.signal() }
            var seen: [String: Int] = [:], wait = least
            while answer.wait(timeout: .now() + wait / 1000) == .timedOut {
                let n = look(frames)
                let own = (0..<n).compactMap { Self.own(frames[$0]) }.prefix(3).joined(separator: " < ")
                seen[own, default: 0] += 1; wait = 10
            }
            let ms = Double(DispatchTime.now().uptimeNanoseconds - asked.uptimeNanoseconds) / 1e6
            if ms >= least { lock.withLock { blocks.append(Block(during: what, ms: ms, doing: seen.max { $0.value < $1.value }?.key ?? "")) } }
            usleep(3000)
        }
        frames.deallocate()
    }
    /// The places the main thread came from. Nothing is allocated while it stands still: it may hold the lock of the memory.
    private func look(_ frames: UnsafeMutablePointer<UInt>) -> Int {
        var n = 0
        #if arch(arm64)
        guard thread_suspend(main) == KERN_SUCCESS else { return 0 }
        var s = arm_thread_state64_t(), count = mach_msg_type_number_t(MemoryLayout<arm_thread_state64_t>.size / 4)
        let r = withUnsafeMutablePointer(to: &s) { $0.withMemoryRebound(to: natural_t.self, capacity: Int(count)) { thread_get_state(main, ARM_THREAD_STATE64, $0, &count) } }
        if r == KERN_SUCCESS {
            frames[0] = UInt(s.__pc); frames[1] = UInt(s.__lr); n = 2
            var at = UInt(s.__fp), low = UInt(s.__sp)
            while n < 200, at >= low, at + 16 <= top, at % 8 == 0 { let p = UnsafePointer<UInt>(bitPattern: at)!; frames[n] = p[1] & 0x7FFF_FFFF_FFFF; n += 1; low = at + 16; at = p[0] }
        }
        thread_resume(main)
        #endif
        return n
    }
    private static let image = Bundle.main.executablePath ?? ""
    /// The name of a function of this program.
    private static func own(_ at: UInt) -> String? {
        var i = Dl_info()
        guard dladdr(UnsafeRawPointer(bitPattern: at), &i) != 0, let file = i.dli_fname, (String(cString: file) as NSString).lastPathComponent == (image as NSString).lastPathComponent, let s = i.dli_sname else { return nil }
        guard let d = demangled(s, strlen(s), nil, nil, 0) else { return String(cString: s) }
        defer { free(d) }
        let text = String(cString: d).replacingOccurrences(of: "NovrinClanKeep.", with: "").replacingOccurrences(of: "KeepCore.", with: "")
        return text.hasPrefix("reabstraction") || text.contains("_main") ? nil : String(text.prefix(70))
    }
}

/// `NOVRIN_SCENE=stalls`: plays through everything in the patient way of the real window, twice: the second time all sheets have been given back.
@MainActor enum Stalls {
    private static func memory() -> Double { var i = task_vm_info_data_t(), n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / 4); _ = withUnsafeMutablePointer(to: &i) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }; return Double(i.phys_footprint) / 1e6 }
    static func play(_ m: AppModel, seconds: Double) async {
        let began = CACurrentMediaTime()
        // Made before anything is measured
        var army = Demo.modern(), city = Demo.city(), full = Chronicle()
        for n in [3, 12, 22, 16] {
            m.set(Demo.realm(8, army: 1)); m.scout(.village(n)); Demo.lead(m, side: 4, seconds: 160)
            if let f = m.fight, let r = f.report { for d in 0..<15 { full.add(r, Replay(f.battle), date: Double(n * 100 + d)) } }
            m.close()
        }
        m.set(full)
        m.page = .village
        army.paint { b in b = city.base }
        city = army
        m.field.field.isPatient = true
        Thumbs.store.isPatient = true
        // As the real window does, but at once: the lists are opened after a few seconds
        if ProcessInfo.processInfo.environment["NOVRIN_AHEAD"] != nil { let before = memory(); Thumbs.store.prepare(Thumbs.lists(m.realm)); try? await Task.sleep(for: .seconds(6)); print(String(format: "ahead: %d pictures, %.1f MB kept, footprint %+.0f MB", Thumbs.store.count, Double(Thumbs.store.bytes) / 1e6, memory() - before)) }
        m.field.field.onFrame = { m.frame($0) }
        var most = memory()
        let finder = StallFinder(), pause = seconds / 120
        func step(_ name: String, _ times: Double = 1, _ work: () -> Void) async {
            if ProcessInfo.processInfo.environment["NOVRIN_TELL"] != nil { FileHandle.standardError.write(Data("\(Int(CACurrentMediaTime() - began)) s  \(name)\n".utf8)) }
            finder.begin(name); work()
            try? await Task.sleep(for: .seconds(pause * times))
            most = max(most, memory())
        }
        for round in ["", "again: "] {
            await step(round + "a city opened", 3) { m.set(city) }
            for p in [AppModel.Panel.build, .army, .smithy, .life] { await step(round + "panel \(p)") { m.panel = p }; if p == .build { for n in AppModel.buildGroups.indices { await step(round + "build tab \(n)", 0.5) { m.openTab(n) } } }; await step(round + "panel closed", 0.5) { m.panel = nil } }
            for p in AppModel.Page.allCases where p != .village { await step(round + "page \(p)", 1.5) { m.page = p }; await step(round + "back to the village") { m.page = .village } }
            let kind = Kind.flak
            await step(round + "a building in the hand") { m.choose(kind) }
            await step(round + "it is carried") { for d in 0..<4 { m.field.onHover?(Double(10 + d), 12) } }
            await step(round + "it is placed") { if let s = m.realm.base.places(kind).first { m.field.onHover?(Double(s.x) + 1, Double(s.y) + 1); _ = m.field.onPress?(Double(s.x) + 1, Double(s.y) + 1); m.field.onRelease?(Double(s.x) + 1, Double(s.y) + 1, true) }; m.letGo() }
            if let b = m.realm.base.buildings.last { await step(round + "picked") { m.pick(.building(b.id)) }; await step(round + "sold") { m.sell(b.id) } }
            await step(round + "walls drawn") { m.choose(.wall); for s in m.realm.base.places(.wall).prefix(8) { _ = m.field.onPress?(Double(s.x) + 0.5, Double(s.y) + 0.5); m.field.onRelease?(Double(s.x) + 0.5, Double(s.y) + 0.5, true) }; m.letGo(); m.letGo() }
            for f in [0.01, 2, 2, 2, 2] { await step(round + "zoom") { m.field.zoom(by: f) } }
            await step(round + "zoom") { m.field.fit() }
            await step(round + "evening", 2) { m.settings.light = .dark }
            await step(round + "day", 2) { m.settings.light = .light }
            await step(round + "a raid is scouted", 2) { m.scout(.village(16)) }
            await step(round + "the raid is fought", 12) { if let f = m.fight { f.speed = 4; for side in 0..<8 { if let p = Captain.spot(f.battle.setup.base, side * 2) { for t in Troop.allCases where f.battle.left[t] > 0 { m.choose(.troop(t)); for _ in 0..<12 where f.battle.left[t] > 0 { m.order(Double(p.0) / 1000, Double(p.1) / 1000) } } } } } }
            await step(round + "the raid ends", 2) { m.callHome(isSure: true); m.close() }
            await step(round + "a defence", 6) { m.page = .village; m.meetRaiders(); m.fight?.speed = 4 }
            await step(round + "the defence ends", 2) { m.callHome(); m.close() }
            await step(round + "a replay", 4) { if let e = m.chronicle.entries.first { m.watch(e) } }
            await step(round + "another moment of it", 2) { m.seek(200) }
            await step(round + "the replay is closed", 2) { m.close(); m.page = .village }
            await step(round + "saving") { m.leave() }
            if round.isEmpty { await step("rest", 7) {} }
        }
        let all = finder.end()
        var worst: [String: (ms: Double, count: Int, doing: String)] = [:]
        for b in all { let w = worst[b.during]; worst[b.during] = (max(b.ms, w?.ms ?? 0), (w?.count ?? 0) + 1, b.ms > w?.ms ?? 0 ? b.doing : w!.doing) }
        for (k, v) in worst.sorted(by: { $0.value.ms > $1.value.ms }) { print(String(format: "%5.0f ms  %2d x  %@  |  %@", v.ms, v.count, k, v.doing)) }
        print(String(format: "stalls: %d blocks over 30 ms, %d over 50 ms, worst %.0f ms, most memory %.0f MB", all.count, all.count { $0.ms > 50 }, all.map(\.ms).max() ?? 0, most))
    }
    /// `NOVRIN_SCENE=largest`, or `largest4` for the old end of the land: the gaps between frames and the steps of a battle in one village.
    static func largest(_ m: AppModel, _ r: Realm, seconds: Double) async {
        print("land \(r.base.land.count), \(r.base.buildings.count) buildings, \(r.base.walls.count) walls, \(r.base.ground.count) laid; sound \(r.base.isSound)")
        var home = r, steps: [Double] = [], most = 0
        let start = CACurrentMediaTime(), attack = home.beginAttack(7), planned = (CACurrentMediaTime() - start) * 1000
        if var show = attack.map(Replay.Player.init) {
            while !show.isAtEnd { let a = CACurrentMediaTime(); show.advance(); steps.append((CACurrentMediaTime() - a) * 1000); most = max(most, show.battle.fighters.count { $0.isUp }) }
            let sorted = steps.sorted(), late = steps.firstIndex(of: sorted.last ?? 0) ?? 0
            print(String(format: "battle: planned in %.0f ms; %d steps, most %d fighters, middle %.2f ms, 99th %.2f ms, slowest %.2f ms (step %d), all %.0f ms", planned, steps.count, most, sorted[steps.count / 2], sorted[steps.count * 99 / 100], sorted.last!, late, steps.reduce(0, +)))
        }
        var plans: [Double] = []
        for n in 1...24 { var h = r; let a = CACurrentMediaTime(); _ = h.beginAttack(UInt64(n)); plans.append((CACurrentMediaTime() - a) * 1000) }
        print(String(format: "24 battles planned whole: middle %.0f ms, longest %.0f ms", plans.sorted()[12], plans.max()!))
        print("Keep 20 provides for \(Kind.buildings.map { $0.count(keep: Rules.top) }.reduce(0, +)) buildings and \(Kind.wall.count(keep: Rules.top)) walls")
        m.isWatched = true; m.field.field.isPatient = true; Thumbs.store.isPatient = true
        let finder = StallFinder(), v = m.field
        var gaps: [Double] = [], last = 0.0, each: () -> Void = {}
        m.field.field.onFrame = { t in let a = CACurrentMediaTime(); if last > 0 { gaps.append((a - last) * 1000) }; last = a; each(); m.frame(t); v.wake() }
        func step(_ name: String, each1: @escaping () -> Void = {}, work: () -> Void = {}) async {
            let used = Measure.used()
            finder.begin(name); gaps = []; last = CACurrentMediaTime(); each = each1; work(); v.wake()
            try? await Task.sleep(for: .seconds(seconds / 10))
            let g = gaps.sorted()
            print(String(format: "%@: %d frames, middle %.1f, 99th %.1f, longest %.0f ms, %.0f MB, %.1f s of a processor", name, g.count, g.isEmpty ? 0 : g[g.count / 2], g.isEmpty ? 0 : g[g.count * 99 / 100], g.last ?? 0, memory(), Measure.used() - used))
        }
        await step("opened", work: { m.set(r) })
        await step("rest")
        var n = 0.0
        await step("panning", each1: { n += 0.05; v.look(at: 16 + 20 * cos(n), 16 + 20 * sin(n)) }, work: { v.zoom(by: 2.5) })
        n = 0
        await step("zooming", each1: { n += 0.05; v.zoom(by: exp(sin(n) * 0.06)) }, work: { v.fit() })
        await step("turning", work: { m.turnView(1) })
        await step("turning back", work: { m.turnView(-1) })
        await step("sold", work: { if let b = m.realm.base.buildings.last { m.sell(b.id) } })
        await step("in the hand", work: { m.choose(.nest) })
        await step("placing", work: { if let s = m.realm.base.places(.nest).first { v.onHover?(Double(s.x) + 1, Double(s.y) + 1); _ = v.onPress?(Double(s.x) + 1, Double(s.y) + 1); v.onRelease?(Double(s.x) + 1, Double(s.y) + 1, true) } })
        await step("raiders near", work: { m.letGo(); m.callRaiders() })
        await step("battle entered", work: { m.letRaidersCome() })
        await step("battle")
        await step("battle closed", work: { m.callHome(); m.close() })
        for b in finder.end().sorted(by: { $0.ms > $1.ms }).prefix(6) { print(String(format: "  block %.0f ms  %@ | %@", b.ms, b.during, String(b.doing.prefix(230)))) }
    }
}
#endif

import Foundation

/// Why a saved file was not taken.
public enum Trouble: Equatable, Sendable {
    /// Renamed to `kept`. `older`: the copy that was taken instead.
    case damaged(kept: String, older: String?)
    case newer
    case unreadable(String)
    /// The file stays where it is, and this copy was taken instead.
    case older(String)
}

/// One saved file. It never overwrites what it could not read: a damaged file is renamed, one of a newer version stays and gets a neighbour.
public final class Shelf<Value: Codable> {
    public static var version: Int { 1 }
    private struct Head: Decodable { let version: Int }
    private struct Whole: Codable { let version: Int, content: Value }
    public let folder: URL, name: String
    /// How many older copies are kept.
    let copies: Int
    /// Where this version saves. Nil: nothing can be saved safely.
    public private(set) var file: URL?
    private var lastCopy: Date?
    public init(folder: URL, name: String, copies: Int = 0) { self.folder = folder; self.name = name; self.copies = copies }
    /// Copies belong to one file: `village.json`, or what this version keeps beside a file that is not its own.
    private func older(_ n: Int, of file: URL) -> URL { folder.appendingPathComponent("\(file.deletingPathExtension().lastPathComponent) older \(n).json") }
    private func copies(of files: [URL]) -> [URL] { files.flatMap { f in (1..<(copies + 1)).map { older($0, of: f) } } }

    /// Reads the file, and decides where to save from now on.
    public func load(isSound: (Value) -> Bool = { _ in true }) -> (value: Value?, troubles: [Trouble]) {
        let own = folder.appendingPathComponent("\(name).json"), beside = folder.appendingPathComponent("\(name) v\(Self.version).json")
        let first = read(own, isSound)
        if let v = first.value { file = own; return (v, []) }
        if let t = first.trouble, !first.isFree {
            // It stays as it is; this version has a file of its own beside it
            let second = read(beside, isSound)
            file = second.isFree ? beside : nil
            if second.value == nil, second.isFree {
                let broken: String? = if case .damaged(let k, _)? = second.trouble { k } else { nil }
                for url in copies(of: [beside, own]) { if let v = peek(url, isSound) { return (v, [t, broken.map { .damaged(kept: $0, older: url.lastPathComponent) } ?? .older(url.lastPathComponent)]) } }
            }
            return (second.value, [t] + [second.trouble].compactMap { $0 })
        }
        file = own
        // Gone or damaged. What this version kept beside a newer file, or an older copy, is better than nothing
        let kept: String? = if case .damaged(let k, _)? = first.trouble { k } else { nil }
        for url in [beside] + copies(of: [own, beside]) {
            guard let v = peek(url, isSound) else { continue }
            return (v, [.damaged(kept: kept ?? "", older: url.lastPathComponent)])
        }
        return (nil, [first.trouble].compactMap { $0 })
    }
    /// Reads without touching anything.
    private func peek(_ url: URL, _ isSound: (Value) -> Bool) -> Value? {
        guard let d = try? Data(contentsOf: url), let w = try? JSONDecoder().decode(Whole.self, from: d), w.version == Self.version, isSound(w.content) else { return nil }
        return w.content
    }
    /// `isFree`: the place may be written to.
    private func read(_ url: URL, _ isSound: (Value) -> Bool) -> (value: Value?, trouble: Trouble?, isFree: Bool) {
        var info = stat()
        guard lstat(url.path, &info) == 0 else { return errno == ENOENT ? (nil, nil, true) : (nil, .unreadable(String(cString: strerror(errno))), false) }
        let data: Data
        do { data = try Data(contentsOf: url) } catch { return (nil, .unreadable(error.localizedDescription), false) }
        if let head = try? JSONDecoder().decode(Head.self, from: data), head.version > Self.version { return (nil, .newer, false) }
        if let w = try? JSONDecoder().decode(Whole.self, from: data), w.version == Self.version, isSound(w.content) { return (w.content, nil, true) }
        // Never overwrites, whatever lies there
        for n in 1...999 {
            let kept = "\(url.deletingPathExtension().lastPathComponent) damaged \(n).json"
            if renamex_np(url.path, folder.appendingPathComponent(kept).path, UInt32(RENAME_EXCL)) == 0 { return (nil, .damaged(kept: kept, older: nil), true) }
            if errno != EEXIST { break }
        }
        return (nil, .unreadable("It is damaged and cannot be renamed."), false)
    }

    /// Writes beside the file, brings it to the disk, then swaps.
    public func save(_ value: Value) throws {
        guard let file else { throw CocoaError(.fileWriteNoPermission) }
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        let data = try e.encode(Whole(version: Self.version, content: value))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        keepCopy(of: file)
        let new = folder.appendingPathComponent(".\(file.lastPathComponent).new")
        let f = open(new.path, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0o600)
        guard f >= 0 else { throw Self.error() }
        do {
            let h = FileHandle(fileDescriptor: f, closeOnDealloc: false)
            defer { close(f) }
            try h.write(contentsOf: data)
            guard fsync(f) == 0 else { throw Self.error() }
        }
        guard rename(new.path, file.path) == 0 else { throw Self.error() }
    }
    /// Before the first change after a start, and then at most every ten minutes, the file as it was moves one place back. Copies younger than ten minutes are left alone.
    private func keepCopy(of file: URL) {
        guard copies > 0, lastCopy.map({ abs($0.timeIntervalSinceNow) > 600 }) ?? true else { return }
        lastCopy = Date()
        let m = FileManager.default
        guard m.fileExists(atPath: file.path) else { return }
        if let d = (try? m.attributesOfItem(atPath: older(1, of: file).path))?[.modificationDate] as? Date, abs(d.timeIntervalSinceNow) < 600 { return }
        // First a whole copy, then the places move: whenever this stops, no copy is lost but the last
        let fresh = folder.appendingPathComponent(".\(name).copy")
        try? m.removeItem(at: fresh)
        guard (try? m.copyItem(at: file, to: fresh)) != nil else { return }
        try? m.setAttributes([.modificationDate: Date()], ofItemAtPath: fresh.path)
        for n in stride(from: copies, to: 1, by: -1) { _ = rename(older(n - 1, of: file).path, older(n, of: file).path) }
        _ = rename(fresh.path, older(1, of: file).path)
    }
    private static func error() -> NSError { NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) }
}

/// True for the first app that uses this folder, until it ends.
public final class Lock {
    private let file: Int32
    public init?(folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        file = open(folder.appendingPathComponent(".lock").path, O_RDWR | O_CREAT | O_CLOEXEC, 0o600)
        // Without a lock file (a full or read-only disk) the app runs all the same
        if file >= 0, flock(file, LOCK_EX | LOCK_NB) != 0, errno == EWOULDBLOCK { close(file); return nil }
    }
    deinit { if file >= 0 { close(file) } }
}

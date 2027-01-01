import Foundation

// KeepArt <folder> [names]: renders everything, or only what begins with one of the names, into the folder
let args = CommandLine.arguments
guard args.count > 1 else { print("KeepArt <folder> [names]"); exit(2) }
let folder = URL(fileURLWithPath: args[1]), only = args.dropFirst(2)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
var pack = Pack()
for one in Houses.all where only.isEmpty || only.contains(where: one.name.hasPrefix) {
    let began = Date()
    pack.add(one.name, size: one.size, Light.render(one.model(), one.box))
    print(one.name, String(format: "%.1f s", Date().timeIntervalSince(began)))
}
try pack.write(to: folder)

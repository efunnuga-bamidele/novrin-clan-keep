import Foundation
import KeepView

// KeepArt [sets]: renders these sets (see `ArtIndex.sets`), or all, into the app's sources. Run it in macos/
// KeepArt --turf <sets>: renders only what other lands change in the pictures of these sets
// KeepArt --icon: renders the Keep of the app's icon
// KeepArt --look <folder> <names>: renders what begins with one of the names into single files to look at
let sets: [String: [Look]] = ["defences": Defences.all, "economy": Economy.all, "modern": Modern.all, "troops": Troops.all, "machines": Machines.all, "riders": Riders.all, "lands": Lands.all, "things": Things.all, "weapons": Weapons.all, "people": People.all, "food": Food.all, "industry": Industry.all, "trade": Trade.all, "crowd": Crowd.all, "ways": Ways.all, "traffic": Traffic.all, "folk": Villagers.all, "goods": Goods.all, "effects": Effects.all, "guard": Guard.all, "halls": Halls.all, "heroes1": Heroes.first.flatMap(Heroes.looks), "heroes2": Heroes.second.flatMap(Heroes.looks), "keepsakes": Keepsakes.all].merging(Beasts.sets) { a, _ in a }
func render(_ one: Look) -> Shot {
    let began = Date(), shot = Light.render(one.model(), one.box, isTurned: one.isTurned)
    print(one.name, String(format: "%.1f s", Date().timeIntervalSince(began)))
    return shot
}
func stop(_ words: String) -> Never { print(words); exit(2) }

let args = Array(CommandLine.arguments.dropFirst())
if args.first == "--icon" {
    // The Keep in the app's icon
    try Pack.save(Light.render(Economy.keep2(false), CGRect(x: -140, y: -150, width: 280, height: 280), shadow: 0, scale: 4), to: URL(fileURLWithPath: "Sources/NovrinClanKeep/Art/icon.png"))
} else if args.first == "--look" {
    guard args.count > 2 else { stop("KeepArt --look <folder> <names>") }
    let folder = URL(fileURLWithPath: args[1])
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for one in ArtIndex.sets.flatMap({ sets[$0] ?? [] }) where args.dropFirst(2).contains(where: one.name.hasPrefix) { try Pack.save(render(one), to: folder.appendingPathComponent("\(one.name).png")) }
} else {
    let folder = URL(fileURLWithPath: "Sources/NovrinClanKeep/Art")
    guard FileManager.default.fileExists(atPath: folder.path) else { stop("There is no \(folder.path). Run this in macos/") }
    let isTurf = args.first == "--turf", args = isTurf ? Array(args.dropFirst()) : args
    if let n = args.first(where: { sets[$0] == nil }) { stop("There is no set \(n), only: \(ArtIndex.sets.joined(separator: ", "))") }
    for set in args.isEmpty ? ArtIndex.sets : args {
        if !isTurf {
            var pack = Pack()
            for one in sets[set]! { pack.add(one.name, size: one.size, render(one)) }
            try pack.write(set, to: folder)
        }
        try Pack.turf(set, sets[set]!, to: folder)
    }
}

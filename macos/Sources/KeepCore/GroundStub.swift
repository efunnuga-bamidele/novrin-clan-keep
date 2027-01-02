// Stands in until the village pays for its ground
extension Realm {
    public func whyNotLay(_ g: Ground) -> Refusal? { nil }
    public mutating func lay(_ g: Ground, at s: Spot) throws(Refusal) { let b = base; guard b.isLand(s), b.building(at: s) == nil, !b.walls.contains(s) else { throw .place }; paint { $0.ground[s] = g } }
    public mutating func clear(at s: Spot) throws(Refusal) { paint { $0.ground[s] = nil } }
}

import CoreGraphics

public struct WalkCycle {
    private var distance: CGFloat = 0

    public init() {}

    public var frame: Int { Int(distance / 8) }

    public mutating func advance(displacement: CGFloat) {
        distance = (distance + abs(displacement)).truncatingRemainder(dividingBy: 48)
    }
}

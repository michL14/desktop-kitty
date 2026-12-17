public struct SleepHoverCounter {
    private var entries = 0
    private var armed = false
    public private(set) var didEnter = false

    public init() {}

    public mutating func observe(isOverCat: Bool) -> Bool {
        didEnter = false
        guard isOverCat else {
            armed = true
            return false
        }
        guard armed else { return false }
        armed = false
        didEnter = true
        entries += 1
        if entries == 3 {
            entries = 0
            return true
        }
        return false
    }

    public mutating func pause() {
        armed = false
        didEnter = false
    }

    public mutating func reset() {
        entries = 0
        armed = false
        didEnter = false
    }
}

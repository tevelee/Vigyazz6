/// SplitMix64. Indexing the stream lets us replay game N without simulating games 1..<N.
struct RandomStream {
    private static let step: UInt64 = 0x9E3779B97F4A7C15
    private var state: UInt64

    init(seed: UInt64, skipping count: Int = 0) {
        state = seed &+ (Self.step &* UInt64(count))
    }

    mutating func next() -> UInt64 {
        state &+= Self.step
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    // Specify the bounded draw and shuffle here so replay is independent of stdlib changes.
    mutating func index(below bound: Int) -> Int {
        let n = UInt64(bound)
        let threshold = (0 &- n) % n
        var draw = next()
        while draw < threshold { draw = next() }
        return Int(draw % n)
    }

    /// The prefix is a uniform sample without replacement, even for an already shuffled array.
    mutating func sample(_ count: Int, from values: inout [Int]) {
        for i in 0..<count {
            values.swapAt(i, i + index(below: values.count - i))
        }
    }
}

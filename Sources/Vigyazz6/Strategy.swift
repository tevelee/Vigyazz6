struct Decision: Equatable {
    let index: Int
    var sampledCosts: [Int] = []
}

/// The hand is sorted. Public history includes cards in previously collected rows.
struct Observation {
    let hand: [Int]
    let table: Table
    let revealed: Set<Int>
    let opponents: Int

    var unseen: [Int] {
        deck.filter { !revealed.contains($0) && !hand.contains($0) }
    }
}

enum Strategy: String, CaseIterable {
    case smallest, largest
    case secondSmallest = "second-smallest"
    case secondLargest = "second-largest"
    case random, greedy, closest, shortest
    case cheapReset = "cheap-reset"
    case monteCarlo = "monte-carlo"

    static let samples = 32

    func decide(_ view: Observation, seed: UInt64) -> Decision {
        let hand = view.hand
        let last = hand.count - 1
        guard last > 0 else { return Decision(index: 0) }
        var random = RandomStream(seed: seed)
        switch self {
        case .smallest: return Decision(index: 0)
        case .largest: return Decision(index: last)
        case .secondSmallest: return Decision(index: 1)
        case .secondLargest: return Decision(index: last - 1)
        case .random: return Decision(index: random.index(below: hand.count))
        case .monteCarlo: return estimateCosts(view, using: &random)
        case .greedy, .closest, .shortest, .cheapReset:
            // Rank by projected penalty, then by the policy's preference, then by card.
            func rank(_ card: Int) -> (Int, Int, Int) {
                let move = view.table.placement(for: card)
                let row = view.table.rows[move.row]
                if self == .cheapReset && move.belowAll && move.cost <= 2 {
                    return (-1, 0, card)
                }
                if self == .greedy || move.cost > 0 { return (move.cost, 0, card) }
                let preference = self == .shortest ? row.cards.count : card - row.end
                return (0, preference, card)
            }
            let ranks = hand.map(rank)
            return Decision(index: hand.indices.min { ranks[$0] < ranks[$1] }!)
        }
    }

    private func estimateCosts(_ view: Observation, using random: inout RandomStream) -> Decision {
        var pool = view.unseen
        var costs = Array(repeating: 0, count: view.hand.count)
        for _ in 0..<Self.samples {
            random.sample(view.opponents, from: &pool)
            let plays = pool.prefix(view.opponents).sorted()
            // All candidates face the same sampled plays. Only smaller plays act first,
            // so one forward pass evaluates the whole hand without playing our own cards.
            var trial = view.table
            var next = 0
            for (i, card) in view.hand.enumerated() {
                while next < plays.count && plays[next] < card {
                    trial.apply(plays[next])
                    next += 1
                }
                costs[i] += trial.placement(for: card).cost
            }
        }
        let best = costs.indices.min { costs[$0] < costs[$1] }!
        return Decision(index: best, sampledCosts: costs)
    }
}

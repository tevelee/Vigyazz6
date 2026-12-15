struct Standing: Equatable {
    let strategy: Strategy
    var outright = 0
    var shared = 0
    var points = 0
    var winningPoints = 0
    // 2520 is divisible by every possible number of winners (1...10).
    // Compare exact fractional wins even when strategies have different tie patterns.
    static let unit = 2520
    var credit = 0

    var meanWinningScore: Double? {
        guard outright + shared > 0 else { return nil }
        return Double(winningPoints) / Double(outright + shared)
    }
}

struct Standings {
    private var seats: [Standing]
    private(set) var games = 0
    private(set) var rounds = 0

    init(strategies: [Strategy]) {
        seats = strategies.map { Standing(strategy: $0) }
    }

    mutating func record(_ result: Result) {
        games += 1
        rounds += result.rounds
        for seat in seats.indices {
            seats[seat].points += result.scores[seat]
        }
        let winners = result.winners
        for seat in winners {
            seats[seat].credit += Standing.unit / winners.count
            seats[seat].winningPoints += result.scores[seat]
            if winners.count == 1 { seats[seat].outright += 1 }
            else { seats[seat].shared += 1 }
        }
    }

    var ranked: [Standing] {
        seats.sorted {
            if $0.credit != $1.credit { return $0.credit > $1.credit }
            return $0.points < $1.points
        }
    }
}

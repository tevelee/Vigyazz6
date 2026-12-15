struct Play: Equatable {
    let seat: Int
    let card: Int
    let placement: Placement
}

struct Turn: Equatable {
    let round: Int
    let number: Int
    let table: Table
    let hands: [[Int]]
    let decisions: [Decision]
    let plays: [Play]
    let scores: [Int]

    func card(_ seat: Int) -> Int { hands[seat][decisions[seat].index] }
}

struct Result: Equatable {
    let rounds: Int
    let scores: [Int]

    var winners: [Int] {
        let lowest = scores.min()!
        return scores.indices.filter { scores[$0] == lowest }
    }
}

struct Simulation {
    var strategies = Strategy.allCases
    var threshold = 66
    var seed: UInt64 = 42

    func gameSeed(_ number: Int) -> UInt64 {
        var stream = RandomStream(seed: seed, skipping: number - 1)
        return stream.next()
    }

    func run(game: Int, trace: ((Turn) -> Void)? = nil) -> Result {
        var rounds = RandomStream(seed: gameSeed(game))
        var scores = Array(repeating: 0, count: strategies.count)
        var round = 0
        repeat {
            round += 1
            var seeds = RandomStream(seed: rounds.next())
            var deal = RandomStream(seed: seeds.next())
            var cards = Array(deck)
            let dealt = handSize * strategies.count
            deal.sample(dealt + rowCount, from: &cards)
            var hands = strategies.indices.map { seat in
                cards[(seat * handSize)..<((seat + 1) * handSize)].sorted()
            }
            let starters = cards[dealt..<(dealt + rowCount)]
            var revealed = Set(starters)
            var table = Table(rows: starters.map { Row([$0]) })

            for turn in 1...handSize {
                // Reserve a seed per seat even for deterministic policies. Strategy draws
                // cannot affect future deals, another policy, or even their own next turn.
                let decisions = strategies.indices.map { seat in
                    let view = Observation(hand: hands[seat], table: table, revealed: revealed,
                                           opponents: strategies.count - 1)
                    return strategies[seat].decide(view, seed: seeds.next())
                }
                let chosen = strategies.indices.map { hands[$0][decisions[$0].index] }
                let before = table
                let order = strategies.indices.sorted { chosen[$0] < chosen[$1] }
                let plays = order.map { seat in
                    let move = table.apply(chosen[seat])
                    scores[seat] += move.cost
                    revealed.insert(chosen[seat])
                    return Play(seat: seat, card: chosen[seat], placement: move)
                }
                trace?(Turn(round: round, number: turn, table: before, hands: hands,
                            decisions: decisions, plays: plays, scores: scores))
                for seat in strategies.indices {
                    hands[seat].remove(at: decisions[seat].index)
                }
            }
        } while scores.allSatisfy { $0 < threshold }
        return Result(rounds: round, scores: scores)
    }
}

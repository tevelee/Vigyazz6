import Testing
@testable import Vigyazz6

@Test func splitWinsAndWinningScores() throws {
    var standings = Standings(strategies: [.random, .smallest, .largest, .closest])
    standings.record(Result(rounds: 2, scores: [40, 40, 40, 67]))
    standings.record(Result(rounds: 3, scores: [67, 45, 50, 45]))
    standings.record(Result(rounds: 3, scores: [50, 69, 49, 48]))
    let rows = standings.ranked
    #expect(rows.map(\.strategy) == [.closest, .smallest, .largest, .random])
    #expect(rows.map(\.credit).reduce(0, +) == 3 * Standing.unit)
    #expect(rows.map(\.meanWinningScore) == [46.5, 42.5, 40, 40])
    #expect(rows.map(\.outright) == [1, 0, 0, 0])
    #expect(rows.map(\.shared) == [1, 2, 1, 1])
    #expect(standings.rounds == 8)
}

@Test func exactThresholdAndReproducibleSeed() {
    let german = Simulation(threshold: 66, seed: 42).run(game: 8)
    #expect(german == Result(rounds: 3, scores: [66, 47, 49, 46, 42, 43, 29, 25, 48, 60]))
    let english = Simulation(threshold: 67, seed: 42).run(game: 8)
    #expect(english.rounds > german.rounds)
    #expect(english.scores.max()! >= 67)
}

@Test(arguments: [
    ["--seed", "-1"], ["--games", "0"], ["--threshold", "0"], ["--turn", "2"],
    ["--round", "1"], ["--replay", "0"], ["--replay", "1", "--games", "2"],
    ["--replay", "1", "--round", "1", "--turn", "11"], ["--replay", "1", "--csv"],
    ["--strategies", "random"], ["--strategies", "smallest,unknown"],
    ["--strategies", "random,random"], ["--games", "1", "--games", "2"],
])
func rejectsInvalidArguments(_ arguments: [String]) {
    #expect(throws: UsageError.self) { try Options(arguments) }
}

@Test func customLineup() throws {
    let options = try Options(["--strategies", "largest,random", "--seed", "0", "--replay", "5"])
    #expect(options.simulation.strategies == [.largest, .random])
    #expect(options.simulation.seed == 0)
    #expect(options.replay == 5)
}

@Test(arguments: [2, 4, 7, 10])
func auditTurns(seats: Int) throws {
    // Independently rescore the trace from the initial deal with plain lists.
    let policies = Array(Strategy.allCases.suffix(seats))
    let simulation = Simulation(strategies: policies, seed: 919)
    for game in 1...8 {
        var trace: [Turn] = []
        let result = simulation.run(game: game) { trace.append($0) }
        var totals = Array(repeating: 0, count: seats)
        var rows: [[Int]] = []
        var hands: [[Int]] = []
        for step in trace {
            if step.number == 1 {
                #expect(totals.max()! < simulation.threshold)
                rows = step.table.rows.map(\.cards)
                hands = step.hands
                let dealt = rows.flatMap { $0 } + hands.flatMap { $0 }
                #expect(Set(dealt).count == 10 * seats + 4)
                #expect(dealt.allSatisfy(deck.contains))
            }
            #expect(step.hands == hands)
            #expect(step.table.rows.map(\.cards) == rows)
            #expect(step.plays.map(\.card) == hands.indices.map(step.card).sorted())
            for play in step.plays {
                let card = play.card
                let index = try #require(hands[play.seat].firstIndex(of: card))
                hands[play.seat].remove(at: index)
                let ends = rows.map { $0.last! }
                let destination = ends.filter { $0 < card }.max()
                let values = rows.map { $0.map(penalty).reduce(0, +) }
                let row = destination.map { ends.firstIndex(of: $0)! } ?? values.firstIndex(of: values.min()!)!
                if destination == nil || rows[row].count == 5 {
                    totals[play.seat] += values[row]
                    rows[row] = []
                }
                rows[row].append(card)
            }
            #expect(step.scores == totals)
            if step.number == 10 { #expect(hands.allSatisfy { $0.isEmpty }) }
        }
        #expect(result.scores == totals)
        #expect(totals.max()! >= simulation.threshold)
    }
}

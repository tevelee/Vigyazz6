import Testing
@testable import Vigyazz6

@Test(arguments: Strategy.allCases)
func lastCard(strategy: Strategy) {
    let view = Observation(hand: [10], table: Table(rows: [1, 2, 3, 4].map { Row([$0]) }),
                           revealed: [1, 2, 3, 4], opponents: 2)
    #expect(strategy.decide(view, seed: 1).index == 0)
}

@Test func contrastingDecisions() {
    let rows = [[11, 12], [30], [40, 41, 42], [60, 61, 62, 63, 64]]
    let hand = [1, 18, 19, 38, 43, 70]
    let view = Observation(hand: hand, table: Table(rows: rows.map(Row.init)),
                           revealed: Set(rows.flatMap { $0 }), opponents: 3)
    func choice(_ strategy: Strategy) -> Int { hand[strategy.decide(view, seed: 1).index] }
    #expect(choice(.smallest) == 1)
    #expect(choice(.secondSmallest) == 18)
    #expect(choice(.largest) == 70)
    #expect(choice(.secondLargest) == 43)
    #expect(choice(.greedy) == 18)
    #expect(choice(.closest) == 43)
    #expect(choice(.shortest) == 38)
    #expect(choice(.cheapReset) == 43)
}

@Test func cheapResetAndSampling() {
    let table = Table(rows: [[12], [30], [40, 41, 42], [60, 61, 62, 63]].map(Row.init))
    // Only 64 is still unknown. It fills the last row before 70 resolves.
    let view = Observation(hand: [1, 13, 70], table: table,
                           revealed: Set(deck).subtracting([1, 13, 64, 70]), opponents: 1)
    #expect(view.unseen == [64])
    #expect(Strategy.cheapReset.decide(view, seed: 1).index == 0)
    let decision = Strategy.monteCarlo.decide(view, seed: 1)
    #expect(decision.index == 1)
    #expect(decision.sampledCosts == [1, 0, 7].map { $0 * Strategy.samples })
}

@Test func replayMatchesEveryDecision() {
    let simulation = Simulation(seed: .max)
    var first: [Turn] = []
    let result = simulation.run(game: 372) { first.append($0) }
    var second: [Turn] = []
    #expect(simulation.run(game: 372) { second.append($0) } == result)
    #expect(first == second)
    #expect(simulation.run(game: 372) == result)
    #expect(first.count == result.rounds * 10)
}

@Test func changingPolicyDoesNotChangeDealsOrRandomDraws() {
    func trace(_ policy: Strategy) -> [Turn] {
        var turns: [Turn] = []
        _ = Simulation(strategies: [policy, .random, .closest]).run(game: 4) { turns.append($0) }
        return turns
    }
    let a = trace(.smallest)
    let b = trace(.monteCarlo)
    for (x, y) in zip(a, b) {
        if x.number == 1 {
            #expect(x.hands == y.hands)
            #expect(x.table == y.table)
        }
        #expect(x.card(1) == y.card(1))
    }
}

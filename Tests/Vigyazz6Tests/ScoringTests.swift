import Testing
@testable import Vigyazz6

@Test func deckDistribution() {
    #expect(deck.count == 104)
    #expect(Dictionary(grouping: deck, by: penalty).mapValues(\.count) == [1: 76, 2: 9, 3: 10, 5: 8, 7: 1])
    #expect([55, 11, 100, 15, 104].map(penalty) == [7, 5, 3, 2, 1])
}

@Test func sixthCardStartsNewRowAndChargesOnlyPreviousFive() {
    var table = Table(rows: [[60], [1, 2, 5, 11], [9], [80]].map(Row.init))
    #expect(table.apply(13).cost == 0)
    #expect(table.apply(55) == Placement(row: 1, cost: 10, belowAll: false))
    #expect(table.rows[1] == Row([55]))
    #expect(table.apply(58).row == 1)
    #expect(table.rows[1].points == 8)
}

@Test func lowCardTakesFirstCheapestRowAndRedirectsLaterPlacement() {
    var table = Table(rows: [[44], [72], [30], [20, 23, 24, 25, 50]].map(Row.init))
    #expect(table.placement(for: 74).cost == 0)
    #expect(table.apply(1) == Placement(row: 1, cost: 1, belowAll: true))
    #expect(table.apply(74) == Placement(row: 3, cost: 10, belowAll: false))
    #expect(table.apply(2) == Placement(row: 1, cost: 0, belowAll: false))
    #expect(table.apply(3).row == 1)
}

@Test func cheapestIsMeasuredInPointsWithStableTies() {
    var table = Table(rows: [[55], [31, 32], [35], [10]].map(Row.init))
    #expect(table.apply(4) == Placement(row: 1, cost: 2, belowAll: true))
}

@Test func randomAccessMatchesSequentialSeeds() {
    var stream = RandomStream(seed: 0)
    #expect(stream.next() == 0xe220a8397b1dcdaf)
    for i in 1...100 {
        var direct = RandomStream(seed: 0, skipping: i)
        #expect(direct.next() == stream.next())
    }
}

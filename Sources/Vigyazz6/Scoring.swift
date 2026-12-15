let deck = 1...104
let handSize = 10
let rowCount = 4

func penalty(_ card: Int) -> Int {
    if card == 55 { return 7 }
    if card.isMultiple(of: 11) { return 5 }
    if card.isMultiple(of: 10) { return 3 }
    if card.isMultiple(of: 5) { return 2 }
    return 1
}

struct Row: Equatable {
    private(set) var cards: [Int]
    private(set) var points: Int

    init(_ cards: [Int]) {
        self.cards = cards
        points = cards.reduce(0) { $0 + penalty($1) }
    }

    var end: Int { cards.last! }

    mutating func append(_ card: Int) {
        cards.append(card)
        points += penalty(card)
    }
}

struct Placement: Equatable {
    let row: Int
    let cost: Int
    let belowAll: Bool
}

struct Table: Equatable {
    var rows: [Row]

    /// Everyone takes the cheapest row when given a choice. Row order breaks ties.
    func placement(for card: Int) -> Placement {
        var closest: Int?
        for i in rows.indices where rows[i].end < card {
            if closest == nil || rows[i].end > rows[closest!].end { closest = i }
        }
        guard let i = closest else {
            let cheapest = rows.indices.min { rows[$0].points < rows[$1].points }!
            return Placement(row: cheapest, cost: rows[cheapest].points, belowAll: true)
        }
        let cost = rows[i].cards.count == 5 ? rows[i].points : 0
        return Placement(row: i, cost: cost, belowAll: false)
    }

    @discardableResult
    mutating func apply(_ card: Int) -> Placement {
        let placement = placement(for: card)
        if placement.cost > 0 {
            rows[placement.row] = Row([card])
        } else {
            rows[placement.row].append(card)
        }
        return placement
    }
}

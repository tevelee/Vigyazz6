import Foundation

private func decimal(_ value: Double) -> String {
    String(format: "%.2f", value)
}

private func column(_ value: String, _ width: Int) -> String {
    String(repeating: " ", count: max(0, width - value.count)) + value
}

extension Standings {
    func report(seed: UInt64, threshold: Int) -> String {
        var lines = [
            "\(games) games, \(rounds) rounds, seed \(seed), end at ≥\(threshold)",
            " #  Strategy          Win share  Outright   Shared  Avg score  Avg win score",
        ]
        for (index, row) in ranked.enumerated() {
            let percent = 100 * Double(row.credit) / Double(Standing.unit) / Double(games)
            let fields = [
                column(String(index + 1), 2), "  ",
                row.strategy.rawValue.padding(toLength: 17, withPad: " ", startingAt: 0),
                column(decimal(percent) + "%", 10),
                column(String(row.outright), 10),
                column(String(row.shared), 9),
                column(decimal(Double(row.points) / Double(games)), 11),
                column(row.meanWinningScore.map(decimal) ?? "—", 15),
            ]
            lines.append(fields.joined())
        }
        lines.append("Ties split win credit. Lower scores are better.")
        return lines.joined(separator: "\n")
    }
}

extension Simulation {
    func report(_ turn: Turn) -> String {
        var lines = ["\nRound \(turn.round), turn \(turn.number)"]
        for (i, row) in turn.table.rows.enumerated() {
            lines.append("  Row \(i + 1)  \(row.cards)  (\(row.points) pts)")
        }
        lines.append("Simultaneous choices")
        for (seat, strategy) in strategies.enumerated() {
            let hand = turn.hands[seat]
            lines.append("  \(strategy.rawValue)  \(hand) → \(turn.card(seat))")
            let costs = turn.decisions[seat].sampledCosts
            if !costs.isEmpty {
                let estimates = zip(hand, costs).map { card, cost in
                    "\(card)=\(decimal(Double(cost) / Double(Strategy.samples)))"
                }
                lines.append("    Mean penalties over \(Strategy.samples) samples  " + estimates.joined(separator: "  "))
            }
        }
        lines.append("Resolution")
        for play in turn.plays {
            let move = play.placement
            let reason = move.belowAll ? "low card" : "sixth card"
            let charge = move.cost == 0 ? "" : "  +\(move.cost) (\(reason))"
            lines.append("  \(play.card)  \(strategies[play.seat].rawValue) → row \(move.row + 1)\(charge)")
        }
        lines.append("Totals  " + scoresLine(turn.scores))
        return lines.joined(separator: "\n")
    }

    func scoresLine(_ scores: [Int]) -> String {
        zip(strategies, scores).map { "\($0.rawValue)=\($1)" }.joined(separator: "  ")
    }
}

import Foundation

struct UsageError: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

struct Options {
    var simulation = Simulation()
    var games = 10_000
    var replay: Int?
    var round: Int?
    var turn: Int?
    var csv = false

    static let help = """
    Vigyazz6 [--games N | --replay N [--round R [--turn T]]] [options]
      --games N          Number of games (default 10000)
      --seed N           Unsigned 64-bit tournament seed (default 42)
      --threshold N      First score that ends a game after a round (default 66, use 67 for Take 5)
      --strategies LIST  Comma-separated strategies in seat order (default all)
      --csv              Print individual game scores instead of the leaderboard
      --replay N         Trace game N directly (game, round and turn numbers start at 1)

    Strategies in default order
      \(Strategy.allCases.map(\.rawValue).joined(separator: ","))
    """

    init(_ arguments: [String]) throws {
        var args = arguments.makeIterator()
        var seen = Set<String>()
        while let option = args.next() {
            guard seen.insert(option).inserted else { throw UsageError("Duplicate option \(option)") }
            if option == "--csv" { csv = true; continue }
            guard let value = args.next() else { throw UsageError("Missing value for \(option)") }
            func positive() throws -> Int {
                guard let n = Int(value), n > 0 else { throw UsageError("Expected a positive integer for \(option)") }
                return n
            }
            switch option {
            case "--games": games = try positive()
            case "--seed":
                guard let seed = UInt64(value) else { throw UsageError("Invalid seed \(value)") }
                simulation.seed = seed
            case "--threshold": simulation.threshold = try positive()
            case "--replay": replay = try positive()
            case "--round": round = try positive()
            case "--turn": turn = try positive()
            case "--strategies":
                let names = value.split(separator: ",", omittingEmptySubsequences: false)
                let lineup = names.compactMap { Strategy(rawValue: String($0)) }
                guard (2...10).contains(names.count), Set(lineup).count == names.count else {
                    throw UsageError("Choose 2–10 distinct strategies from the list")
                }
                simulation.strategies = lineup
            default: throw UsageError("Unknown option \(option)")
            }
        }
        if replay != nil && (seen.contains("--games") || csv) {
            throw UsageError("--replay cannot be combined with --games or --csv")
        }
        if round != nil && replay == nil { throw UsageError("--round requires --replay") }
        if let turn, round == nil || turn > handSize {
            throw UsageError("Use --turn 1...10 together with --round")
        }
    }

    func run() throws {
        let strategies = simulation.strategies
        if let replay {
            let names = strategies.map(\.rawValue).joined(separator: ",")
            print("Seed \(simulation.seed), game \(replay), game seed \(simulation.gameSeed(replay)), end at ≥\(simulation.threshold)")
            print("Seats  \(names)")
            let result = simulation.run(game: replay) { step in
                if let round, step.round != round { return }
                if let turn, step.number != turn { return }
                print(simulation.report(step))
            }
            if let round, round > result.rounds { throw UsageError("Game ended after round \(result.rounds)") }
            print("\nFinal after \(result.rounds) rounds  " + simulation.scoresLine(result.scores))
            print("Winner(s)  " + result.winners.map { strategies[$0].rawValue }.joined(separator: ", "))
            return
        }

        var standings = Standings(strategies: strategies)
        if csv {
            print("seed,game,threshold,rounds," + strategies.map(\.rawValue).joined(separator: ","))
        }
        for game in 1...games {
            let result = simulation.run(game: game)
            if csv {
                let points = result.scores.map(String.init).joined(separator: ",")
                print("\(simulation.seed),\(game),\(simulation.threshold),\(result.rounds),\(points)")
            } else {
                standings.record(result)
            }
        }
        if !csv {
            print(standings.report(seed: simulation.seed, threshold: simulation.threshold))
            let names = strategies.map(\.rawValue).joined(separator: ",")
            let flags = "--seed \(simulation.seed) --threshold \(simulation.threshold) --strategies \(names)"
            print("Replay game 1 with swift run -c release Vigyazz6 --replay 1 \(flags)")
        }
    }
}

@main
struct Vigyazz6 {
    static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if arguments.contains("--help") || arguments.contains("-h") {
            print(Options.help)
            return
        }
        do {
            try Options(arguments).run()
        } catch {
            FileHandle.standardError.write(Data("Error: \(error)\nTry --help for usage.\n".utf8))
            exit(2)
        }
    }
}

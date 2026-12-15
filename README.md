# Vigyazz6

A seeded Swift command-line experiment comparing card-selection strategies in **6 nimmt! / Take 5**. Each strategy gets one seat in every game. All players choose from the same public table before any of the choices take effect.

## Run a tournament

Swift 6 or later. No external dependencies.

```sh
swift run -c release Vigyazz6 --games 50000 --seed 42
swift run -c release Vigyazz6 --games 50000 --seed 42 --threshold 67
swift run -c release Vigyazz6 --games 50000 --seed 42 --strategies smallest,largest,second-smallest,random
```

With no arguments, the runner uses 10,000 games, seed 42, all ten strategies and a threshold of 66. Choose 2–10 distinct strategies in seat order. Use `--csv` to output one row per game with each seat's final penalties, or `--help` for the full option list.

## Replay a decision

```sh
swift run -c release Vigyazz6 --seed 42 --replay 372 --round 1 --turn 4
```

In this turn, Monte Carlo chooses 49. It estimates 0.56 penalty points for 49 and 0.66 for 22. Four opponents play between 21 and 49, filling the row. The 49 costs five points. The trace shows each hand, the choices, the estimated costs, the resolution order and the running scores. Only the trace can see everyone's hands.

Omit `--turn` for a whole round, or omit both filters for the full game. Numbers start at 1. Keep the tournament seed, game number, threshold, strategy order and code version fixed. The game seed printed in the trace is derived from the tournament seed. Pass the original tournament seed to `--seed`.

The simulator indexes the SplitMix64 sequence by game number, so it can jump directly to a game. Each round has an independent shuffle and each seat gets a separate random stream per turn. Swapping one policy for another in the same seat preserves the deals and the other seats' random draws for all rounds in common.

## Read the results

The lowest final penalty wins. The leaderboard ranks by win share, splitting one unit equally among the winners of each game, then by lower mean score. Outright and shared wins count games. The average winning score includes each tied win once for that strategy. A strategy with no wins gets a dash.

| Lineup | End of round threshold | Leader | Runner-up |
| --- | ---: | --- | --- |
| [All ten](Results/threshold-66.txt) | ≥66 | Monte Carlo 22.31% | Largest 19.23% |
| [All ten](Results/threshold-67.txt) | ≥67 | Monte Carlo 22.39% | Largest 19.29% |
| [Four baselines](Results/baselines.txt) | ≥66 | Random 28.76% | Largest 28.04% |

Each row covers 50,000 games with seed 42. The first two runs share their deals. In 2,346 games the highest score reached exactly 66, so the second run continued. That changed the set of winners in 1,078 games. All ten strategies kept the same rank.

The four-player result illustrates how much the opponents matter. Largest had the lowest mean score (50.63) while Random earned a slightly larger share of wins. These results apply to the tested lineups. They do not establish an optimal strategy.

## Strategies

| Option | Selection rule |
| --- | --- |
| `smallest`, `largest` | Choose the lowest or highest number in hand. |
| `second-smallest`, `second-largest` | Choose the second card from that end until only one remains. |
| `random` | Choose uniformly from the remaining hand. |
| `greedy` | Minimize the penalty if the card were resolved now, breaking ties by lower number. |
| `closest` | Among zero-cost plays, minimize the gap above a row end. |
| `shortest` | Among zero-cost plays, prefer the row with the fewest cards. |
| `cheap-reset` | Play the lowest card if it falls below every row end and taking a row would cost at most two points. Otherwise use closest. |
| `monte-carlo` | Estimate each card's immediate penalty against 32 samples of opposing plays and minimize the mean. |

Closest and shortest fall back to greedy if every play costs points. Equal preferences favor lower cards. All strategies take the lowest-penalty row when free to choose, breaking ties by row order.

Monte Carlo samples one unseen number per opponent without replacement. It excludes its hand and every card revealed this round, including cards already collected. It uses the same samples for all candidates. This estimates one turn under uniform opposing play. It does not predict individual opponents or future turns.

## Rules and checks

The default follows AMIGO's [German rules](https://blog.amigo-spiele.de/content/ap/rule/02401-DE-AmigoRule.pdf) for scoring and the inclusive 66-point threshold. The [English instructions](https://www.amigo.games/wp-content/uploads/2024/08/18415-TakeNumber_Rules.pdf) specify exceeding 66, available with `--threshold 67`. Both runs use the standard full deck and finish the entire round before checking totals.

Run `swift test` to check the scoring, strategy choices, seed isolation, threshold boundary and tie accounting. The tests also independently rescore generated traces for 2, 4, 7 and 10 seats.

//
//  BalanceSim.swift
//  Not part of the app. Plays the game with a greedy bot that always buys whichever
//  upgrade pays itself back fastest, and checks no single upgrade type dominates.
//
//  Run from the project folder:
//    swiftc -parse-as-library CubClicker/Balance.swift Tools/BalanceSim.swift -o /tmp/balancesim && /tmp/balancesim
//

import Foundation

@main
struct BalanceSim {
    static let tapsPerSecond = 4      // a steady human, not a speed-clicker
    static let minutes = 30

    static func main() {
        var points = 0
        var clickLevel = 0
        var owned = Array(repeating: 0, count: Balance.generators.count)
        var bought = Array(repeating: 0, count: Balance.generators.count + 1) // last = click upgrades
        var bossesBeaten = 0
        var fightEndsAt = 0               // while fighting, taps go to the boss, not to points

        func perSecond(_ owned: [Int]) -> Int {
            Balance.withBossBonus(Balance.perSecond(owned: owned), bossesBeaten: bossesBeaten)
        }
        func income(_ clickLevel: Int, _ owned: [Int]) -> Int {
            let base = Balance.perSecond(owned: owned)
            let perClick = Balance.withBossBonus(Balance.perClick(clickLevel: clickLevel, perSecond: base),
                                                 bossesBeaten: bossesBeaten)
            return perSecond(owned) + tapsPerSecond * perClick
        }

        print("min | income/s | from taps | click lvl | owned " + Balance.generators.map(\.name).joined(separator: ", "))
        for second in 1...(minutes * 60) {
            if second < fightEndsAt {
                points += perSecond(owned)
                continue
            }
            points += income(clickLevel, owned)

            // Fight the next boss as soon as 30s of full damage (taps + passive) can kill it
            if income(clickLevel, owned) * Balance.bossFightSeconds >= Balance.bossHP(bossesBeaten: bossesBeaten) {
                bossesBeaten += 1
                fightEndsAt = second + Balance.bossFightSeconds
                print(String(format: "      boss %d beaten at %d:%02d", bossesBeaten, second / 60, second % 60))
                continue
            }

            // Buy as long as the best-payback option is affordable
            while true {
                let now = income(clickLevel, owned)
                // (cost, gain, which) for each option; which == generators.count means click upgrade
                var options: [(cost: Int, gain: Int, which: Int)] = []
                for i in owned.indices {
                    var next = owned
                    next[i] += 1
                    options.append((Balance.generatorCost(i, owned: owned[i]), income(clickLevel, next) - now, i))
                }
                options.append((Balance.clickUpgradeCost(level: clickLevel), income(clickLevel + 1, owned) - now, owned.count))

                // Score = time spent saving up + time to earn the cost back. Without the saving
                // part the bot waits 10 minutes for a slightly better deal instead of buying now
                func score(_ o: (cost: Int, gain: Int, which: Int)) -> Double {
                    Double(max(0, o.cost - points)) / Double(now) + Double(o.cost) / Double(o.gain)
                }
                let best = options.min { score($0) < score($1) }!
                guard points >= best.cost else { break } // save up for the best one
                points -= best.cost
                bought[best.which] += 1
                if best.which == owned.count { clickLevel += 1 } else { owned[best.which] += 1 }
            }

            if second % 300 == 0 {
                let total = income(clickLevel, owned)
                let fromTaps = 100 * (total - perSecond(owned)) / total
                print(String(format: "%3d | %8d | %8d%% | %9d | ", second / 60, total, fromTaps, clickLevel)
                      + owned.map(String.init).joined(separator: ", "))
            }
        }

        // The check: every upgrade type should be worth buying at some point in the first 30 min
        let names = Balance.generators.map(\.name) + ["Click upgrade"]
        for (name, count) in zip(names, bought) {
            assert(count > 0, "\(name) was never worth buying, balance is off")
        }
        assert(bossesBeaten > 0, "no boss was beatable in \(minutes) minutes, boss HP is too high")
        print("OK: every upgrade got bought, \(bossesBeaten) bosses beaten")
    }
}

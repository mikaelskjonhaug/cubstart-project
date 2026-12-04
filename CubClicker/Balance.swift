//
//  Balance.swift
//  CubClicker
//
//  All game math and tuning numbers live here (Foundation only, no SwiftUI),
//  so Tools/BalanceSim.swift can compile this exact file and test the balance.
//

import Foundation

// One passive tier, like a Cookie Clicker building
struct Generator {
    let name: String
    let baseCost: Double
    let perSecond: Int
}

enum Balance {
    // MARK: Tuning knobs

    static let basePerClick = 10
    static let basePerSecond = 1

    // Passive tiers: each costs ~10x the last and makes ~6-8x more
    static let generators = [
        Generator(name: "Honey jar", baseCost: 50, perSecond: 1),
        Generator(name: "Beehive", baseCost: 600, perSecond: 8),
        Generator(name: "Honey farm", baseCost: 7_000, perSecond: 50),
    ]
    static let generatorCostGrowth = 1.15   // +15% per purchase (Cookie Clicker)

    // Click upgrades: rarer, pricier buys. Each adds a flat bonus plus a slice of your /s to
    // every tap (like Clicker Heroes), so passive buys also make tapping stronger
    static let clickUpgradeBaseCost = 500.0
    static let clickCostGrowth = 3.0        // x3 per purchase, so they're "save up" buys
    static let perClickUpgrade = 10         // flat bonus per tap, per click upgrade
    static let clickShareOfPerSecond = 0.10 // +10% of /s added to every tap, per click upgrade

    // Bosses: HP grows a fixed amount per boss, so each needs more upgrades than the last
    static let bossBaseHP = 10_000.0
    static let bossHPGrowth = 3.0
    static let bossFightSeconds = 30
    static let bossReward = 1.2             // each boss beaten: x1.2 to all points and damage

    // MARK: Formulas

    static func bossHP(bossesBeaten: Int) -> Int {
        toInt(bossBaseHP * pow(bossHPGrowth, Double(bossesBeaten)))
    }

    // Multiplies a rate by 1.2 for every boss beaten
    static func withBossBonus(_ value: Int, bossesBeaten: Int) -> Int {
        toInt(Double(value) * pow(bossReward, Double(bossesBeaten)))
    }

    static func generatorCost(_ index: Int, owned: Int) -> Int {
        toInt(generators[index].baseCost * pow(generatorCostGrowth, Double(owned)))
    }

    static func clickUpgradeCost(level: Int) -> Int {
        toInt(clickUpgradeBaseCost * pow(clickCostGrowth, Double(level)))
    }

    static func perSecond(owned: [Int]) -> Int {
        basePerSecond + zip(generators, owned).reduce(0) { $0 + $1.0.perSecond * $1.1 }
    }

    static func perClick(clickLevel: Int, perSecond: Int) -> Int {
        let flat = Double(basePerClick + perClickUpgrade * clickLevel)
        let share = Double(clickLevel) * clickShareOfPerSecond * Double(perSecond)
        return toInt(flat + share)
    }

    // ponytail: clamps instead of crashing on overflow; switch points to Double if anyone gets near 1e18
    private static func toInt(_ value: Double) -> Int {
        Int(min(value, 1e18))
    }
}

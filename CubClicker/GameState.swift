//
//  GameState.swift
//  CubClicker
//
//  The whole save file. "Direct-to-Model" SwiftData (Lecture 9): @Model makes this class
//  both saved to disk AND observable, so it replaces the old ViewModel. Views read and
//  change it directly, no copying back and forth between a ViewModel and a save.
//

import Foundation
import SwiftData

@Model
class GameState {
    // Stored properties get saved automatically
    var points: Int = 0
    var clickLevel: Int = 0
    var owned: [Int] = []          // how many of each Balance.generators tier you own
    var bossesBeaten: Int = 0      // each one gives x1.2 to all points and damage
    var lastActive: Date = Date.now

    init() {
        owned = Array(repeating: 0, count: Balance.generators.count)
    }

    // Computed properties are NOT saved, they're worked out from the saved numbers (math in Balance.swift)
    var perSecond: Int {
        Balance.withBossBonus(Balance.perSecond(owned: owned), bossesBeaten: bossesBeaten)
    }
    var perClick: Int {
        // Tap share uses the un-boosted /s, so the boss bonus is applied once, not twice
        let base = Balance.perClick(clickLevel: clickLevel, perSecond: Balance.perSecond(owned: owned))
        return Balance.withBossBonus(base, bossesBeaten: bossesBeaten)
    }
    var nextBossHP: Int { Balance.bossHP(bossesBeaten: bossesBeaten) }
    var clickUpgradeCost: Int { Balance.clickUpgradeCost(level: clickLevel) }

    // Tapping the cub
    func click() {
        points += perClick
    }

    // Runs once a second while the app is open
    func tick() {
        points += perSecond
        // Stamped every second, so offline earnings only ever pay for time we weren't ticking
        lastActive = .now
    }

    // Pays points/sec for every whole second since the last tick (app closed or in background)
    func collectOfflineEarnings() {
        // max(0, ...) so setting the phone's clock backwards can't take points away
        let secondsAway = max(0, Int(Date.now.timeIntervalSince(lastActive)))
        points += secondsAway * perSecond
        lastActive = .now
    }

    // Old saves from before a new tier was added have a shorter `owned` array, pad it with zeros
    func addMissingTiers() {
        while owned.count < Balance.generators.count {
            owned.append(0)
        }
    }

    func generatorCost(_ index: Int) -> Int {
        Balance.generatorCost(index, owned: owned[index])
    }

    func buyGenerator(_ index: Int) {
        let cost = generatorCost(index)
        guard points >= cost else { return }
        points -= cost
        owned[index] += 1
    }

    func buyClickUpgrade() {
        guard points >= clickUpgradeCost else { return }
        points -= clickUpgradeCost
        clickLevel += 1
    }
}

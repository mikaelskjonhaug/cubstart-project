//
//  UpgradesView.swift
//  CubClicker
//

import SwiftUI

// The sheet that slides up over the game
struct UpgradesView: View {
    // Same GameState as the main screen (not a new one), so points stay in sync.
    // No @ObservedObject needed: @Model classes are already observable
    var game: GameState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("All Upgrades")
                    .font(.title)
                    .bold()
                Spacer()
                // Swiping down closes it too, but that's awkward with a mouse on the Mac demo
                Button("Done") { dismiss() }
            }
            Text("\(game.points) points")
                .font(.headline)

            // Scrolls in case more tiers get added than fit on the half sheet
            ScrollView {
                VStack(spacing: 12) {
                    UpgradeRow(name: "Stronger taps",
                               effect: "+\(Balance.perClickUpgrade) per click, plus \(Int(Balance.clickShareOfPerSecond * 100))% of your points/sec on every tap",
                               owned: game.clickLevel,
                               cost: game.clickUpgradeCost,
                               canAfford: game.points >= game.clickUpgradeCost,
                               buy: game.buyClickUpgrade)
                    // One row per passive tier, straight from Balance.generators
                    ForEach(Balance.generators.indices, id: \.self) { index in
                        let generator = Balance.generators[index]
                        UpgradeRow(name: generator.name,
                                   effect: "+\(generator.perSecond) points per second",
                                   owned: game.owned[index],
                                   cost: game.generatorCost(index),
                                   canAfford: game.points >= game.generatorCost(index),
                                   buy: { game.buyGenerator(index) })
                    }
                }
            }
        }
        .padding()
        .foregroundStyle(Color.berkeleyBlue)
        .tint(Color.berkeleyBlue)
        .background(Color.cubBackground)
        // Half-height sheet, so you can still see the bear behind it
        .presentationDetents([.medium])
    }
}

// One upgrade: what it does, how many you own, and a buy button
struct UpgradeRow: View {
    var name: String
    var effect: String
    var owned: Int
    var cost: Int
    var canAfford: Bool
    var buy: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("\(name) (owned: \(owned))")
                    .bold()
                Text(effect)
                    .font(.caption)
            }
            Spacer()
            Button("\(cost) points", action: buy)
                .buttonStyle(.borderedProminent)
                // The parent sets blue text for everything, so override it on the button.
                // Gray when disabled so the greyed-out look still reads as "can't buy"
                .foregroundStyle(canAfford ? Color.californiaGold : .gray)
                .disabled(!canAfford)
        }
        .padding()
        .background(.white.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

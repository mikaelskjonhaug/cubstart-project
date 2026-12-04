//
//  BossListView.swift
//  CubClicker
//
//  Screen 2 of 3: every boss so far, the next one to fight, and a couple of locked ones ahead.
//  Main screen -> Boss list -> Boss fight, all on the same NavigationStack.
//

import SwiftUI

struct BossListView: View {
    var game: GameState
    @Binding var path: [Screen]

    static let lockedBossesShown = 2

    var body: some View {
        // Bosses are numbered from 1; index 0 is boss #1
        List(0..<(game.bossesBeaten + 1 + Self.lockedBossesShown), id: \.self) { index in
            BossRow(number: index + 1,
                    hp: Balance.bossHP(bossesBeaten: index),
                    beaten: index < game.bossesBeaten,
                    isNext: index == game.bossesBeaten,
                    fight: { path.append(.boss) })
                .listRowBackground(Color.white.opacity(0.4))
        }
        // Hide the default grey list background so the gold shows through
        .scrollContentBackground(.hidden)
        .background(Color.cubBackground)
        .foregroundStyle(Color.berkeleyBlue)
        .navigationTitle("Bosses")
    }
}

// One boss: beaten (check), next up (Fight button), or locked
struct BossRow: View {
    var number: Int
    var hp: Int
    var beaten: Bool
    var isNext: Bool
    var fight: () -> Void

    var body: some View {
        HStack {
            Text(beaten || isNext ? "🧸" : "🔒")
                .font(.largeTitle)
            VStack(alignment: .leading) {
                Text("Boss #\(number)")
                    .bold()
                Text("\(hp) health")
                    .font(.caption)
            }
            Spacer()
            if beaten {
                Text("✓ Beaten")
                    .bold()
            } else if isNext {
                Button("Fight", action: fight)
                    .buttonStyle(.borderedProminent)
                    .tint(Color.berkeleyBlue)
                    .foregroundStyle(Color.californiaGold)
            } else {
                Text("Locked")
                    .font(.caption)
            }
        }
        .opacity(beaten || isNext ? 1 : 0.5)
    }
}

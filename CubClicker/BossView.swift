//
//  BossView.swift
//  CubClicker
//
//  Screen 3 of 3: timed boss fight, pushed onto the NavigationStack from the boss list.
//  Taps and points/sec both deal damage. Beat it in 30s for x1.2 to everything.
//  Nothing here is saved: closing the app mid-fight just counts as a loss.
//

import SwiftUI

struct BossView: View {
    var game: GameState
    // Same array the NavigationStack uses. Removing the last entry pops back to the boss list
    @Binding var path: [Screen]

    // Locked in when the fight starts: winning bumps bossesBeaten, and the bar shouldn't
    // jump to the next boss's HP while the victory alert is up
    @State private var bossNumber: Int
    @State private var maxHP: Int
    @State private var damage = 0
    @State private var secondsLeft = Balance.bossFightSeconds
    @State private var fightOver = false
    @State private var won = false

    init(game: GameState, path: Binding<[Screen]>) {
        self.game = game
        _path = path
        _bossNumber = State(initialValue: game.bossesBeaten + 1)
        _maxHP = State(initialValue: game.nextBossHP)
    }

    var hpLeft: Int { max(0, maxHP - damage) }
    var percentLeft: Int { 100 * hpLeft / maxHP }

    var body: some View {
        ZStack {
            Color.cubBackground.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Boss #\(bossNumber)")
                    .font(.largeTitle)
                    .bold()
                Text("\(hpLeft) / \(maxHP) health (\(percentLeft)%)")
                    .font(.headline)
                // Built-in progress bar as the health bar. Implicit animation (Lecture 7):
                // only animates when hpLeft changes
                ProgressView(value: Double(hpLeft), total: Double(maxHP))
                    .tint(.red)
                    .scaleEffect(y: 3)
                    .animation(.default, value: hpLeft)
                Text("\(secondsLeft)s remaining")
                    .font(.caption)
                CubButton(emoji: "🧸", popupText: "\(game.perClick)", popupColor: .red, click: hit)
                Button("Give up") { path.removeLast() }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.berkeleyBlue)
                    .foregroundStyle(Color.californiaGold)
            }
            .foregroundStyle(Color.berkeleyBlue)
            .padding()
        }
        // "Give up" is the only way out mid-fight
        .navigationBarBackButtonHidden()
        // Countdown + passive damage, once a second. The time left comes from the end date,
        // not from counting loops, so it stays accurate even if a tick runs late
        .task {
            let endDate = Date.now.addingTimeInterval(Double(Balance.bossFightSeconds))
            while !fightOver && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !fightOver else { break }
                dealDamage(game.perSecond)
                secondsLeft = max(0, Int(endDate.timeIntervalSinceNow.rounded(.up)))
                if secondsLeft == 0 && !fightOver {
                    fightOver = true
                }
            }
        }
        .alert(won ? "Victory!" : "Out of time", isPresented: $fightOver) {
            Button("OK") { path.removeLast() }
        } message: {
            if won {
                Text("Boss #\(bossNumber) defeated. All points and damage are now x\(Balance.bossReward, specifier: "%.1f") stronger.")
            } else {
                Text("The boss survived. Upgrade and try again.")
            }
        }
    }

    func hit() {
        dealDamage(game.perClick)
    }

    func dealDamage(_ amount: Int) {
        guard !fightOver else { return }
        damage += amount
        if damage >= maxHP {
            won = true
            // Saved right away by SwiftData, so the win counts even if the app closes now
            game.bossesBeaten += 1
            fightOver = true
        }
    }
}

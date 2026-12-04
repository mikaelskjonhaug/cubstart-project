//
//  ContentView.swift
//  CubClicker
//

import SwiftUI
import SwiftData

// Official Berkeley colors: Berkeley Blue #002676, California Gold #FDB515
extension Color {
    static let berkeleyBlue = Color(red: 0 / 255, green: 38 / 255, blue: 118 / 255)
    static let californiaGold = Color(red: 253 / 255, green: 181 / 255, blue: 21 / 255)
    // Screen background: California Gold mixed ~20% into white. Full gold was too loud,
    // so gold is now just the accent (button text)
    static let cubBackground = Color(red: 255 / 255, green: 243 / 255, blue: 214 / 255)
}

// Loads the save. There's only ever one GameState, so this is just "first or create one"
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var saves: [GameState]

    var body: some View {
        if let game = saves.first {
            GameView(game: game)
        } else {
            // First launch ever: no save yet, so make one. @Query picks it up and redraws
            Color.cubBackground
                .ignoresSafeArea()
                .onAppear { modelContext.insert(GameState()) }
        }
    }
}

// The main game screen
struct GameView: View {
    // No wrapper needed: @Model classes are already observable (Lecture 9)
    var game: GameState

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var showUpgrades = false
    // Programmatic navigation (Lecture 6): the stack shows whatever screens are in this array.
    // Append .boss to open the fight, empty it to come back
    @State private var path: [Screen] = []

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Color.cubBackground.ignoresSafeArea()
                VStack(spacing: 24) {
                    // Header with logo
                    Text("🐻 Cub Clicker")
                        .font(.largeTitle)
                        .bold()
                    StatsView(points: game.points,
                              perClick: game.perClick,
                              perSecond: game.perSecond,
                              bossesBeaten: game.bossesBeaten)
                    CubButton(emoji: "🐻", popupText: "+\(game.perClick)", popupColor: .berkeleyBlue,
                              click: game.click)
                    HStack(spacing: 16) {
                        Button("Upgrades") { showUpgrades = true }
                        Button("Bosses") { path.append(.bosses) }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.berkeleyBlue)
                    .foregroundStyle(Color.californiaGold)
                }
                .foregroundStyle(Color.berkeleyBlue)
                .padding()
            }
            .navigationDestination(for: Screen.self) { screen in
                switch screen {
                case .bosses:
                    BossListView(game: game, path: $path)
                case .boss:
                    BossView(game: game, path: $path)
                }
            }
        }
        // Blue back button on the boss list (instead of the default system blue)
        .tint(Color.berkeleyBlue)
        .sheet(isPresented: $showUpgrades) {
            UpgradesView(game: game)
        }
        // Passive points: an async loop (Lecture 8) instead of a Timer. SwiftUI starts it
        // when the view appears and cancels it when the view goes away. It's on the
        // NavigationStack (not the main screen inside it) so it keeps running during boss fights
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                game.tick()
            }
        }
        // initial: true also runs this on launch, which is when a closed app gets paid
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                game.addMissingTiers()
                game.collectOfflineEarnings()
            case .background:
                // SwiftData autosaves, but save right away in case iOS kills the app
                try? modelContext.save()
            default:
                break
            }
        }
    }
}

// Every screen the NavigationStack can push: main -> .bosses -> .boss
enum Screen: Hashable {
    case bosses
    case boss
}

// Point total and rates
struct StatsView: View {
    var points: Int
    var perClick: Int
    var perSecond: Int
    var bossesBeaten: Int

    var body: some View {
        VStack(spacing: 4) {
            Text("\(points) points")
                .font(.title)
                .bold()
            Text("\(perSecond) points per second")
                .font(.headline)
            Text("\(perClick) points per click")
                .font(.caption)
            if bossesBeaten > 0 {
                Text("Bosses beaten: \(bossesBeaten) (x\(Balance.bossReward, specifier: "%.1f") each)")
                    .font(.caption)
            }
        }
    }
}

// One "+N" popup. Needs an id so ForEach can tell two popups apart
struct FloatingText: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    let location: CGPoint
    // Rolled once here, when the popup is created. Not in the View: SwiftUI rebuilds
    // View structs on every redraw, which would re-roll the direction mid-flight
    let angle = Double.random(in: 0..<(2 * .pi))
    let distance = CGFloat.random(in: 60...110)
}

// The tappable bear (and the boss, with a different emoji and red popups)
struct CubButton: View {
    var emoji: String
    var popupText: String
    var popupColor: Color
    var click: () -> Void

    @State private var squished = false
    @State private var popups: [FloatingText] = []

    var body: some View {
        Text(emoji)
            .font(.system(size: 160))
            .scaleEffect(squished ? 0.85 : 1)
            // A Button can't tell us where you tapped, onTapGesture can
            .onTapGesture { location in
                click()
                bounce()
                addPopup(at: location)
            }
            // Point popup located at tap
            .overlay(alignment: .topLeading) {
                ForEach(popups) { popup in
                    FloatingTextView(popup: popup)
                        .position(popup.location)
                }
            }
            .accessibilityAddTraits(.isButton)
    }

    // Bear damage animation
    func bounce() {
        withAnimation(.easeOut(duration: 0.05)) {
            squished = true
        } completion: {
            withAnimation(.spring(duration: 0.25, bounce: 0.6)) { squished = false }
        }
    }
    
    // Point animation post click
    func addPopup(at location: CGPoint) {
        let popup = FloatingText(text: popupText, color: popupColor, location: location)
        popups.append(popup)
        // Remove it once its animation is done so the array doesn't grow forever
        Task {
            try? await Task.sleep(for: .seconds(0.9))
            popups.removeAll { $0.id == popup.id }
        }
    }
}

// Point animation
// Pops out big, then drifts off in a random direction and fades
struct FloatingTextView: View {
    var popup: FloatingText

    @State private var popped = false
    @State private var flying = false

    var body: some View {
        Text(popup.text)
            .font(.system(size: 34, weight: .heavy, design: .rounded))
            .foregroundStyle(popup.color)
            .shadow(color: .white, radius: 0, x: 2, y: 2)
            .scaleEffect(popped ? 1 : 0.2)
            .offset(x: flying ? cos(popup.angle) * popup.distance : 0,
                    y: flying ? sin(popup.angle) * popup.distance : 0)
            .opacity(flying ? 0 : 1)
            .allowsHitTesting(false) // taps go through to the bear
            .onAppear {
                withAnimation(.spring(duration: 0.25, bounce: 0.5)) { popped = true }
                withAnimation(.easeIn(duration: 0.8)) { flying = true }
            }
    }
}

#Preview {
    ContentView()
        // In-memory database so the preview never touches your real save
        .modelContainer(for: GameState.self, inMemory: true)
}

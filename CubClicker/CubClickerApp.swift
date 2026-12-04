//
//  CubClickerApp.swift
//  CubClicker
//

import SwiftUI
import SwiftData

@main
struct CubClickerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // Creates the database for GameState and puts a ModelContext in the environment
        .modelContainer(for: GameState.self)
    }
}

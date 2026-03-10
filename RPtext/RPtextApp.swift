//
//  RPtextApp.swift
//  RPtext
//
//  Created by Arthur on 01/01/2026.
//  An AI-powered text adventure game using Claude API
//

import SwiftUI

@main
struct RPtextApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Game") {
                    // Handled by view
                }
                .keyboardShortcut("n", modifiers: .command)
            }
        }
    }
}

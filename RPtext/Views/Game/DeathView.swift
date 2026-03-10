//
//  DeathView.swift
//  RPtext
//
//  Game over / death screen
//

import SwiftUI

struct DeathView: View {
    @ObservedObject var viewModel: GameViewModel
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("💀").font(.system(size: 80))
                
                Text("You Have Fallen")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
                
                let char = viewModel.gameState.character
                VStack(spacing: 4) {
                    Text("\(char.name), Level \(char.level) \(char.className)")
                        .foregroundColor(.gray)
                    Text("Enemies defeated: \(char.enemiesDefeated)")
                        .font(.caption).foregroundColor(.gray)
                    Text("Total damage dealt: \(char.totalDamageDealt)")
                        .font(.caption).foregroundColor(.gray)
                    Text("Times knocked out: \(char.timesKnockedOut)")
                        .font(.caption).foregroundColor(.gray)
                }
                
                HStack(spacing: 16) {
                    Button("Revive (Half HP)") {
                        viewModel.reviveCharacter()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    
                    Button("New Game") {
                        viewModel.startNewGame()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }
}

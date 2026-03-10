//
//  APIKeySetupView.swift
//  RPtext
//
//  Created by Arthur on 01/01/2026.
//  API key setup view
//

import SwiftUI

struct APIKeySetupView: View {
    @ObservedObject var viewModel: GameViewModel
    @State private var tempAPIKey = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "key.fill").font(.system(size: 60)).foregroundColor(.accentColor)
            Text("Welcome to RPtext").font(.title).fontWeight(.bold)
            Text("Enter your Claude API key").foregroundColor(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                SecureField("API Key", text: $tempAPIKey).textFieldStyle(.roundedBorder).frame(width: 400)
                Text("Get your key from console.anthropic.com").font(.caption).foregroundColor(.secondary)
            }
            Button("Start") {
                viewModel.apiKey = tempAPIKey
                viewModel.saveAPIKey()
            }
            .buttonStyle(.borderedProminent)
            .disabled(tempAPIKey.isEmpty)
        }
        .padding(40)
        .frame(minWidth: 600, minHeight: 400)
    }
}

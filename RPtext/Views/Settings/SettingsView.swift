//
//  SettingsView.swift
//  RPtext
//
//  Settings panel with API key, sound, and gameplay options
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: GameViewModel
    @Binding var isPresented: Bool
    @State private var tempAPIKey = ""
    @State private var soundEnabled = SoundManager.enabled
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Settings").font(.title2).fontWeight(.bold)
                Spacer()
            }
            .padding()
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Claude API
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Claude API").font(.headline).foregroundColor(.secondary)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("API Key").font(.subheadline).fontWeight(.medium)
                            SecureField("API Key", text: $tempAPIKey).textFieldStyle(.roundedBorder)
                            Text("Get your key from console.anthropic.com").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    
                    Divider()
                    
                    // Sound
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Audio").font(.headline).foregroundColor(.secondary)
                        Toggle("Sound Effects", isOn: $soundEnabled)
                            .onChange(of: soundEnabled) { _, newValue in
                                SoundManager.enabled = newValue
                                UserDefaults.standard.set(newValue, forKey: "soundEnabled")
                            }
                    }
                    
                    Divider()
                    
                    // Gameplay
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Gameplay").font(.headline).foregroundColor(.secondary)
                        settingPicker("Difficulty", selection: $viewModel.difficulty, options: ["Easy", "Normal", "Hard", "Brutal"])
                        settingPicker("Narrative Detail", selection: $viewModel.narrativeDetail, options: ["Concise", "Balanced", "Descriptive"])
                        settingPicker("Story Tone", selection: $viewModel.storyTone, options: ["Serious", "Balanced", "Humorous"])
                        settingPicker("Hint Level", selection: $viewModel.hintLevel, options: ["None", "Subtle", "Obvious"])
                        settingPicker("Content Rating", selection: $viewModel.contentRating, options: ["Family-Friendly", "Teen", "Mature"])
                    }
                    
                    Divider()
                    
                    // Technical
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Technical").font(.headline).foregroundColor(.secondary)
                        settingPicker("Response Length", selection: $viewModel.responseLength, options: [768, 1024, 2048], labels: ["Short (768)", "Medium (1024)", "Long (2048)"])
                    }
                    
                    Divider()
                    
                    // Game Management
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Game Management").font(.headline).foregroundColor(.secondary)
                        HStack(spacing: 12) {
                            Button("Export Story") { viewModel.exportStory() }.buttonStyle(.bordered)
                        }
                    }
                    
                    Divider()
                    
                    // Keyboard Shortcuts reference
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Keyboard Shortcuts").font(.headline).foregroundColor(.secondary)
                        shortcutRow("⌘S", "Quick Save")
                        shortcutRow("⌘L", "Quick Load")
                        shortcutRow("⌘R", "Retry Last Response")
                        shortcutRow("⌘J", "Quest Journal")
                        shortcutRow("⌘M", "Locations Map")
                        shortcutRow("⌘O", "Save/Load Menu")
                    }
                }
                .padding()
            }
            Divider()
            HStack {
                Text("Changes apply immediately").font(.caption).foregroundColor(.secondary)
                Spacer()
                Button("Done") {
                    if !tempAPIKey.isEmpty && tempAPIKey != viewModel.apiKey {
                        viewModel.apiKey = tempAPIKey
                        viewModel.saveAPIKey()
                    }
                    viewModel.saveSettings()
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: 600, height: 700)
        .onAppear {
            tempAPIKey = viewModel.apiKey
            soundEnabled = SoundManager.enabled
        }
    }
    
    func settingPicker(_ label: String, selection: Binding<String>, options: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline).fontWeight(.medium)
            Picker(label, selection: selection) {
                ForEach(options, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
    
    func settingPicker(_ label: String, selection: Binding<Int>, options: [Int], labels: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline).fontWeight(.medium)
            Picker(label, selection: selection) {
                ForEach(Array(zip(options, labels)), id: \.0) { val, lbl in
                    Text(lbl).tag(val)
                }
            }
            .pickerStyle(.segmented)
        }
    }
    
    func shortcutRow(_ keys: String, _ description: String) -> some View {
        HStack {
            Text(keys)
                .font(.system(.caption, design: .monospaced))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.15))
                .cornerRadius(4)
            Text(description).font(.caption).foregroundColor(.secondary)
        }
    }
}

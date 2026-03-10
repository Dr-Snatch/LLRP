//
//  ContentView.swift
//  RPtext
//
//  Main view coordinating the game interface — text input works for both combat and exploration
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = GameViewModel()
    @State private var inputText = ""
    @State private var showingSettings = false
    @State private var showingWallet = false
    @State private var showingSaveLoad = false
    @State private var showingJournal = false
    @State private var showingLocations = false
    @State private var showingWorldInfo = false
    @State private var eventMonitor: Any?
    
    var body: some View {
        if !viewModel.gameStarted {
            SceneSetupView(viewModel: viewModel)
        } else {
            gameView
        }
    }
    
    var gameView: some View {
        ZStack {
            HStack(spacing: 0) {
                // Sidebar
                CharacterStatsView(viewModel: viewModel, showingWallet: $showingWallet)
                Divider()
                
                // Main content area
                VStack(spacing: 0) {
                    // Combat overlay
                    if viewModel.gameState.activeCombat != nil {
                        CombatView(viewModel: viewModel)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    
                    // Message scroll area
                    messageArea
                    
                    // Suggested actions (hybrid choice + free-text)
                    if !viewModel.gameState.suggestedActions.isEmpty && !viewModel.isLoading && !viewModel.isInCombat {
                        suggestedActionsBar
                    }
                    
                    Divider()
                    
                    // Input area — always active (combat or exploration)
                    inputBar
                }
            }
            
            // Death overlay
            if viewModel.gameState.character.isDead && viewModel.gameState.activeCombat == nil {
                DeathView(viewModel: viewModel)
                    .transition(.opacity)
            }
            
            // Notification toast
            if viewModel.showingSaveNotification {
                notificationToast
            }
        }
        .frame(minWidth: 900, minHeight: 500)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button(action: { showingJournal = true }) {
                    Label("Journal", systemImage: "book")
                }
                .keyboardShortcut("j", modifiers: .command)
                
                Button(action: { showingLocations = true }) {
                    Label("Map", systemImage: "map")
                }
                .keyboardShortcut("m", modifiers: .command)
                
                Button(action: { showingWorldInfo = true }) {
                    Label("World", systemImage: "person.3")
                }
                .keyboardShortcut("w", modifiers: .command)
                
                Button("Save/Load") { showingSaveLoad = true }
                    .keyboardShortcut("o", modifiers: .command)
                
                Button("Settings") { showingSettings = true }
                
                Button("New Game") { viewModel.startNewGame(); inputText = "" }
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(viewModel: viewModel, isPresented: $showingSettings)
        }
        .sheet(isPresented: $showingWallet) {
            WalletView(character: viewModel.gameState.character)
        }
        .sheet(isPresented: $showingSaveLoad) {
            SaveLoadView(viewModel: viewModel)
        }
        .sheet(isPresented: $showingJournal) {
            QuestJournalView(gameState: viewModel.gameState)
        }
        .sheet(isPresented: $showingLocations) {
            LocationsView(gameState: viewModel.gameState)
        }
        .sheet(isPresented: $showingWorldInfo) {
            WorldInfoView(gameState: viewModel.gameState)
        }
        .onAppear { setupKeyboardShortcuts() }
        .onDisappear { teardownKeyboardShortcuts() }
    }
    
    // MARK: - Message Area
    
    var messageArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if viewModel.gameState.conversationHistory.isEmpty && !viewModel.isLoading {
                        Text("Starting your adventure...")
                            .foregroundColor(.secondary)
                            .padding()
                    }
                    
                    ForEach(viewModel.gameState.conversationHistory) { message in
                        MessageView(message: message)
                            .id(message.id)
                    }
                    
                    if viewModel.isStreaming && !viewModel.displayStreamingText.isEmpty {
                        StreamingMessageView(text: viewModel.displayStreamingText)
                            .id("streaming")
                    }
                    
                    if viewModel.isLoading && viewModel.currentStreamingText.isEmpty {
                        HStack {
                            ProgressView().scaleEffect(0.8)
                            Text("The story continues...").foregroundColor(.secondary).font(.caption)
                        }
                        .padding()
                    }
                    
                    if let error = viewModel.errorMessage {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange)
                            Text(error).foregroundColor(.red).font(.caption)
                            Spacer()
                            Button("Retry") {
                                viewModel.retryLastMessage()
                            }
                            .font(.caption)
                            .buttonStyle(.bordered)
                        }
                        .padding()
                    }
                }
                .padding()
            }
            .onChange(of: viewModel.gameState.conversationHistory.count) { _, _ in
                if let lastMessage = viewModel.gameState.conversationHistory.last {
                    withAnimation { proxy.scrollTo(lastMessage.id, anchor: .bottom) }
                }
            }
            .onChange(of: viewModel.currentStreamingText) { _, _ in
                withAnimation { proxy.scrollTo("streaming", anchor: .bottom) }
            }
        }
    }
    
    // MARK: - Input Bar
    
    var inputBar: some View {
        let isDead = viewModel.gameState.character.isDead
        let inCombat = viewModel.isInCombat
        let combatWaiting = viewModel.gameState.activeCombat?.waitingForPlayer ?? false
        let combatComplete = viewModel.gameState.activeCombat?.isComplete ?? false
        
        // Input is enabled during combat when it's the player's turn
        let inputDisabled = viewModel.isLoading || isDead || (inCombat && !combatWaiting) || combatComplete
        
        let placeholder: String = {
            if isDead {
                return "You are unconscious..."
            } else if combatComplete {
                return "Click Continue to proceed..."
            } else if inCombat && !combatWaiting {
                return "Resolving your action..."
            } else if inCombat && combatWaiting {
                return "Describe your combat action..."
            } else {
                return "What do you do?"
            }
        }()
        
        return HStack(spacing: 12) {
            // Retry button
            if viewModel.canRetry && !viewModel.isLoading {
                Button(action: { viewModel.retryLastMessage() }) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Retry last response")
            }
            
            // Cancel button during streaming
            if viewModel.isLoading {
                Button(action: { viewModel.cancelStreaming() }) {
                    Image(systemName: "stop.circle.fill")
                        .font(.title2)
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
                .help("Cancel")
            }
            
            // Combat indicator
            if inCombat && !combatComplete {
                Image(systemName: "flame.fill")
                    .foregroundColor(.red)
                    .font(.caption)
                    .help("In Combat")
            }
            
            TextField(placeholder, text: $inputText)
                .textFieldStyle(.plain)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(inCombat && combatWaiting ? Color.red.opacity(0.4) : Color.clear, lineWidth: 1)
                        )
                )
                .onSubmit { sendMessage() }
                .disabled(inputDisabled)
            
            Button(action: sendMessage) {
                Image(systemName: inCombat ? "bolt.circle.fill" : "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundColor(inputText.isEmpty ? .gray : (inCombat ? .red : .accentColor))
            }
            .buttonStyle(.plain)
            .disabled(inputText.isEmpty || inputDisabled)
        }
        .padding()
    }
    
    // MARK: - Suggested Actions
    
    var suggestedActionsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(viewModel.gameState.suggestedActions.enumerated()), id: \.offset) { index, action in
                    Button(action: {
                        inputText = action
                        sendMessage()
                    }) {
                        Text(action)
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.accentColor.opacity(0.12))
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.accentColor.opacity(0.3), lineWidth: 0.5)
                            )
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 6)
        }
        .background(Color(nsColor: .windowBackgroundColor).opacity(0.5))
    }
    
    // MARK: - Notification Toast
    
    var notificationToast: some View {
        VStack {
            Spacer()
            HStack {
                Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                Text(viewModel.saveNotificationMessage).fontWeight(.medium)
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)
            .shadow(radius: 10)
            .padding(.bottom, 80)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
        .animation(.spring(), value: viewModel.showingSaveNotification)
    }
    
    // MARK: - Input
    
    private func sendMessage() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        if trimmed.count > 500 {
            viewModel.showNotification("⚠️ Input too long (max 500 chars)")
            return
        }
        
        let command = trimmed
        inputText = ""
        
        // Route through unified handler (combat or exploration)
        Task { await viewModel.handlePlayerInput(command) }
    }
    
    // MARK: - Keyboard Shortcuts
    
    private func setupKeyboardShortcuts() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.modifierFlags.contains(.command) {
                switch event.charactersIgnoringModifiers {
                case "s":
                    viewModel.quickSave()
                    return nil
                case "l":
                    viewModel.quickLoad()
                    return nil
                case "r":
                    viewModel.retryLastMessage()
                    return nil
                default:
                    break
                }
            }
            return event
        }
    }
    
    private func teardownKeyboardShortcuts() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}

// MARK: - Streaming Message

struct StreamingMessageView: View {
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(.system(size: 17, design: .serif))
                .foregroundColor(.primary.opacity(0.9))
                .lineSpacing(5)
                .kerning(0.2)
                .textSelection(.enabled)
            HStack(spacing: 4) {
                Circle().fill(Color.accentColor).frame(width: 6, height: 6)
                Text("Typing...").font(.caption2).foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

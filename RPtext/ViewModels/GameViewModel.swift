//
//  GameViewModel.swift
//  RPtext
//
//  Main ViewModel — delegates to GameEngine, SaveManager, PromptBuilder
//  Combat is now fully text-driven through AI narration
//

import Foundation
import Combine
import AppKit
import UniformTypeIdentifiers

@MainActor
class GameViewModel: ObservableObject {
    @Published var gameState: GameState
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var apiKey: String = ""
    @Published var gameStarted = false
    @Published var currentStreamingText = ""
    @Published var isStreaming = false
    @Published var difficulty = "Normal"
    @Published var narrativeDetail = "Balanced"
    @Published var storyTone = "Balanced"
    @Published var hintLevel = "Subtle"
    @Published var contentRating = "Teen"
    @Published var responseLength = 1024
    @Published var showingSaveNotification = false
    @Published var saveNotificationMessage = ""
    
    private var claudeService: ClaudeService?
    private var notificationTask: Task<Void, Never>?
    private var streamingTask: Task<Void, Never>?
    
    // MARK: - Reading Pace Buffer
    
    /// Raw chunks from API accumulate here
    private var streamBuffer = ""
    /// Full raw response (for JSON parsing at finalization)
    private var fullRawResponse = ""
    /// Whether the API has finished sending chunks
    private var streamSourceComplete = false
    /// The drain task that feeds characters at reading pace
    private var streamDrainTask: Task<Void, Never>?
    /// Completion callback stored for when drain finishes
    private var pendingStreamCompletion: ((String) -> Void)?
    
    /// Characters released per tick — controls reading speed
    /// 2 chars every 55ms ≈ 36 chars/sec ≈ 6 words/sec (slow, atmospheric reading pace)
    private let charsPerTick = 2
    /// Nanoseconds between ticks (~55ms)
    private let tickInterval: UInt64 = 55_000_000
    
    /// Cleaned streaming text with JSON stripped in real-time
    var displayStreamingText: String {
        stripJSONFromStreaming(currentStreamingText)
    }
    
    var canRetry: Bool {
        gameState.conversationHistory.count >= 2 &&
        gameState.conversationHistory.last?.role == "assistant"
    }
    
    /// Whether input should be routed to combat handler
    var isInCombat: Bool {
        gameState.activeCombat != nil && !(gameState.activeCombat?.isComplete ?? true)
    }
    
    init() {
        self.gameState = GameState()
        
        if let savedKey = UserDefaults.standard.string(forKey: "claudeAPIKey"), !savedKey.isEmpty {
            self.apiKey = savedKey
        }
        self.claudeService = ClaudeService(apiKey: self.apiKey)
        loadSettings()
    }
    
    // MARK: - Stream Pacing
    
    /// Start the reading-pace drain loop
    private func startStreamDrain() {
        streamDrainTask?.cancel()
        streamDrainTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self = self else { return }
                
                if !self.streamBuffer.isEmpty {
                    // Pull a small batch of characters from the buffer
                    let count = min(self.charsPerTick, self.streamBuffer.count)
                    let endIndex = self.streamBuffer.index(self.streamBuffer.startIndex, offsetBy: count)
                    let chunk = String(self.streamBuffer[self.streamBuffer.startIndex..<endIndex])
                    self.streamBuffer.removeSubrange(self.streamBuffer.startIndex..<endIndex)
                    self.currentStreamingText += chunk
                } else if self.streamSourceComplete {
                    // Buffer empty and API done — finalize
                    let raw = self.fullRawResponse
                    self.pendingStreamCompletion?(raw)
                    self.pendingStreamCompletion = nil
                    return
                }
                
                try? await Task.sleep(nanoseconds: self.tickInterval)
            }
        }
    }
    
    /// Feed a chunk from the API into the buffer
    private func bufferStreamChunk(_ chunk: String) {
        streamBuffer += chunk
        fullRawResponse += chunk
    }
    
    /// Signal that the API has finished sending
    private func markStreamSourceComplete() {
        streamSourceComplete = true
    }
    
    /// Reset all stream state for a new request
    private func resetStreamState() {
        streamDrainTask?.cancel()
        streamDrainTask = nil
        streamBuffer = ""
        fullRawResponse = ""
        streamSourceComplete = false
        pendingStreamCompletion = nil
        currentStreamingText = ""
        isStreaming = true
        isLoading = true
        errorMessage = nil
    }
    
    // MARK: - System Prompt
    
    private var systemPrompt: String {
        PromptBuilder.buildSystemPrompt(
            gameState: gameState,
            difficulty: difficulty,
            narrativeDetail: narrativeDetail,
            storyTone: storyTone,
            hintLevel: hintLevel,
            contentRating: contentRating
        )
    }
    
    private var combatPrompt: String {
        PromptBuilder.buildCombatPrompt(
            gameState: gameState,
            difficulty: difficulty,
            storyTone: storyTone,
            contentRating: contentRating
        )
    }
    
    // MARK: - Game Setup
    
    func startWithCharacter(character: CharacterSheet, genre: String, setting: String, characterDesc: String, additionalContext: String) {
        gameState.character = character
        gameState.genre = genre
        gameState.settingDescription = setting
        gameState.characterDescription = characterDesc
        gameState.additionalContext = additionalContext
        
        generateStartingItems(for: genre)
        gameStarted = true
        
        gameState.journal.append(JournalEntry(text: "Adventure began in \(setting)", type: .note))
        
        Task {
            await sendCommand("Begin the adventure. Drop me right into a scene — mid-action or mid-moment. No preamble, no \"welcome to\" intro. Start with something happening.")
        }
    }
    
    func setupGame(genre: String, setting: String, character: String, additionalContext: String) {
        gameState.genre = genre
        gameState.settingDescription = setting
        gameState.characterDescription = character
        gameState.additionalContext = additionalContext
        
        generateStartingItems(for: genre)
        gameStarted = true
        
        Task { await sendCommand("Begin the adventure") }
    }
    
    // MARK: - Unified Input Handler
    
    /// Routes player input to either combat or exploration handler
    func handlePlayerInput(_ input: String) async {
        if isInCombat {
            await sendCombatCommand(input)
        } else {
            await sendCommand(input)
        }
    }
    
    // MARK: - Send Command (Exploration)
    
    func sendCommand(_ command: String) async {
        let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Please enter a command."
            return
        }
        
        let isStartCommand = trimmed == "Begin the adventure" ||
                             trimmed.starts(with: "Begin the adventure") ||
                             trimmed.starts(with: "[SYSTEM:")
        
        let quality = isStartCommand ? "basic" : GameEngine.assessActionQuality(trimmed)
        
        if !isStartCommand {
            let userMessage = Message(role: "user", content: trimmed)
            gameState.conversationHistory.append(userMessage)
        }
        
        let history = PromptBuilder.windowedHistory(gameState: gameState)
        
        resetStreamState()
        
        // Set up what happens when the buffer finishes draining
        pendingStreamCompletion = { [weak self] raw in
            guard let self = self else { return }
            self.finalizeResponse(raw, actionQuality: quality)
        }
        
        startStreamDrain()
        
        streamingTask = Task {
            do {
                let streamChunk: (String) -> Void = { [weak self] chunk in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.bufferStreamChunk(chunk)
                    }
                }
                
                let streamComplete: () -> Void = { [weak self] in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.markStreamSourceComplete()
                    }
                }
                
                guard !apiKey.isEmpty && apiKey != "YOUR_API_KEY_HERE" else {
                    await MainActor.run {
                        errorMessage = "Please set your Claude API key in Settings"
                        isLoading = false; isStreaming = false
                        if !isStartCommand { gameState.conversationHistory.removeLast() }
                    }
                    return
                }
                try await claudeService!.sendMessageStreaming(
                    history: Array(history),
                    userInput: trimmed,
                    systemPrompt: systemPrompt,
                    maxTokens: responseLength,
                    onChunk: streamChunk,
                    onComplete: streamComplete
                )
            } catch is CancellationError {
                await MainActor.run {
                    self.streamDrainTask?.cancel()
                    // Flush any remaining buffer to display
                    self.currentStreamingText += self.streamBuffer
                    self.streamBuffer = ""
                    if !currentStreamingText.isEmpty {
                        let partial = stripJSON(from: currentStreamingText)
                        if !partial.isEmpty {
                            let msg = Message(role: "assistant", content: partial + "\n\n*[Response interrupted]*", type: .system)
                            gameState.conversationHistory.append(msg)
                        }
                    }
                    currentStreamingText = ""
                    isStreaming = false
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.streamDrainTask?.cancel()
                    errorMessage = "Error: \(error.localizedDescription)"
                    if !isStartCommand && gameState.conversationHistory.last?.role == "user" {
                        gameState.conversationHistory.removeLast()
                    }
                    isStreaming = false
                    isLoading = false
                    currentStreamingText = ""
                }
            }
        }
    }
    
    // MARK: - Send Combat Command (Text-Driven Combat)
    
    func sendCombatCommand(_ input: String) async {
        guard var combat = gameState.activeCombat, combat.waitingForPlayer, !combat.isComplete else { return }
        
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Describe your combat action!"
            return
        }
        
        // Mark as processing
        combat.waitingForPlayer = false
        combat.lastPlayerAction = trimmed
        gameState.activeCombat = combat
        
        // Log the player's action
        combat.addLog("➤ \(trimmed)", isPlayer: true)
        gameState.activeCombat = combat
        
        // Assess quality client-side (sent as hint to AI)
        let quality = GameEngine.assessCombatActionQuality(trimmed, character: gameState.character, enemy: combat.enemy)
        
        // Build the combat-specific user message
        let combatInput = "[COMBAT ACTION | Quality Hint: \(quality)] \(trimmed)"
        
        // Add to conversation history as a user message
        let userMessage = Message(role: "user", content: trimmed, type: .combat)
        gameState.conversationHistory.append(userMessage)
        
        // Use only recent combat messages for context (not full history)
        let recentHistory = gameState.conversationHistory.suffix(10)
        
        resetStreamState()
        
        // Set up what happens when the buffer finishes draining
        pendingStreamCompletion = { [weak self] raw in
            guard let self = self else { return }
            self.finalizeCombatResponse(raw, quality: quality)
        }
        
        startStreamDrain()
        
        streamingTask = Task {
            do {
                let streamChunk: (String) -> Void = { [weak self] chunk in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.bufferStreamChunk(chunk)
                    }
                }
                
                let streamComplete: () -> Void = { [weak self] in
                    guard let self = self else { return }
                    Task { @MainActor in
                        self.markStreamSourceComplete()
                    }
                }
                
                guard !apiKey.isEmpty && apiKey != "YOUR_API_KEY_HERE" else {
                    await MainActor.run {
                        errorMessage = "Please set your Claude API key in Settings"
                        isLoading = false; isStreaming = false
                        self.gameState.activeCombat?.waitingForPlayer = true
                        self.gameState.conversationHistory.removeLast()
                    }
                    return
                }
                try await claudeService!.sendMessageStreaming(
                    history: Array(recentHistory),
                    userInput: combatInput,
                    systemPrompt: combatPrompt,
                    maxTokens: responseLength,
                    onChunk: streamChunk,
                    onComplete: streamComplete
                )
            } catch is CancellationError {
                await MainActor.run {
                    self.streamDrainTask?.cancel()
                    self.currentStreamingText += self.streamBuffer
                    self.streamBuffer = ""
                    if !currentStreamingText.isEmpty {
                        let partial = stripJSON(from: currentStreamingText)
                        if !partial.isEmpty {
                            let msg = Message(role: "assistant", content: partial + "\n\n*[Response interrupted]*", type: .combat)
                            gameState.conversationHistory.append(msg)
                        }
                    }
                    currentStreamingText = ""
                    isStreaming = false
                    isLoading = false
                    gameState.activeCombat?.waitingForPlayer = true
                }
            } catch {
                await MainActor.run {
                    self.streamDrainTask?.cancel()
                    errorMessage = "Error: \(error.localizedDescription)"
                    if gameState.conversationHistory.last?.role == "user" {
                        gameState.conversationHistory.removeLast()
                    }
                    isStreaming = false
                    isLoading = false
                    currentStreamingText = ""
                    gameState.activeCombat?.waitingForPlayer = true
                }
            }
        }
    }
    
    // MARK: - Cancel Streaming
    
    func cancelStreaming() {
        streamingTask?.cancel()
        streamingTask = nil
        streamDrainTask?.cancel()
        streamDrainTask = nil
    }
    
    // MARK: - Finalize Exploration Response
    
    private func finalizeResponse(_ fullResponse: String, actionQuality: String) {
        let cleanedResponse = stripJSON(from: fullResponse)
        let msgType = extractMessageType(from: fullResponse)
        let assistantMessage = Message(role: "assistant", content: cleanedResponse, type: msgType)
        gameState.conversationHistory.append(assistantMessage)
        
        // Advance narrative state
        gameState.world.narrativeState.advanceTurn()
        
        // Fire any ready consequences (mark them as fired)
        let ready = gameState.world.readyConsequences(atTurn: gameState.world.narrativeState.currentTurn)
        for consequence in ready {
            gameState.world.fireConsequence(id: consequence.id)
            gameState.journal.append(JournalEntry(text: "\(consequence.category.rawValue.capitalized): \(consequence.description)", type: .note))
        }
        
        parseResponseForStatChanges(fullResponse, actionQuality: actionQuality)
        
        if PromptBuilder.shouldSummarize(gameState: gameState) {
            Task { await summarizeOldMessages() }
        }
        
        currentStreamingText = ""
        isStreaming = false
        isLoading = false
    }
    
    // MARK: - Finalize Combat Response
    
    private func finalizeCombatResponse(_ fullResponse: String, quality: String) {
        guard var combat = gameState.activeCombat else {
            currentStreamingText = ""
            isStreaming = false
            isLoading = false
            return
        }
        
        let cleanedResponse = stripJSON(from: fullResponse)
        let assistantMessage = Message(role: "assistant", content: cleanedResponse, type: .combat)
        gameState.conversationHistory.append(assistantMessage)
        
        // Parse combat-specific JSON
        if let json = extractJSON(from: fullResponse) {
            parseCombatJSON(json, combat: &combat, quality: quality)
        } else {
            // No JSON found — apply basic quality consequences and continue
            applyActionQualityConsequences(quality)
            combat.addLog("(No state update received)", isSystem: true)
        }
        
        // Check end conditions
        if combat.enemy.currentHP <= 0 || (gameState.activeCombat?.enemy.currentHP ?? 1) <= 0 {
            combat.enemy.currentHP = 0
            combat.isComplete = true
            combat.playerWon = true
            combat.addLog("💀 \(combat.enemy.name) has been defeated!", isSystem: true)
            SoundManager.play(.victory)
        } else if gameState.character.isDead {
            combat.isComplete = true
            combat.playerWon = false
            combat.addLog("💀 You have been defeated!", isSystem: true)
            gameState.character.timesKnockedOut += 1
            SoundManager.play(.death)
        } else if combat.fled {
            combat.isComplete = true
            combat.addLog("🏃 You escaped!", isSystem: true)
            SoundManager.play(.flee)
        } else {
            // Combat continues — advance turn, player goes again
            combat.turnNumber += 1
            combat.waitingForPlayer = true
            
            // Tick status effects
            let effectMessages = gameState.character.tickStatusEffects()
            for msg in effectMessages {
                combat.addLog(msg, isSystem: true)
            }
            gameState.character.tickSpellCooldowns()
            
            // Tick enemy status effects
            for i in combat.enemy.statusEffects.indices.reversed() {
                combat.enemy.statusEffects[i].tick()
            }
            let expired = combat.enemy.statusEffects.filter { $0.isExpired }
            for effect in expired {
                combat.addLog("\(effect.type.icon) \(combat.enemy.name)'s \(effect.type.displayName) wore off.", isSystem: true)
            }
            combat.enemy.statusEffects.removeAll { $0.isExpired }
            
            // Check death from DOT effects
            if gameState.character.isDead {
                combat.isComplete = true
                combat.playerWon = false
                combat.addLog("💀 You succumbed to your wounds!", isSystem: true)
                gameState.character.timesKnockedOut += 1
                SoundManager.play(.death)
            }
        }
        
        gameState.activeCombat = combat
        currentStreamingText = ""
        isStreaming = false
        isLoading = false
    }
    
    // MARK: - Parse Combat JSON
    
    private func parseCombatJSON(_ json: [String: Any], combat: inout CombatState, quality: String) {
        // Action quality from AI (or fallback to client assessment)
        let aiQuality = json["action_quality"] as? String ?? quality
        applyActionQualityConsequences(aiQuality)
        
        // Player damage dealt
        if let dmgDealt = json["player_damage_dealt"] as? Int, dmgDealt > 0 {
            combat.enemy.currentHP = max(0, combat.enemy.currentHP - dmgDealt)
            gameState.character.totalDamageDealt += dmgDealt
            combat.addLog("⚔️ Dealt \(dmgDealt) damage to \(combat.enemy.name)", isPlayer: true, damage: dmgDealt)
            SoundManager.play(.hit)
        }
        
        // Sync enemy HP from AI (authoritative)
        if let enemyHP = json["enemy_hp_remaining"] as? Int {
            let clampedHP = max(0, min(combat.enemy.maxHP, enemyHP))
            combat.enemy.currentHP = clampedHP
        }
        
        // Player damage taken
        if let dmgTaken = json["player_damage_taken"] as? Int, dmgTaken > 0 {
            gameState.character.currentHP = max(0, gameState.character.currentHP - dmgTaken)
            gameState.character.totalDamageTaken += dmgTaken
            combat.addLog("💥 Took \(dmgTaken) damage", damage: dmgTaken)
            SoundManager.play(.enemyHit)
        }
        
        // HP/MP changes (from spells, items, etc.)
        if let hpChange = json["player_hp_change"] as? Int, hpChange != 0 {
            gameState.character.currentHP = max(0, min(gameState.character.maxHP, gameState.character.currentHP + hpChange))
            if hpChange > 0 {
                combat.addLog("💚 Restored \(hpChange) HP", isPlayer: true)
                SoundManager.play(.heal)
            }
        }
        if let mpChange = json["player_mp_change"] as? Int, mpChange != 0 {
            gameState.character.currentMP = max(0, min(gameState.character.maxMP, gameState.character.currentMP + mpChange))
            if mpChange < 0 {
                combat.addLog("🔮 Spent \(abs(mpChange)) MP", isPlayer: true)
            }
        }
        
        // Spell used — deduct MP and set cooldown
        if let spellName = json["spell_used"] as? String, !spellName.isEmpty {
            if let spell = SpellDefinition.spell(named: spellName) {
                // Only deduct if AI didn't already handle via mp_change
                if json["player_mp_change"] == nil {
                    gameState.character.currentMP = max(0, gameState.character.currentMP - spell.mpCost)
                }
                if spell.cooldown > 0 {
                    gameState.character.spellCooldowns[spellName] = spell.cooldown
                }
                combat.addLog("🔮 Cast \(spellName)!", isPlayer: true)
                SoundManager.play(.spell)
            }
        }
        
        // Item used — consume from inventory
        if let itemName = json["item_used"] as? String, !itemName.isEmpty {
            if let result = gameState.character.consumeItem(named: itemName) {
                combat.addLog(result, isPlayer: true)
                SoundManager.play(.useItem)
            }
        }
        
        // Fled
        if let fled = json["fled"] as? Bool, fled {
            combat.fled = true
        }
        
        // Enemy defeated
        if let defeated = json["enemy_defeated"] as? Bool, defeated {
            combat.enemy.currentHP = 0
        }
        
        // Player defeated
        if let playerDefeated = json["player_defeated"] as? Bool, playerDefeated {
            gameState.character.currentHP = 0
        }
        
        // Status effects on player
        if let effects = json["status_effects_add_player"] as? [[String: Any]] {
            for effectData in effects {
                if let typeStr = effectData["type"] as? String,
                   let turns = effectData["turns"] as? Int {
                    let power = effectData["power"] as? Int ?? 0
                    if let effectType = parseEffectType(typeStr) {
                        gameState.character.addStatusEffect(StatusEffect(type: effectType, turnsRemaining: turns, power: power))
                        combat.addLog("\(effectType.icon) \(effectType.displayName) applied to you!", isSystem: true)
                    }
                }
            }
        }
        
        // Status effects on enemy
        if let effects = json["status_effects_add_enemy"] as? [[String: Any]] {
            for effectData in effects {
                if let typeStr = effectData["type"] as? String,
                   let turns = effectData["turns"] as? Int {
                    let power = effectData["power"] as? Int ?? 0
                    if let effectType = parseEffectType(typeStr) {
                        combat.enemy.statusEffects.append(StatusEffect(type: effectType, turnsRemaining: turns, power: power))
                        combat.addLog("\(effectType.icon) \(combat.enemy.name) is \(effectType.displayName)!", isSystem: true)
                    }
                }
            }
        }
        
        // Suggested actions for combat
        if let actions = json["suggested_actions"] as? [String], !actions.isEmpty {
            gameState.suggestedActions = actions
        }
        
        // Mood
        if let moodStr = json["mood"] as? String, let mood = SceneMood(rawValue: moodStr) {
            gameState.world.narrativeState.currentMood = mood
        }
    }
    
    private func parseEffectType(_ typeStr: String) -> StatusEffectType? {
        switch typeStr.lowercased() {
        case "poison": return .poison
        case "burning": return .burning
        case "bleeding": return .bleeding
        case "stunned": return .stunned
        case "shielded": return .shielded
        case "weakened": return .weakened
        case "strengthbuff", "strength_buff", "empowered": return .strengthBuff
        case "inspired": return .inspired
        case "marked": return .marked
        case "entangled": return .entangled
        case "enraged": return .enraged
        default: return nil
        }
    }
    
    // MARK: - Retry Last
    
    func retryLastMessage() {
        guard gameState.conversationHistory.count >= 2 else { return }
        guard !isLoading else { return }
        
        if gameState.conversationHistory.last?.role == "assistant" {
            gameState.conversationHistory.removeLast()
        }
        
        if let lastUser = gameState.conversationHistory.last, lastUser.role == "user" {
            gameState.conversationHistory.removeLast()
            Task { await handlePlayerInput(lastUser.content) }
        }
    }
    
    // MARK: - Combat System
    
    func startCombat(enemy: Enemy) {
        var combat = CombatState(enemy: enemy)
        combat.addLog("⚔️ \(enemy.name) appears! (\(enemy.icon) Level \(enemy.level))", isSystem: true)
        combat.addLog("Describe your first action to begin fighting!", isSystem: true)
        combat.waitingForPlayer = true
        
        gameState.activeCombat = combat
        
        addSystemMessage("⚔️ \(enemy.name) attacks! (Level \(enemy.level))")
        gameState.journal.append(JournalEntry(text: "Engaged in combat with \(enemy.name)", type: .combat))
        
        SoundManager.play(.combatStart)
    }
    
    func endCombat() {
        guard let combat = gameState.activeCombat else { return }
        
        if combat.playerWon {
            let leveledUp = gameState.character.gainXP(combat.enemy.xpReward)
            gameState.character.addCurrency(combat.enemy.goldReward, type: .gold, reason: "Defeated \(combat.enemy.name)")
            gameState.character.enemiesDefeated += 1
            
            addSystemMessage("Victory! +\(combat.enemy.xpReward) XP, +\(combat.enemy.goldReward) gold")
            gameState.journal.append(JournalEntry(text: "Defeated \(combat.enemy.name) (Lv\(combat.enemy.level))", type: .combat))
            
            if leveledUp {
                addMessage("🎉 Level Up! You are now Level \(gameState.character.level)! +2 skill points.", type: .levelUp)
                showNotification("🎉 Level \(gameState.character.level)!")
                SoundManager.play(.levelUp)
            }
            
            // Narrate the aftermath
            Task {
                await sendCommand("[SYSTEM: The player just defeated \(combat.enemy.name) in combat. Narrate the aftermath and present the next situation.]")
            }
        }
        
        gameState.activeCombat = nil
    }
    
    // MARK: - Character Management
    
    func reviveCharacter() {
        gameState.character.currentHP = gameState.character.maxHP / 2
        gameState.character.currentMP = gameState.character.maxMP / 4
        gameState.character.statusEffects.removeAll()
        gameState.activeCombat = nil
        gameState.character.timesKnockedOut += 1
        
        let goldLoss = min(gameState.character.currency.gold, gameState.character.currency.gold / 4 + 5)
        if goldLoss > 0 {
            _ = gameState.character.spendCurrency(goldLoss, type: .gold, reason: "Lost on death")
        }
        
        addMessage("You awaken, battered but alive. Half your vitality has returned.\(goldLoss > 0 ? " You lost \(goldLoss) gold." : "")", type: .system)
        gameState.journal.append(JournalEntry(text: "Revived after falling in combat", type: .death))
        
        Task {
            await sendCommand("[SYSTEM: The player was knocked unconscious but has been revived with half HP. They lost \(goldLoss) gold. Narrate them regaining consciousness. Apply consequences — moved to a new location, etc.]")
        }
    }
    
    // MARK: - Messages
    
    func addSystemMessage(_ text: String) {
        let msg = Message(role: "assistant", content: text, type: .system)
        gameState.conversationHistory.append(msg)
    }
    
    func addMessage(_ text: String, type: MessageType) {
        let msg = Message(role: "assistant", content: text, type: type)
        gameState.conversationHistory.append(msg)
    }
    
    // MARK: - JSON Stripping (Real-time for streaming + final)
    
    /// Strips JSON from streaming text in real-time — handles partial blocks
    private func stripJSONFromStreaming(_ text: String) -> String {
        var result = text
        
        // Strip complete ```json ... ``` blocks
        if let range = result.range(of: #"```json[\s\S]*?```"#, options: .regularExpression) {
            result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        // Strip partial ```json ... (no closing yet — still streaming)
        if let range = result.range(of: #"```json[\s\S]*$"#, options: .regularExpression) {
            result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        // Strip complete ``` ... ``` blocks that look like JSON
        if let range = result.range(of: #"```[\s\S]*?```"#, options: .regularExpression) {
            let blockContent = String(result[range])
            if blockContent.contains("{") {
                result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        
        // Strip partial ``` { ... (no closing — still streaming)
        if let range = result.range(of: #"```\s*\{[\s\S]*$"#, options: .regularExpression) {
            result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        // Strip bare JSON at end: look for a { that starts a JSON-like block at the end
        // Only strip if there's narrative text before it
        if let lastOpenBrace = result.lastIndex(of: "{") {
            let beforeBrace = result[result.startIndex..<lastOpenBrace].trimmingCharacters(in: .whitespacesAndNewlines)
            let afterBrace = String(result[lastOpenBrace...])
            // Heuristic: if the block after { contains JSON-like keys, strip it
            let jsonIndicators = ["\"hp", "\"mp", "\"xp", "\"gold", "\"location", "\"quest", "\"combat", "\"message_type", "\"action_quality", "\"player_damage", "\"enemy_hp", "\"fled", "\"items", "\"status_effects", "\"spell_used", "\"item_used", "\"enemy_defeated", "\"player_defeated", "\"journal", "\"suggested_actions", "\"mood", "\"npc_update", "\"faction_update", "\"key_decision", "\"schedule_consequence", "\"lore_add", "\"tension_"]
            let looksLikeJSON = jsonIndicators.contains(where: { afterBrace.contains($0) })
            if looksLikeJSON && !beforeBrace.isEmpty {
                result = beforeBrace
            }
        }
        
        // Strip ALL section labels / dividers (e.g. "━━━ INTRO ━━━", "--- JSON BLOCK ---", etc.)
        // These are internal prompt artifacts that should never reach the player
        result = result.replacingOccurrences(of: #"[━─—-]{2,}\s*[A-Z][A-Z\s/]*[━─—-]{2,}"#, with: "", options: .regularExpression)
        result = result.replacingOccurrences(of: #"---\s*[A-Z][A-Z\s/]*---"#, with: "", options: .regularExpression)
        
        // Clean up any trailing whitespace / dividers left behind
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        if result.hasSuffix("━━━") || result.hasSuffix("---") || result.hasSuffix("——") {
            if let range = result.range(of: #"[━─—-]{3,}[^\n]*$"#, options: .regularExpression) {
                result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        
        return result
    }
    
    private func stripJSON(from text: String) -> String {
        var result = text
        
        if let range = result.range(of: #"```json[\s\S]*?```"#, options: .regularExpression) {
            result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        if let range = result.range(of: #"```[\s\S]*?```"#, options: .regularExpression) {
            let blockContent = String(result[range])
            if blockContent.contains("{") && blockContent.contains("}") {
                result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        
        // Try bare JSON at end
        if let lastBrace = result.lastIndex(of: "}"),
           let jsonStart = findMatchingOpenBrace(in: result, closingAt: lastBrace) {
            let jsonStr = String(result[jsonStart...lastBrace])
            let beforeJson = result[result.startIndex..<jsonStart].trimmingCharacters(in: .whitespacesAndNewlines)
            if !beforeJson.isEmpty && jsonStr.count < result.count * 3 / 4 {
                result = beforeJson
            }
        }
        
        // Strip section labels / dividers (e.g. "━━━ INTRO ━━━", "--- JSON BLOCK ---")
        result = result.replacingOccurrences(of: #"[━─—-]{2,}\s*[A-Z][A-Z\s/]*[━─—-]{2,}"#, with: "", options: .regularExpression)
        result = result.replacingOccurrences(of: #"---\s*[A-Z][A-Z\s/]*---"#, with: "", options: .regularExpression)
        
        // Clean up trailing dividers
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = result.range(of: #"[━─—-]{3,}[^\n]*$"#, options: .regularExpression) {
            result = result.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func findMatchingOpenBrace(in text: String, closingAt: String.Index) -> String.Index? {
        var depth = 0
        var index = closingAt
        while index >= text.startIndex {
            if text[index] == "}" { depth += 1 }
            else if text[index] == "{" {
                depth -= 1
                if depth == 0 { return index }
            }
            if index == text.startIndex { break }
            index = text.index(before: index)
        }
        return nil
    }
    
    private func extractMessageType(from response: String) -> MessageType {
        guard let json = extractJSON(from: response) else { return .narration }
        if let typeStr = json["message_type"] as? String {
            switch typeStr.lowercased() {
            case "combat": return .combat
            case "dialogue": return .dialogue
            case "discovery": return .discovery
            case "system": return .system
            default: return .narration
            }
        }
        return .narration
    }
    
    private func extractJSON(from response: String) -> [String: Any]? {
        if let json = tryExtractFencedJSON(response) { return json }
        if let json = tryExtractFencedJSONNoLabel(response) { return json }
        if let json = tryExtractBareJSON(response) { return json }
        if let json = tryExtractBrokenJSON(response) { return json }
        return nil
    }
    
    private func tryExtractFencedJSON(_ text: String) -> [String: Any]? {
        guard let range = text.range(of: #"```json\s*([\s\S]*?)\s*```"#, options: .regularExpression) else { return nil }
        let jsonText = String(text[range])
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return parseJSONString(jsonText)
    }
    
    private func tryExtractFencedJSONNoLabel(_ text: String) -> [String: Any]? {
        guard let range = text.range(of: #"```\s*(\{[\s\S]*?\})\s*```"#, options: .regularExpression) else { return nil }
        let jsonText = String(text[range])
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return parseJSONString(jsonText)
    }
    
    private func tryExtractBareJSON(_ text: String) -> [String: Any]? {
        if let lastBrace = text.lastIndex(of: "}"),
           let startBrace = findMatchingOpenBrace(in: text, closingAt: lastBrace) {
            let jsonText = String(text[startBrace...lastBrace])
            return parseJSONString(jsonText)
        }
        return nil
    }
    
    private func tryExtractBrokenJSON(_ text: String) -> [String: Any]? {
        guard let firstBrace = text.lastIndex(of: "{") else { return nil }
        var jsonText = String(text[firstBrace...])
        jsonText = jsonText.replacingOccurrences(of: #",\s*\}"#, with: "}", options: .regularExpression)
        let openCount = jsonText.filter { $0 == "{" }.count
        let closeCount = jsonText.filter { $0 == "}" }.count
        if openCount > closeCount {
            jsonText += String(repeating: "}", count: openCount - closeCount)
        }
        return parseJSONString(jsonText)
    }
    
    private func parseJSONString(_ text: String) -> [String: Any]? {
        guard let data = text.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }
    
    private func parseResponseForStatChanges(_ response: String, actionQuality: String) {
        guard let json = extractJSON(from: response) else {
            applyActionQualityConsequences(actionQuality)
            return
        }
        
        let aiQuality = json["action_quality"] as? String ?? actionQuality
        applyActionQualityConsequences(aiQuality)
        
        if let hpChange = json["hp_change"] as? Int, hpChange != 0 {
            gameState.character.currentHP = max(0, min(gameState.character.maxHP, gameState.character.currentHP + hpChange))
            if hpChange < 0 { SoundManager.play(.damage) }
            else { SoundManager.play(.heal) }
        }
        if let mpChange = json["mp_change"] as? Int, mpChange != 0 {
            gameState.character.currentMP = max(0, min(gameState.character.maxMP, gameState.character.currentMP + mpChange))
        }
        
        if let xpGain = json["xp_gained"] as? Int, xpGain > 0 {
            let leveledUp = gameState.character.gainXP(xpGain)
            if leveledUp {
                addMessage("🎉 Level Up! Now Level \(gameState.character.level)! +2 skill points available.", type: .levelUp)
                showNotification("🎉 Level \(gameState.character.level)!")
                SoundManager.play(.levelUp)
            }
        }
        
        if let goldChange = json["gold_change"] as? Int {
            if goldChange > 0 {
                gameState.character.addCurrency(goldChange, type: .gold, reason: "Adventure")
                SoundManager.play(.gold)
            } else if goldChange < 0 {
                _ = gameState.character.spendCurrency(abs(goldChange), type: .gold, reason: "Spent")
            }
        }
        if let gemsChange = json["gems_change"] as? Int {
            if gemsChange > 0 { gameState.character.addCurrency(gemsChange, type: .gems, reason: "Adventure") }
            else if gemsChange < 0 { _ = gameState.character.spendCurrency(abs(gemsChange), type: .gems, reason: "Spent") }
        }
        
        if let itemsAdded = json["items_added"] as? [[String: Any]] {
            for itemData in itemsAdded {
                if let item = parseItem(from: itemData) {
                    gameState.character.addItem(item)
                    showNotification("📦 Found: \(item.name)")
                    SoundManager.play(.itemPickup)
                }
            }
        }
        if let itemsRemoved = json["items_removed"] as? [String] {
            for name in itemsRemoved {
                gameState.character.removeItem(named: name)
                if gameState.character.equippedWeapon?.name == name { gameState.character.equippedWeapon = nil }
                if gameState.character.equippedArmor?.name == name { gameState.character.equippedArmor = nil }
                if gameState.character.equippedAccessory?.name == name { gameState.character.equippedAccessory = nil }
            }
        }
        if let itemsUsed = json["items_used"] as? [String] {
            for name in itemsUsed {
                _ = gameState.character.useItem(named: name)
            }
        }
        
        if let locData = json["location"] as? [String: Any],
           let locName = locData["name"] as? String, !locName.isEmpty {
            let typeStr = locData["type"] as? String ?? "area"
            let locType: LocationType
            switch typeStr {
            case "town": locType = .town
            case "dungeon": locType = .dungeon
            case "wilderness": locType = .wilderness
            case "building": locType = .building
            case "special": locType = .special
            default: locType = .area
            }
            
            if let idx = gameState.discoveredLocations.firstIndex(where: { $0.isCurrent }) {
                gameState.discoveredLocations[idx].isCurrent = false
            }
            
            let newLoc = GameLocation(name: locName, type: locType)
            gameState.currentLocation = newLoc
            
            if !gameState.discoveredLocations.contains(where: { $0.name == locName }) {
                gameState.discoveredLocations.append(newLoc)
                gameState.journal.append(JournalEntry(text: "Discovered: \(locName)", type: .discovery))
                showNotification("📍 \(locName)")
            }
        }
        
        if let questData = json["quest_add"] as? [String: Any],
           let title = questData["title"] as? String, !title.isEmpty {
            let desc = questData["description"] as? String ?? ""
            let objectives = questData["objectives"] as? [String] ?? []
            let xpReward = questData["xp_reward"] as? Int ?? 50
            let goldReward = questData["gold_reward"] as? Int ?? 25
            
            let quest = Quest(title: title, description: desc, objectives: objectives, xpReward: xpReward, goldReward: goldReward)
            gameState.quests.append(quest)
            gameState.journal.append(JournalEntry(text: "New quest: \(title)", type: .quest))
            showNotification("📋 New Quest: \(title)")
            SoundManager.play(.questNew)
        }
        
        if let questComplete = json["quest_complete"] as? String, !questComplete.isEmpty {
            if let idx = gameState.quests.firstIndex(where: { $0.title == questComplete && $0.status == .active }) {
                gameState.quests[idx].status = .completed
                gameState.quests[idx].completedAt = Date()
                let quest = gameState.quests[idx]
                
                let leveledUp = gameState.character.gainXP(quest.xpReward)
                gameState.character.addCurrency(quest.goldReward, type: .gold, reason: "Quest: \(quest.title)")
                
                gameState.journal.append(JournalEntry(text: "Completed quest: \(quest.title)", type: .quest))
                showNotification("✅ Quest Complete: \(quest.title)")
                SoundManager.play(.questComplete)
                
                if leveledUp {
                    addMessage("🎉 Level Up! Now Level \(gameState.character.level)!", type: .levelUp)
                    SoundManager.play(.levelUp)
                }
            }
        }
        
        if let questFail = json["quest_fail"] as? String, !questFail.isEmpty {
            if let idx = gameState.quests.firstIndex(where: { $0.title == questFail && $0.status == .active }) {
                gameState.quests[idx].status = .failed
                gameState.journal.append(JournalEntry(text: "Failed quest: \(questFail)", type: .quest))
                showNotification("❌ Quest Failed: \(questFail)")
            }
        }
        
        if let journalText = json["journal_entry"] as? String, !journalText.isEmpty {
            gameState.journal.append(JournalEntry(text: journalText, type: .note))
        }
        
        if let combatData = json["combat_start"] as? [String: Any] {
            if let enemy = GameEngine.parseEnemyFromJSON(combatData, playerLevel: gameState.character.level) {
                startCombat(enemy: enemy)
            }
        }
        
        if let effects = json["status_effects_add"] as? [[String: Any]] {
            for effectData in effects {
                if let typeStr = effectData["type"] as? String,
                   let turns = effectData["turns"] as? Int,
                   let power = effectData["power"] as? Int {
                    if let effectType = parseEffectType(typeStr) {
                        gameState.character.addStatusEffect(StatusEffect(type: effectType, turnsRemaining: turns, power: power))
                    }
                }
            }
        }
        
        if gameState.character.isDead && gameState.activeCombat == nil {
            SoundManager.play(.death)
            gameState.journal.append(JournalEntry(text: "Fell in the adventure", type: .death))
        }
        
        // ═══ World State Updates (new systems) ═══
        parseWorldStateUpdates(json)
    }
    
    // MARK: - World State Parsing (NPCs, Factions, Consequences, Lore, Mood, Suggested Actions)
    
    private func parseWorldStateUpdates(_ json: [String: Any]) {
        // Suggested actions
        if let actions = json["suggested_actions"] as? [String], !actions.isEmpty {
            gameState.suggestedActions = actions
        } else {
            gameState.suggestedActions = []
        }
        
        // Mood
        if let moodStr = json["mood"] as? String {
            if let mood = SceneMood(rawValue: moodStr) {
                gameState.world.narrativeState.currentMood = mood
            }
        }
        
        // NPC update
        if let npcData = json["npc_update"] as? [String: Any],
           let name = npcData["name"] as? String, !name.isEmpty {
            var npc = gameState.world.npc(named: name) ?? NPC(
                name: name, title: "", personality: "", disposition: 0, trust: 0,
                knowledge: [], lastSeen: "", relationshipHistory: [], isAlive: true,
                faction: nil, currentGoal: ""
            )
            if let title = npcData["title"] as? String, !title.isEmpty { npc.title = title }
            if let personality = npcData["personality"] as? String, !personality.isEmpty { npc.personality = personality }
            if let disp = npcData["disposition"] as? Int { npc.disposition = max(-100, min(100, disp)) }
            if let trust = npcData["trust"] as? Int { npc.trust = max(-50, min(50, trust)) }
            if let knowledge = npcData["knowledge"] as? [String] { npc.knowledge.append(contentsOf: knowledge) }
            if let loc = npcData["location"] as? String, !loc.isEmpty { npc.lastSeen = loc }
            if let faction = npcData["faction"] as? String, !faction.isEmpty { npc.faction = faction }
            if let goal = npcData["goal"] as? String, !goal.isEmpty { npc.currentGoal = goal }
            if let historyAdd = npcData["history_add"] as? String, !historyAdd.isEmpty {
                npc.relationshipHistory.append(historyAdd)
                if npc.relationshipHistory.count > 10 { npc.relationshipHistory.removeFirst() }
            }
            if let alive = npcData["is_alive"] as? Bool { npc.isAlive = alive }
            gameState.world.addOrUpdateNPC(npc)
            gameState.world.narrativeState.recordNPCInteraction()
        }
        
        // Faction update
        if let factionData = json["faction_update"] as? [String: Any],
           let name = factionData["name"] as? String, !name.isEmpty {
            var faction = gameState.world.faction(named: name) ?? Faction(
                name: name, description: "", fame: 0, infamy: 0,
                leaderNPC: nil, alliedFactions: [], rivalFactions: []
            )
            if let fameChange = factionData["fame_change"] as? Int {
                faction.fame = max(0, min(100, faction.fame + fameChange))
            }
            if let infamyChange = factionData["infamy_change"] as? Int {
                faction.infamy = max(0, min(100, faction.infamy + infamyChange))
            }
            gameState.world.addOrUpdateFaction(faction)
        }
        
        // Key decision
        if let decision = json["key_decision"] as? String, !decision.isEmpty {
            let kd = KeyDecision(turn: gameState.world.narrativeState.currentTurn, description: decision)
            gameState.world.keyDecisions.append(kd)
            gameState.world.narrativeState.majorChoicesMade.append(decision)
            gameState.journal.append(JournalEntry(text: "Decision: \(decision)", type: .note))
        }
        
        // Schedule consequence
        if let consData = json["schedule_consequence"] as? [String: Any],
           let desc = consData["description"] as? String, !desc.isEmpty {
            let delay = consData["delay"] as? Int ?? 5
            let injection = consData["prompt_injection"] as? String ?? desc
            let origin = consData["origin_choice"] as? String ?? "Unknown"
            let catStr = consData["category"] as? String ?? "rumor"
            let category = ConsequenceCategory(rawValue: catStr) ?? .rumor
            gameState.world.scheduleConsequence(
                inTurns: delay, description: desc,
                promptInjection: injection, originChoice: origin, category: category
            )
        }
        
        // Lore entry
        if let loreData = json["lore_add"] as? [String: Any],
           let title = loreData["title"] as? String, !title.isEmpty {
            let keywords = loreData["keywords"] as? [String] ?? [title.lowercased()]
            let content = loreData["content"] as? String ?? ""
            let priority = loreData["priority"] as? Int ?? 5
            let entry = LoreEntry(title: title, keywords: keywords, content: content, isActive: true, priority: priority)
            gameState.world.loreEntries.append(entry)
        }
        
        // Tension management
        if let tensionAdd = json["tension_add"] as? String, !tensionAdd.isEmpty {
            gameState.world.narrativeState.activeTensions.append(tensionAdd)
        }
        if let tensionResolve = json["tension_resolve"] as? String, !tensionResolve.isEmpty {
            gameState.world.narrativeState.activeTensions.removeAll { $0.lowercased().contains(tensionResolve.lowercased()) }
        }
        
        // Track message type for narrative director
        if let msgType = json["message_type"] as? String {
            switch msgType {
            case "combat": gameState.world.narrativeState.recordCombat()
            case "discovery": gameState.world.narrativeState.recordDiscovery()
            case "dialogue": gameState.world.narrativeState.recordNPCInteraction()
            default: break
            }
        }
    }
    
    private func applyActionQualityConsequences(_ quality: String) {
        switch quality {
        case "thoughtful":
            showNotification("✨ Well played!")
        case "vague":
            showNotification("⚠️ Be more specific!")
        case "reckless":
            showNotification("💥 Reckless!")
        case "nonsense":
            showNotification("❌ Think before you act!")
        default:
            break
        }
    }
    
    private func parseItem(from data: [String: Any]) -> InventoryItem? {
        guard let name = data["name"] as? String, !name.isEmpty else { return nil }
        let typeStr = (data["type"] as? String ?? "quest").lowercased()
        let itemType: ItemType
        switch typeStr {
        case "weapon": itemType = .weapon
        case "armor": itemType = .armor
        case "consumable": itemType = .consumable
        case "accessory": itemType = .accessory
        default: itemType = .quest
        }
        let qty = data["quantity"] as? Int ?? 1
        let desc = data["description"] as? String ?? ""
        var stats: ItemStats? = nil
        let damage = data["damage"] as? Int ?? 0
        let defense = data["defense"] as? Int ?? 0
        if damage > 0 || defense > 0 {
            stats = ItemStats(
                damage: damage > 0 ? damage : nil,
                defense: defense > 0 ? defense : nil,
                bonuses: nil
            )
        }
        return InventoryItem(name: name, type: itemType, description: desc, quantity: qty, stats: stats)
    }
    
    // MARK: - Context Windowing / Summarization
    
    private func summarizeOldMessages() async {
        let historyCount = gameState.conversationHistory.count
        let messagesToSummarize = Array(gameState.conversationHistory.prefix(historyCount - PromptBuilder.maxRecentMessages))
        
        if messagesToSummarize.isEmpty { return }
        
        let summaryPrompt = PromptBuilder.buildSummaryPrompt(messages: messagesToSummarize)
        
        do {
            var summary = ""
            
            if let claude = claudeService, !apiKey.isEmpty {
                try await claude.sendMessageStreaming(
                    history: [],
                    userInput: summaryPrompt,
                    systemPrompt: "You are a concise story summarizer. Respond with only the summary in 3-4 sentences.",
                    maxTokens: 256,
                    onChunk: { chunk in summary += chunk },
                    onComplete: {}
                )
            }
            
            if !summary.isEmpty {
                if gameState.storySummary.isEmpty {
                    gameState.storySummary = summary
                } else {
                    gameState.storySummary += "\n" + summary
                }
                gameState.totalMessagesSummarized = historyCount - PromptBuilder.maxRecentMessages
            }
        } catch {
            print("Summary failed: \(error)")
        }
    }
    
    // MARK: - Save/Load
    
    func saveToSlot(_ slot: Int) {
        _ = SaveManager.shared.save(gameState: gameState, slot: slot)
    }
    
    func loadFromSlot(_ slot: Int) {
        if let loaded = SaveManager.shared.load(slot: slot) {
            gameState = loaded
            gameStarted = true
            showNotification("📁 Game loaded")
        } else {
            showNotification("❌ No save found")
        }
    }
    
    func quickSave() {
        guard gameStarted else { return }
        saveToSlot(0)
        showNotification("💾 Quick Save")
    }
    
    func quickLoad() {
        loadFromSlot(0)
    }
    
    func getSaveSlotInfo(_ slot: Int) -> SaveMetadata? {
        return SaveManager.shared.getSlotInfo(slot: slot)
    }
    
    func deleteSaveSlot(_ slot: Int) {
        SaveManager.shared.deleteSlot(slot: slot)
    }
    
    // MARK: - Starting Items
    
    private func generateStartingItems(for genre: String) {
        var weapon: InventoryItem?
        var armor: InventoryItem?
        var items: [InventoryItem] = []
        var gold = 50
        
        switch genre.lowercased() {
        case "fantasy":
            weapon = InventoryItem(name: "Iron Sword", type: .weapon, description: "A reliable blade", stats: ItemStats(damage: 15, defense: nil, bonuses: nil))
            armor = InventoryItem(name: "Leather Armor", type: .armor, description: "Supple leather", stats: ItemStats(damage: nil, defense: 10, bonuses: nil))
            items = [
                InventoryItem(name: "Health Potion", type: .consumable, description: "Restores 30 HP", quantity: 3),
                InventoryItem(name: "Mana Potion", type: .consumable, description: "Restores 25 MP", quantity: 2),
                InventoryItem(name: "Torch", type: .quest, description: "Lights the darkness", quantity: 2)
            ]
        case "sci-fi":
            weapon = InventoryItem(name: "Plasma Pistol", type: .weapon, description: "Energy sidearm", stats: ItemStats(damage: 20, defense: nil, bonuses: nil))
            armor = InventoryItem(name: "Combat Suit", type: .armor, description: "Tactical armor", stats: ItemStats(damage: nil, defense: 15, bonuses: nil))
            items = [
                InventoryItem(name: "Med-Kit", type: .consumable, description: "Restores 40 HP", quantity: 2),
                InventoryItem(name: "Energy Cell", type: .consumable, description: "Restores 25 MP", quantity: 3)
            ]
            gold = 100
        case "horror":
            weapon = InventoryItem(name: "Rusty Knife", type: .weapon, description: "Better than nothing", stats: ItemStats(damage: 8, defense: nil, bonuses: nil))
            armor = InventoryItem(name: "Worn Jacket", type: .armor, description: "Minimal protection", stats: ItemStats(damage: nil, defense: 5, bonuses: nil))
            items = [
                InventoryItem(name: "Bandages", type: .consumable, description: "Restores 20 HP", quantity: 3),
                InventoryItem(name: "Flashlight", type: .quest, description: "Battery-powered")
            ]
            gold = 20
        case "cyberpunk":
            weapon = InventoryItem(name: "Smart Pistol", type: .weapon, description: "Neural-linked", stats: ItemStats(damage: 18, defense: nil, bonuses: ["DEX": 2]))
            armor = InventoryItem(name: "Neural Jacket", type: .armor, description: "Cyberware ports", stats: ItemStats(damage: nil, defense: 12, bonuses: ["INT": 2]))
            items = [InventoryItem(name: "Stim Pack", type: .consumable, description: "Restores 40 HP", quantity: 3)]
            gold = 500
        case "post-apocalyptic":
            weapon = InventoryItem(name: "Pipe Rifle", type: .weapon, description: "Makeshift firearm", stats: ItemStats(damage: 16, defense: nil, bonuses: nil))
            armor = InventoryItem(name: "Scrap Armor", type: .armor, description: "Salvaged protection", stats: ItemStats(damage: nil, defense: 14, bonuses: nil))
            items = [
                InventoryItem(name: "Canned Food", type: .consumable, description: "Restores 20 HP", quantity: 4),
                InventoryItem(name: "Purified Water", type: .consumable, description: "Restores 15 MP", quantity: 3)
            ]
            gold = 30
        case "western":
            weapon = InventoryItem(name: "Revolver", type: .weapon, description: "Six-shooter", stats: ItemStats(damage: 17, defense: nil, bonuses: nil))
            armor = InventoryItem(name: "Duster Coat", type: .armor, description: "Long coat", stats: ItemStats(damage: nil, defense: 8, bonuses: nil))
            items = [
                InventoryItem(name: "Whiskey", type: .consumable, description: "Restores 25 HP", quantity: 2),
                InventoryItem(name: "Bullets", type: .consumable, description: "Ammunition", quantity: 30)
            ]
            gold = 40
        case "mystery":
            weapon = InventoryItem(name: "Detective Revolver", type: .weapon, description: "Concealed firearm", stats: ItemStats(damage: 12, defense: nil, bonuses: nil))
            armor = InventoryItem(name: "Trench Coat", type: .armor, description: "Classic detective", stats: ItemStats(damage: nil, defense: 6, bonuses: nil))
            items = [
                InventoryItem(name: "Magnifying Glass", type: .quest, description: "Examine clues"),
                InventoryItem(name: "Notebook", type: .quest, description: "Case notes")
            ]
            gold = 75
        default:
            weapon = InventoryItem(name: "Simple Weapon", type: .weapon, description: "Basic weapon", stats: ItemStats(damage: 12, defense: nil, bonuses: nil))
            armor = InventoryItem(name: "Basic Armor", type: .armor, description: "Simple gear", stats: ItemStats(damage: nil, defense: 8, bonuses: nil))
            items = [InventoryItem(name: "Health Potion", type: .consumable, description: "Restores 30 HP", quantity: 3)]
        }
        
        if let w = weapon { gameState.character.equippedWeapon = w }
        if let a = armor { gameState.character.equippedArmor = a }
        gameState.character.inventory = items
        gameState.character.addCurrency(gold, type: .gold, reason: "Starting gold")
    }
    
    // MARK: - Misc
    
    func startNewGame() {
        streamingTask?.cancel()
        streamDrainTask?.cancel()
        streamDrainTask = nil
        gameState = GameState()
        gameStarted = false
        currentStreamingText = ""
        streamBuffer = ""
        fullRawResponse = ""
        streamSourceComplete = false
        isStreaming = false
        isLoading = false
        errorMessage = nil
    }
    
    func showNotification(_ message: String) {
        notificationTask?.cancel()
        saveNotificationMessage = message
        showingSaveNotification = true
        notificationTask = Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            if !Task.isCancelled {
                showingSaveNotification = false
            }
        }
    }
    
    func saveAPIKey() {
        UserDefaults.standard.set(apiKey, forKey: "claudeAPIKey")
        claudeService = ClaudeService(apiKey: apiKey)
    }
    
    func loadSettings() {
        difficulty = UserDefaults.standard.string(forKey: "difficulty") ?? "Normal"
        narrativeDetail = UserDefaults.standard.string(forKey: "narrativeDetail") ?? "Balanced"
        storyTone = UserDefaults.standard.string(forKey: "storyTone") ?? "Balanced"
        hintLevel = UserDefaults.standard.string(forKey: "hintLevel") ?? "Subtle"
        contentRating = UserDefaults.standard.string(forKey: "contentRating") ?? "Teen"
        let saved = UserDefaults.standard.integer(forKey: "responseLength")
        responseLength = saved == 0 ? 1024 : saved
    }
    
    func saveSettings() {
        UserDefaults.standard.set(difficulty, forKey: "difficulty")
        UserDefaults.standard.set(narrativeDetail, forKey: "narrativeDetail")
        UserDefaults.standard.set(storyTone, forKey: "storyTone")
        UserDefaults.standard.set(hintLevel, forKey: "hintLevel")
        UserDefaults.standard.set(contentRating, forKey: "contentRating")
        UserDefaults.standard.set(responseLength, forKey: "responseLength")
    }
    
    func exportStory() {
        var text = "=== RPtext Adventure Export ===\n"
        text += "Character: \(gameState.character.name), Lv\(gameState.character.level) \(gameState.character.className)\n"
        text += "Started: \(gameState.startedAt.formatted())\n\n"
        for msg in gameState.conversationHistory {
            if msg.role == "user" { text += "> \(msg.content)\n\n" }
            else { text += "\(msg.content)\n\n" }
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "RPtext_\(gameState.character.name)_\(Date().formatted(date: .numeric, time: .omitted)).txt"
        panel.allowedContentTypes = [.plainText]
        panel.begin { response in
            if response == .OK, let url = panel.url {
                try? text.write(to: url, atomically: true, encoding: .utf8)
            }
        }
    }
}

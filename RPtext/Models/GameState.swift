//
//  GameState.swift
//  RPtext
//
//  Complete game state — the canonical source of truth for the entire game.
//  Everything the AI needs to maintain consistency lives here.
//

import Foundation

struct GameState: Codable {
    var conversationHistory: [Message]
    var gameTitle: String
    var startedAt: Date
    var character: CharacterSheet
    
    // Setup context (persisted for save/load)
    var genre: String
    var settingDescription: String
    var characterDescription: String
    var additionalContext: String
    
    // World state — NPCs, factions, lore, consequences, narrative pacing
    var world: WorldState
    
    // Combat
    var activeCombat: CombatState?
    
    // Quests & Journal
    var quests: [Quest]
    var journal: [JournalEntry]
    
    // Location
    var currentLocation: GameLocation?
    var discoveredLocations: [GameLocation]
    
    // Summary of old messages (for context windowing)
    var storySummary: String
    var totalMessagesSummarized: Int
    
    // Suggested actions from AI (hybrid choice + free-text)
    var suggestedActions: [String]
    
    var activeQuests: [Quest] { quests.filter { $0.status == .active } }
    var completedQuests: [Quest] { quests.filter { $0.status == .completed } }
    
    init(gameTitle: String = "New Adventure") {
        self.conversationHistory = []
        self.gameTitle = gameTitle
        self.startedAt = Date()
        self.character = CharacterSheet()
        self.genre = "Fantasy"
        self.settingDescription = ""
        self.characterDescription = ""
        self.additionalContext = ""
        self.world = WorldState()
        self.activeCombat = nil
        self.quests = []
        self.journal = []
        self.currentLocation = nil
        self.discoveredLocations = []
        self.storySummary = ""
        self.totalMessagesSummarized = 0
        self.suggestedActions = []
    }
}

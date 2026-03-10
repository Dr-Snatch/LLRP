//
//  Quest.swift
//  RPtext
//
//  Quest and journal tracking system
//

import Foundation

enum QuestStatus: String, Codable {
    case active
    case completed
    case failed
    
    var icon: String {
        switch self {
        case .active: return "📋"
        case .completed: return "✅"
        case .failed: return "❌"
        }
    }
}

struct Quest: Identifiable, Codable {
    var id = UUID()
    var title: String
    var description: String
    var objectives: [String]
    var status: QuestStatus
    var addedAt: Date
    var completedAt: Date?
    var xpReward: Int
    var goldReward: Int
    
    init(title: String, description: String, objectives: [String] = [], xpReward: Int = 50, goldReward: Int = 25) {
        self.title = title
        self.description = description
        self.objectives = objectives
        self.status = .active
        self.addedAt = Date()
        self.xpReward = xpReward
        self.goldReward = goldReward
    }
}

struct JournalEntry: Identifiable, Codable {
    var id = UUID()
    let text: String
    let timestamp: Date
    let entryType: JournalEntryType
    
    init(text: String, type: JournalEntryType = .note) {
        self.text = text
        self.timestamp = Date()
        self.entryType = type
    }
}

enum JournalEntryType: String, Codable {
    case note
    case discovery
    case combat
    case quest
    case death
    
    var icon: String {
        switch self {
        case .note: return "📝"
        case .discovery: return "🔍"
        case .combat: return "⚔️"
        case .quest: return "📋"
        case .death: return "💀"
        }
    }
}

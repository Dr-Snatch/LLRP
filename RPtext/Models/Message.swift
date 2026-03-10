//
//  Message.swift
//  RPtext
//
//  Message model with type classification for visual styling
//

import Foundation

enum MessageType: String, Codable {
    case narration
    case combat
    case dialogue
    case system
    case discovery
    case death
    case levelUp
    case skillCheck
    
    var color: String {
        switch self {
        case .narration: return "primary"
        case .combat: return "red"
        case .dialogue: return "blue"
        case .system: return "yellow"
        case .discovery: return "green"
        case .death: return "red"
        case .levelUp: return "gold"
        case .skillCheck: return "purple"
        }
    }
    
    var icon: String {
        switch self {
        case .narration: return ""
        case .combat: return "⚔️"
        case .dialogue: return "💬"
        case .system: return "⚙️"
        case .discovery: return "🔍"
        case .death: return "💀"
        case .levelUp: return "🎉"
        case .skillCheck: return "🎲"
        }
    }
}

struct Message: Identifiable, Codable {
    let id: UUID
    let role: String
    let content: String
    let timestamp: Date
    var messageType: MessageType
    
    init(role: String, content: String, type: MessageType = .narration) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.timestamp = Date()
        self.messageType = type
    }
}

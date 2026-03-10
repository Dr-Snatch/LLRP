//
//  Location.swift
//  RPtext
//
//  Location and map tracking
//

import Foundation

struct GameLocation: Identifiable, Codable {
    var id = UUID()
    var name: String
    var description: String
    var type: LocationType
    var discoveredAt: Date
    var isCurrent: Bool
    
    init(name: String, description: String = "", type: LocationType = .area) {
        self.name = name
        self.description = description
        self.type = type
        self.discoveredAt = Date()
        self.isCurrent = true
    }
}

enum LocationType: String, Codable {
    case town
    case dungeon
    case wilderness
    case building
    case area
    case special
    
    var icon: String {
        switch self {
        case .town: return "🏘️"
        case .dungeon: return "🏚️"
        case .wilderness: return "🌲"
        case .building: return "🏛️"
        case .area: return "📍"
        case .special: return "⭐"
        }
    }
}

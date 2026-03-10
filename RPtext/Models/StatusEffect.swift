//
//  StatusEffect.swift
//  RPtext
//
//  Status effects (buffs/debuffs) system
//

import Foundation

enum StatusEffectType: String, Codable {
    case poison
    case burning
    case bleeding
    case stunned
    case shielded
    case strengthBuff
    case weakened
    case inspired
    case marked
    case entangled
    case sanctuary
    case boneArmor
    case enraged
    
    var icon: String {
        switch self {
        case .poison: return "🟢"
        case .burning: return "🔥"
        case .bleeding: return "🩸"
        case .stunned: return "💫"
        case .shielded: return "🛡️"
        case .strengthBuff: return "💪"
        case .weakened: return "📉"
        case .inspired: return "✨"
        case .marked: return "🎯"
        case .entangled: return "🌿"
        case .sanctuary: return "😇"
        case .boneArmor: return "🦴"
        case .enraged: return "😡"
        }
    }
    
    var isBuff: Bool {
        switch self {
        case .shielded, .strengthBuff, .inspired, .sanctuary, .boneArmor, .enraged:
            return true
        default:
            return false
        }
    }
    
    var displayName: String {
        switch self {
        case .poison: return "Poisoned"
        case .burning: return "Burning"
        case .bleeding: return "Bleeding"
        case .stunned: return "Stunned"
        case .shielded: return "Shielded"
        case .strengthBuff: return "Empowered"
        case .weakened: return "Weakened"
        case .inspired: return "Inspired"
        case .marked: return "Marked"
        case .entangled: return "Entangled"
        case .sanctuary: return "Sanctuary"
        case .boneArmor: return "Bone Armor"
        case .enraged: return "Enraged"
        }
    }
}

struct StatusEffect: Identifiable, Codable {
    var id = UUID()
    let type: StatusEffectType
    var turnsRemaining: Int
    let power: Int // damage per turn, defense boost, stat modifier, etc.
    
    var isExpired: Bool { turnsRemaining <= 0 }
    
    var description: String {
        "\(type.icon) \(type.displayName) (\(turnsRemaining)t)"
    }
    
    mutating func tick() {
        turnsRemaining -= 1
    }
    
    static func poison(turns: Int, damage: Int) -> StatusEffect {
        StatusEffect(type: .poison, turnsRemaining: turns, power: damage)
    }
    
    static func burning(turns: Int, damage: Int) -> StatusEffect {
        StatusEffect(type: .burning, turnsRemaining: turns, power: damage)
    }
    
    static func shield(turns: Int, absorption: Int) -> StatusEffect {
        StatusEffect(type: .shielded, turnsRemaining: turns, power: absorption)
    }
    
    static func inspired(turns: Int, bonus: Int) -> StatusEffect {
        StatusEffect(type: .inspired, turnsRemaining: turns, power: bonus)
    }
}

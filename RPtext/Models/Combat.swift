//
//  Combat.swift
//  RPtext
//
//  Text-driven combat system — players describe actions, AI resolves outcomes
//

import Foundation

struct Enemy: Identifiable, Codable {
    var id = UUID()
    var name: String
    var level: Int
    var currentHP: Int
    var maxHP: Int
    var attack: Int
    var defense: Int
    var speed: Int
    var xpReward: Int
    var goldReward: Int
    var abilities: [EnemyAbility]
    var statusEffects: [StatusEffect]
    var icon: String
    
    var isAlive: Bool { currentHP > 0 }
    var hpPercentage: Double { Double(currentHP) / Double(maxHP) }
    
    mutating func takeDamage(_ amount: Int) -> Int {
        let actual = max(1, amount)
        currentHP = max(0, currentHP - actual)
        return actual
    }
    
    /// Generate an enemy using precomputed stats from LevelDatabase
    static func generate(name: String, level: Int, type: EnemyType) -> Enemy {
        let db = LevelDatabase.shared
        let stats = db.enemyStats(level: level, type: type)
        let spd = Int(Double(type.baseSpeed + level) * (1.0 + Double(level) * 0.03))
        
        return Enemy(
            name: name, level: level,
            currentHP: stats.hp, maxHP: stats.hp,
            attack: stats.atk, defense: stats.def, speed: spd,
            xpReward: db.enemyXPReward(level: level, type: type),
            goldReward: db.enemyGoldReward(level: level, type: type),
            abilities: type.abilities,
            statusEffects: [],
            icon: type.icon
        )
    }
}

struct EnemyAbility: Codable {
    let name: String
    let damage: Int
    let description: String
    var currentCooldown: Int
    let maxCooldown: Int
}

enum EnemyType: String, Codable {
    case minion, standard, elite, boss
    
    var icon: String {
        switch self {
        case .minion: return "👹"
        case .standard: return "👿"
        case .elite: return "😈"
        case .boss: return "🐉"
        }
    }
    
    var baseHP: Int {
        switch self {
        case .minion: return 30
        case .standard: return 60
        case .elite: return 120
        case .boss: return 250
        }
    }
    
    var hpPerLevel: Int {
        switch self {
        case .minion: return 8
        case .standard: return 15
        case .elite: return 25
        case .boss: return 50
        }
    }
    
    var baseAttack: Int {
        switch self {
        case .minion: return 5
        case .standard: return 10
        case .elite: return 18
        case .boss: return 25
        }
    }
    
    var baseDefense: Int {
        switch self {
        case .minion: return 2
        case .standard: return 5
        case .elite: return 10
        case .boss: return 15
        }
    }
    
    var baseSpeed: Int {
        switch self {
        case .minion: return 5
        case .standard: return 8
        case .elite: return 12
        case .boss: return 10
        }
    }
    
    var abilities: [EnemyAbility] {
        switch self {
        case .minion:
            return []
        case .standard:
            return [
                EnemyAbility(name: "Heavy Strike", damage: 15, description: "A powerful blow", currentCooldown: 0, maxCooldown: 2)
            ]
        case .elite:
            return [
                EnemyAbility(name: "Crushing Blow", damage: 25, description: "Devastating attack", currentCooldown: 0, maxCooldown: 2),
                EnemyAbility(name: "War Cry", damage: 0, description: "Boosts attack power", currentCooldown: 0, maxCooldown: 3)
            ]
        case .boss:
            return [
                EnemyAbility(name: "Devastating Strike", damage: 40, description: "Massive damage", currentCooldown: 0, maxCooldown: 3),
                EnemyAbility(name: "Enrage", damage: 0, description: "Attack power doubled", currentCooldown: 0, maxCooldown: 4),
                EnemyAbility(name: "Ground Slam", damage: 20, description: "Area attack, chance to stun", currentCooldown: 0, maxCooldown: 2)
            ]
        }
    }
}

/// Tracks the state of an active text-based combat encounter
struct CombatState: Codable {
    var enemy: Enemy
    var turnNumber: Int
    var combatLog: [CombatLogEntry]
    var isComplete: Bool
    var playerWon: Bool
    var fled: Bool
    var waitingForPlayer: Bool // true = player's turn to type
    var lastPlayerAction: String? // what the player typed last
    
    init(enemy: Enemy) {
        self.enemy = enemy
        self.turnNumber = 1
        self.combatLog = []
        self.isComplete = false
        self.playerWon = false
        self.fled = false
        self.waitingForPlayer = true
        self.lastPlayerAction = nil
    }
    
    mutating func addLog(_ text: String, isPlayer: Bool = false, isSystem: Bool = false, damage: Int? = nil) {
        combatLog.append(CombatLogEntry(text: text, isPlayerAction: isPlayer, isSystemMessage: isSystem, damageDealt: damage))
    }
}

struct CombatLogEntry: Identifiable, Codable {
    var id = UUID()
    let text: String
    let isPlayerAction: Bool
    let isSystemMessage: Bool
    let damageDealt: Int?
}

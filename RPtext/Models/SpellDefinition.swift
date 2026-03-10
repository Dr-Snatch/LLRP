//
//  SpellDefinition.swift
//  RPtext
//
//  Spell database and definitions
//

import Foundation

enum SpellType: String, Codable, CaseIterable {
    case damage = "Damage"
    case heal = "Heal"
    case buff = "Buff"
    case debuff = "Debuff"
    case utility = "Utility"
    
    var icon: String {
        switch self {
        case .damage: return "🔥"
        case .heal: return "💚"
        case .buff: return "⬆️"
        case .debuff: return "⬇️"
        case .utility: return "🔮"
        }
    }
}

struct SpellDefinition: Identifiable, Codable {
    var id: String { name }
    let name: String
    let description: String
    let type: SpellType
    let mpCost: Int
    let power: Int
    let cooldown: Int // turns
    let requiredLevel: Int
    let scalingStat: String // which stat affects power
    
    var displayCost: String { "\(mpCost) MP" }
    
    func effectivePower(for character: CharacterSheet) -> Int {
        let statValue: Int
        switch scalingStat {
        case "intelligence": statValue = character.intelligence
        case "wisdom": statValue = character.wisdom
        case "charisma": statValue = character.charisma
        case "strength": statValue = character.strength
        case "dexterity": statValue = character.dexterity
        default: statValue = 10
        }
        let bonus = (statValue - 10) / 2
        return power + (bonus * 3)
    }
    
    static let allSpells: [String: SpellDefinition] = [
        // Damage spells
        "Fireball": SpellDefinition(name: "Fireball", description: "Explosive fire burst", type: .damage, mpCost: 15, power: 30, cooldown: 0, requiredLevel: 1, scalingStat: "intelligence"),
        "Ice Shard": SpellDefinition(name: "Ice Shard", description: "Piercing ice projectile", type: .damage, mpCost: 10, power: 20, cooldown: 0, requiredLevel: 1, scalingStat: "intelligence"),
        "Lightning Bolt": SpellDefinition(name: "Lightning Bolt", description: "Chain lightning strike", type: .damage, mpCost: 20, power: 35, cooldown: 1, requiredLevel: 3, scalingStat: "intelligence"),
        "Holy Fire": SpellDefinition(name: "Holy Fire", description: "Sacred flames sear the unholy", type: .damage, mpCost: 18, power: 28, cooldown: 0, requiredLevel: 2, scalingStat: "wisdom"),
        "Smite": SpellDefinition(name: "Smite", description: "Divine strike channels holy power through weapon", type: .damage, mpCost: 12, power: 25, cooldown: 0, requiredLevel: 1, scalingStat: "strength"),
        "Poison Blade": SpellDefinition(name: "Poison Blade", description: "Coat weapon in venom for extra damage", type: .damage, mpCost: 8, power: 15, cooldown: 0, requiredLevel: 1, scalingStat: "dexterity"),
        "Dissonant Whispers": SpellDefinition(name: "Dissonant Whispers", description: "Psychic scream that shatters focus", type: .damage, mpCost: 14, power: 22, cooldown: 0, requiredLevel: 2, scalingStat: "charisma"),
        "Drain Life": SpellDefinition(name: "Drain Life", description: "Steal life force from target, healing yourself", type: .damage, mpCost: 16, power: 20, cooldown: 1, requiredLevel: 1, scalingStat: "intelligence"),
        "Soul Rend": SpellDefinition(name: "Soul Rend", description: "Tear at the target's soul", type: .damage, mpCost: 25, power: 45, cooldown: 2, requiredLevel: 5, scalingStat: "intelligence"),
        "Battle Cry": SpellDefinition(name: "Battle Cry", description: "Empowered strike fueled by rage", type: .damage, mpCost: 8, power: 20, cooldown: 0, requiredLevel: 1, scalingStat: "strength"),
        
        // Heal spells
        "Heal": SpellDefinition(name: "Heal", description: "Restore health with divine energy", type: .heal, mpCost: 12, power: 35, cooldown: 0, requiredLevel: 1, scalingStat: "wisdom"),
        "Lay on Hands": SpellDefinition(name: "Lay on Hands", description: "Powerful touch healing", type: .heal, mpCost: 20, power: 50, cooldown: 2, requiredLevel: 1, scalingStat: "charisma"),
        "Raise Dead": SpellDefinition(name: "Raise Dead", description: "Revive from the brink with dark magic", type: .heal, mpCost: 30, power: 60, cooldown: 5, requiredLevel: 4, scalingStat: "intelligence"),
        
        // Buff spells
        "Arcane Shield": SpellDefinition(name: "Arcane Shield", description: "Magical barrier absorbs damage", type: .buff, mpCost: 10, power: 20, cooldown: 2, requiredLevel: 1, scalingStat: "intelligence"),
        "Divine Shield": SpellDefinition(name: "Divine Shield", description: "Holy barrier protects from harm", type: .buff, mpCost: 15, power: 30, cooldown: 3, requiredLevel: 2, scalingStat: "wisdom"),
        "Bless": SpellDefinition(name: "Bless", description: "Divine blessing increases all stats temporarily", type: .buff, mpCost: 10, power: 3, cooldown: 3, requiredLevel: 1, scalingStat: "wisdom"),
        "Inspire": SpellDefinition(name: "Inspire", description: "Boost morale and combat effectiveness", type: .buff, mpCost: 8, power: 4, cooldown: 2, requiredLevel: 1, scalingStat: "charisma"),
        "Bone Armor": SpellDefinition(name: "Bone Armor", description: "Shield of bone fragments absorbs damage", type: .buff, mpCost: 12, power: 25, cooldown: 2, requiredLevel: 1, scalingStat: "intelligence"),
        "Sanctuary": SpellDefinition(name: "Sanctuary", description: "Cannot be targeted for a short time", type: .buff, mpCost: 18, power: 0, cooldown: 5, requiredLevel: 3, scalingStat: "wisdom"),
        
        // Debuff spells
        "Charm": SpellDefinition(name: "Charm", description: "Entrance target, reducing their combat ability", type: .debuff, mpCost: 12, power: 3, cooldown: 3, requiredLevel: 1, scalingStat: "charisma"),
        "Hunter's Mark": SpellDefinition(name: "Hunter's Mark", description: "Mark target, increasing all damage against them", type: .debuff, mpCost: 8, power: 5, cooldown: 2, requiredLevel: 1, scalingStat: "wisdom"),
        "Entangling Vines": SpellDefinition(name: "Entangling Vines", description: "Roots hold target in place", type: .debuff, mpCost: 10, power: 0, cooldown: 2, requiredLevel: 1, scalingStat: "wisdom"),
        
        // Utility
        "Shadow Step": SpellDefinition(name: "Shadow Step", description: "Teleport behind target for guaranteed critical", type: .utility, mpCost: 15, power: 40, cooldown: 3, requiredLevel: 1, scalingStat: "dexterity"),
    ]
    
    static func spell(named name: String) -> SpellDefinition? {
        return allSpells[name]
    }
}

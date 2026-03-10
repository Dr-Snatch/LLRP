//
//  GameEngine.swift
//  RPtext
//
//  Client-side game mechanics: action quality, skill checks, enemy parsing
//

import Foundation

class GameEngine {
    
    // MARK: - Action Quality Assessment
    
    static func assessActionQuality(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let wordCount = trimmed.split(separator: " ").count
        
        // Nonsense detection
        let nonsensePatterns = ["asdf", "qwer", "test", "aaa", "bbb", "lol", "haha", "bruh", "lmao", "xd"]
        if nonsensePatterns.contains(where: { trimmed.contains($0) }) && wordCount < 4 { return "nonsense" }
        if wordCount == 1 && !["attack", "defend", "run", "flee", "look", "search", "hide", "wait", "heal", "rest", "talk", "help", "block", "dodge", "parry", "cast", "shoot", "stab", "slash"].contains(trimmed) {
            return "nonsense"
        }
        
        // Vague detection
        let vaguePatterns = ["i attack", "i fight", "do something", "idk", "whatever", "i guess", "just go", "i dunno", "hit it", "kill it", "fight it", "attack it", "i hit"]
        if vaguePatterns.contains(where: { trimmed == $0 || trimmed.hasPrefix($0) }) && wordCount <= 3 {
            return "vague"
        }
        
        // Thoughtful detection — specific details, uses environment, creative tactics
        let thoughtfulIndicators = ["using", "with my", "check for", "first", "then", "carefully", "quietly",
                                      "behind", "distract", "inventory", "potion", "examine", "inspect",
                                      "because", "while", "before", "after", "trap", "sneak", "plan",
                                      "feint", "sidestep", "flank", "aim for", "target", "vulnerable",
                                      "opening", "dodge", "parry", "counter", "riposte", "overhead",
                                      "underhand", "sweep", "thrust", "pivot", "roll", "duck", "weave",
                                      "stance", "guard", "exposed", "weak point", "blind spot",
                                      "environment", "terrain", "cover", "above", "below"]
        let hasThoughtful = thoughtfulIndicators.filter { trimmed.contains($0) }.count
        if hasThoughtful >= 2 || wordCount >= 12 { return "thoughtful" }
        
        // Reckless detection
        let recklessPatterns = ["charge", "rush", "run straight", "ignore", "don't care", "yolo", "jump into",
                                "blindly", "reckless", "head first", "full force", "all out"]
        if recklessPatterns.contains(where: { trimmed.contains($0) }) { return "reckless" }
        
        return "basic"
    }
    
    // MARK: - Combat Action Quality (enhanced for combat context)
    
    static func assessCombatActionQuality(_ input: String, character: CharacterSheet, enemy: Enemy) -> String {
        let base = assessActionQuality(input)
        let trimmed = input.lowercased()
        
        // Boost to thoughtful if player references specific spells they know
        if base == "basic" {
            for spell in character.knownSpells {
                if trimmed.contains(spell.lowercased()) {
                    return "thoughtful"
                }
            }
            // Boost if they reference their weapon by name
            if let weapon = character.equippedWeapon, trimmed.contains(weapon.name.lowercased()) {
                return "thoughtful"
            }
            // Boost if they reference items they have
            for item in character.inventory where item.type == .consumable {
                if trimmed.contains(item.name.lowercased()) {
                    return "thoughtful"
                }
            }
            // Boost if referencing the enemy by name
            if trimmed.contains(enemy.name.lowercased()) {
                return "thoughtful"
            }
        }
        
        return base
    }
    
    // MARK: - Enemy Generation from AI output
    
    /// Parse enemy from AI JSON output, using LevelDatabase for scaling.
    /// AI-provided stats get scaled through the database's factor.
    /// If AI doesn't provide stats, Enemy.generate reads from the database directly.
    static func parseEnemyFromJSON(_ json: [String: Any], playerLevel: Int = 1) -> Enemy? {
        guard let name = json["enemy_name"] as? String else { return nil }
        let db = LevelDatabase.shared
        
        // Use AI-suggested level, but clamp to reasonable range around player
        let rawLevel = json["enemy_level"] as? Int ?? playerLevel
        let level = max(1, min(rawLevel, playerLevel + 5))
        
        let typeStr = json["enemy_type"] as? String ?? "standard"
        let icon = json["enemy_icon"] as? String ?? "👿"
        
        let type: EnemyType
        switch typeStr.lowercased() {
        case "minion": type = .minion
        case "elite": type = .elite
        case "boss": type = .boss
        default: type = .standard
        }
        
        // Generate with full database scaling
        var enemy = Enemy.generate(name: name, level: level, type: type)
        
        // If AI provided explicit stats, apply database scale factor on top
        let scale = db.scaleFactor(for: level)
        if let hp = json["enemy_hp"] as? Int {
            let scaled = Int(Double(hp) * scale)
            enemy.currentHP = scaled
            enemy.maxHP = scaled
        }
        if let atk = json["enemy_attack"] as? Int {
            enemy.attack = Int(Double(atk) * scale)
        }
        if let def = json["enemy_defense"] as? Int {
            enemy.defense = Int(Double(def) * scale)
        }
        if let speed = json["enemy_speed"] as? Int {
            enemy.speed = speed
        }
        enemy.icon = icon
        return enemy
    }
}

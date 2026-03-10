//
//  CharacterSheet.swift
//  RPtext
//
//  Complete character model with class system, spells, status effects, and currency
//

import Foundation

struct CharacterSheet: Codable {
    var name: String
    var className: String
    var classIcon: String
    var level: Int
    var experience: Int
    var experienceToNextLevel: Int
    var strength: Int
    var dexterity: Int
    var intelligence: Int
    var wisdom: Int
    var charisma: Int
    var constitution: Int
    var currentHP: Int
    var maxHP: Int
    var currentMP: Int
    var maxMP: Int
    var hpPerLevel: Int
    var mpPerLevel: Int
    
    // Skills
    var meleeCombat: Int
    var rangedCombat: Int
    var magicCasting: Int
    var persuasion: Int
    var deception: Int
    var stealth: Int
    var perception: Int
    var lockpicking: Int
    var skillPoints: Int // unspent points from leveling
    
    // Spells
    var knownSpells: [String]
    var spellCooldowns: [String: Int]
    
    // Status effects
    var statusEffects: [StatusEffect]
    
    // Economy
    var currency: Currency
    var transactions: [Transaction]
    
    // Inventory
    var inventory: [InventoryItem]
    var equippedWeapon: InventoryItem?
    var equippedArmor: InventoryItem?
    var equippedAccessory: InventoryItem?
    var inventoryCapacity: Int
    
    // Tracking
    var totalDamageDealt: Int
    var totalDamageTaken: Int
    var enemiesDefeated: Int
    var timesKnockedOut: Int
    
    var inventoryCount: Int { inventory.count }
    var totalGold: Int { currency.gold }
    var hpPercentage: Double { Double(currentHP) / Double(max(maxHP, 1)) }
    var mpPercentage: Double { Double(currentMP) / Double(max(maxMP, 1)) }
    var xpPercentage: Double { Double(experience) / Double(max(experienceToNextLevel, 1)) }
    var isDead: Bool { currentHP <= 0 }
    
    var activeBuffs: [StatusEffect] { statusEffects.filter { $0.type.isBuff } }
    var activeDebuffs: [StatusEffect] { statusEffects.filter { !$0.type.isBuff } }
    
    var effectiveAttack: Int {
        var atk = strength + (equippedWeapon?.stats?.damage ?? 0)
        for effect in statusEffects {
            switch effect.type {
            case .strengthBuff, .enraged: atk += effect.power
            case .inspired: atk += effect.power
            case .weakened: atk -= effect.power
            default: break
            }
        }
        return max(1, atk)
    }
    
    var effectiveDefense: Int {
        var def = constitution / 2 + (equippedArmor?.stats?.defense ?? 0)
        for effect in statusEffects {
            switch effect.type {
            case .shielded, .boneArmor: def += effect.power
            default: break
            }
        }
        return max(0, def)
    }
    
    init() {
        self.name = "Adventurer"
        self.className = "Adventurer"
        self.classIcon = "🎮"
        self.level = 1
        self.experience = 0
        self.experienceToNextLevel = 100
        self.strength = 10
        self.dexterity = 10
        self.intelligence = 10
        self.wisdom = 10
        self.charisma = 10
        self.constitution = 10
        self.currentHP = 100
        self.maxHP = 100
        self.currentMP = 50
        self.maxMP = 50
        self.hpPerLevel = 20
        self.mpPerLevel = 8
        self.meleeCombat = 10
        self.rangedCombat = 10
        self.magicCasting = 10
        self.persuasion = 10
        self.deception = 10
        self.stealth = 10
        self.perception = 10
        self.lockpicking = 10
        self.skillPoints = 0
        self.knownSpells = []
        self.spellCooldowns = [:]
        self.statusEffects = []
        self.currency = Currency()
        self.transactions = []
        self.inventory = []
        self.equippedWeapon = nil
        self.equippedArmor = nil
        self.equippedAccessory = nil
        self.inventoryCapacity = 15
        self.totalDamageDealt = 0
        self.totalDamageTaken = 0
        self.enemiesDefeated = 0
        self.timesKnockedOut = 0
    }
    
    init(name: String, classDef: ClassDefinition) {
        self.init()
        self.name = name
        self.className = classDef.name
        self.classIcon = classDef.icon
        self.hpPerLevel = classDef.hpPerLevel
        self.mpPerLevel = classDef.mpPerLevel
        
        // Apply stat bonuses
        for (stat, bonus) in classDef.statBonuses {
            switch stat {
            case "strength": self.strength += bonus
            case "dexterity": self.dexterity += bonus
            case "constitution": self.constitution += bonus
            case "intelligence": self.intelligence += bonus
            case "wisdom": self.wisdom += bonus
            case "charisma": self.charisma += bonus
            default: break
            }
        }
        
        // Apply skill bonuses
        for (skill, bonus) in classDef.startingSkillBonuses {
            switch skill {
            case "meleeCombat": self.meleeCombat += bonus
            case "rangedCombat": self.rangedCombat += bonus
            case "magicCasting": self.magicCasting += bonus
            case "persuasion": self.persuasion += bonus
            case "deception": self.deception += bonus
            case "stealth": self.stealth += bonus
            case "perception": self.perception += bonus
            case "lockpicking": self.lockpicking += bonus
            default: break
            }
        }
        
        // Set HP/MP based on stats
        self.maxHP = 80 + (constitution - 10) * 5
        self.currentHP = self.maxHP
        self.maxMP = 30 + (intelligence - 10) * 3 + (wisdom - 10) * 2
        self.currentMP = self.maxMP
        
        // Starting spells
        self.knownSpells = classDef.startingSpells
    }
    
    // MARK: - Leveling (reads from LevelDatabase)
    
    mutating func gainXP(_ amount: Int) -> Bool {
        experience += amount
        var leveledUp = false
        let db = LevelDatabase.shared
        
        while experience >= experienceToNextLevel && level < kMaxLevel {
            experience -= experienceToNextLevel
            level += 1
            
            let levelData = db.playerData(for: level)
            experienceToNextLevel = levelData.xpToNextLevel
            
            // HP/MP gains — base from database, multiplied by class modifier
            let classHPRatio = Double(hpPerLevel) / 20.0  // 20 is baseline hpPerLevel
            let classMPRatio = Double(mpPerLevel) / 8.0   // 8 is baseline mpPerLevel
            let hpGain = max(5, Int(Double(levelData.hpGainOnLevel) * classHPRatio))
            let mpGain = max(2, Int(Double(levelData.mpGainOnLevel) * classMPRatio))
            maxHP += hpGain
            currentHP = maxHP
            maxMP += mpGain
            currentMP = maxMP
            
            // Skill points from database
            skillPoints += levelData.skillPoints
            
            leveledUp = true
        }
        return leveledUp
    }
    
    // MARK: - Status Effects
    
    mutating func addStatusEffect(_ effect: StatusEffect) {
        // Replace existing effect of same type
        statusEffects.removeAll { $0.type == effect.type }
        statusEffects.append(effect)
    }
    
    mutating func tickStatusEffects() -> [String] {
        var messages: [String] = []
        
        for i in statusEffects.indices.reversed() {
            switch statusEffects[i].type {
            case .poison:
                let dmg = statusEffects[i].power
                currentHP = max(0, currentHP - dmg)
                messages.append("🟢 Poison deals \(dmg) damage!")
            case .burning:
                let dmg = statusEffects[i].power
                currentHP = max(0, currentHP - dmg)
                messages.append("🔥 Burning deals \(dmg) damage!")
            case .bleeding:
                let dmg = statusEffects[i].power
                currentHP = max(0, currentHP - dmg)
                messages.append("🩸 Bleeding deals \(dmg) damage!")
            default:
                break
            }
            statusEffects[i].tick()
        }
        
        let expired = statusEffects.filter { $0.isExpired }
        for effect in expired {
            messages.append("\(effect.type.icon) \(effect.type.displayName) wore off.")
        }
        statusEffects.removeAll { $0.isExpired }
        
        return messages
    }
    
    var isStunned: Bool {
        statusEffects.contains { $0.type == .stunned }
    }
    
    var hasSanctuary: Bool {
        statusEffects.contains { $0.type == .sanctuary }
    }
    
    // MARK: - Spells
    
    func canCast(_ spellName: String) -> Bool {
        guard knownSpells.contains(spellName),
              let spell = SpellDefinition.spell(named: spellName) else { return false }
        return currentMP >= spell.mpCost && (spellCooldowns[spellName] ?? 0) == 0
    }
    
    mutating func castSpell(_ spellName: String) -> SpellDefinition? {
        guard canCast(spellName),
              let spell = SpellDefinition.spell(named: spellName) else { return nil }
        currentMP -= spell.mpCost
        if spell.cooldown > 0 {
            spellCooldowns[spellName] = spell.cooldown
        }
        return spell
    }
    
    mutating func tickSpellCooldowns() {
        for key in spellCooldowns.keys {
            if let cd = spellCooldowns[key], cd > 0 {
                spellCooldowns[key] = cd - 1
            }
            if spellCooldowns[key] == 0 {
                spellCooldowns[key] = nil
            }
        }
    }
    
    // MARK: - Skill Checks
    
    func skillCheck(skill: String, difficulty: Int) -> SkillCheckResult {
        let skillValue = getSkillValue(skill)
        let statBonus = getStatBonusForSkill(skill)
        let roll = Int.random(in: 1...20)
        let total = roll + skillValue / 2 + statBonus
        let success = total >= difficulty
        let critical = roll == 20
        let fumble = roll == 1
        
        return SkillCheckResult(
            skill: skill, roll: roll, modifier: skillValue / 2 + statBonus,
            total: total, difficulty: difficulty,
            success: critical || (success && !fumble),
            critical: critical, fumble: fumble
        )
    }
    
    func getSkillValue(_ skill: String) -> Int {
        switch skill {
        case "meleeCombat": return meleeCombat
        case "rangedCombat": return rangedCombat
        case "magicCasting": return magicCasting
        case "persuasion": return persuasion
        case "deception": return deception
        case "stealth": return stealth
        case "perception": return perception
        case "lockpicking": return lockpicking
        default: return 10
        }
    }
    
    private func getStatBonusForSkill(_ skill: String) -> Int {
        let stat: Int
        switch skill {
        case "meleeCombat": stat = strength
        case "rangedCombat": stat = dexterity
        case "magicCasting": stat = intelligence
        case "persuasion": stat = charisma
        case "deception": stat = charisma
        case "stealth": stat = dexterity
        case "perception": stat = wisdom
        case "lockpicking": stat = dexterity
        default: stat = 10
        }
        return (stat - 10) / 2
    }
    
    mutating func allocateSkillPoint(to skill: String) -> Bool {
        guard skillPoints > 0 else { return false }
        switch skill {
        case "meleeCombat": meleeCombat += 1
        case "rangedCombat": rangedCombat += 1
        case "magicCasting": magicCasting += 1
        case "persuasion": persuasion += 1
        case "deception": deception += 1
        case "stealth": stealth += 1
        case "perception": perception += 1
        case "lockpicking": lockpicking += 1
        default: return false
        }
        skillPoints -= 1
        return true
    }
    
    // MARK: - Currency
    
    mutating func addCurrency(_ amount: Int, type: CurrencyType, reason: String) {
        switch type {
        case .gold: currency.gold += amount
        case .gems: currency.gems += amount
        case .silver: currency.silver += amount
        case .tokens: currency.tradeTokens += amount
        }
        let transaction = Transaction(type: .earned, amount: amount, currencyType: type, description: reason)
        transactions.insert(transaction, at: 0)
        if transactions.count > 50 { transactions = Array(transactions.prefix(50)) }
    }
    
    mutating func spendCurrency(_ amount: Int, type: CurrencyType, reason: String) -> Bool {
        let canAfford: Bool
        switch type {
        case .gold: canAfford = currency.gold >= amount; if canAfford { currency.gold -= amount }
        case .gems: canAfford = currency.gems >= amount; if canAfford { currency.gems -= amount }
        case .silver: canAfford = currency.silver >= amount; if canAfford { currency.silver -= amount }
        case .tokens: canAfford = currency.tradeTokens >= amount; if canAfford { currency.tradeTokens -= amount }
        }
        if canAfford {
            transactions.insert(Transaction(type: .spent, amount: amount, currencyType: type, description: reason), at: 0)
        }
        return canAfford
    }
}

struct SkillCheckResult {
    let skill: String
    let roll: Int
    let modifier: Int
    let total: Int
    let difficulty: Int
    let success: Bool
    let critical: Bool
    let fumble: Bool
    
    var description: String {
        if critical { return "🎯 Critical Success! (Rolled 20)" }
        if fumble { return "💥 Critical Failure! (Rolled 1)" }
        return success ? "✅ Success (\(total) vs DC \(difficulty))" : "❌ Failed (\(total) vs DC \(difficulty))"
    }
}

// Keep currency and item models here for backward compat
struct Currency: Codable {
    var gold: Int = 0
    var gems: Int = 0
    var silver: Int = 0
    var tradeTokens: Int = 0
}

struct Transaction: Identifiable, Codable {
    var id = UUID()
    var timestamp = Date()
    let type: TransactionType
    let amount: Int
    let currencyType: CurrencyType
    let description: String
    
    init(type: TransactionType, amount: Int, currencyType: CurrencyType, description: String) {
        self.id = UUID()
        self.timestamp = Date()
        self.type = type
        self.amount = amount
        self.currencyType = currencyType
        self.description = description
    }
    
    var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
}

enum TransactionType: Codable {
    case earned, spent, found, lost
    var icon: String {
        switch self {
        case .earned, .found: return "+"
        case .spent, .lost: return "-"
        }
    }
    var color: String {
        switch self {
        case .earned, .found: return "green"
        case .spent, .lost: return "red"
        }
    }
}

enum CurrencyType: Codable {
    case gold, gems, silver, tokens
    var icon: String {
        switch self {
        case .gold: return "💰"
        case .gems: return "💎"
        case .silver: return "🪙"
        case .tokens: return "🎫"
        }
    }
    var displayName: String {
        switch self {
        case .gold: return "Gold"
        case .gems: return "Gems"
        case .silver: return "Silver"
        case .tokens: return "Trade Tokens"
        }
    }
}

struct InventoryItem: Identifiable, Codable {
    var id = UUID()
    let name: String
    let type: ItemType
    let description: String
    var quantity: Int
    let stats: ItemStats?
    
    init(name: String, type: ItemType, description: String, quantity: Int = 1, stats: ItemStats? = nil) {
        self.id = UUID()
        self.name = name
        self.type = type
        self.description = description
        self.quantity = quantity
        self.stats = stats
    }
    
    var displayName: String { quantity > 1 ? "\(name) x\(quantity)" : name }
    
    /// Whether this item can be directly used/consumed from inventory
    var isUsable: Bool {
        switch type {
        case .weapon, .armor, .accessory: return false // these are equipped, not "used"
        case .quest: return false
        case .consumable:
            let n = name.lowercased()
            let passiveKeywords = ["bullet", "ammo", "arrow", "bolt", "shell", "cartridge",
                                   "torch", "flashlight", "lantern", "rope", "pick",
                                   "notebook", "map", "key", "lockpick", "compass",
                                   "battery", "fuel", "oil", "flint", "magnifying"]
            return !passiveKeywords.contains(where: { n.contains($0) })
        }
    }
}

enum ItemType: Codable {
    case weapon, armor, accessory, consumable, quest
    var icon: String {
        switch self {
        case .weapon: return "⚔️"
        case .armor: return "🛡️"
        case .accessory: return "💍"
        case .consumable: return "💊"
        case .quest: return "📜"
        }
    }
}

struct ItemStats: Codable {
    var damage: Int?
    var defense: Int?
    var bonuses: [String: Int]?
    var displayText: String {
        var text = ""
        if let dmg = damage { text += "+\(dmg) DMG" }
        if let def = defense {
            if !text.isEmpty { text += ", " }
            text += "+\(def) DEF"
        }
        return text
    }
}

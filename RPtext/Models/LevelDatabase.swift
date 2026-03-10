//
//  LevelDatabase.swift
//  RPtext
//
//  Single source of truth for ALL progression math.
//  Every level-dependent value in the game reads from here.
//  Precomputed tables up to the level cap — no scattered formulas.
//

import Foundation

// MARK: - Level Cap

let kMaxLevel = 30

// MARK: - Player Progression Table

struct PlayerLevelData {
    let level: Int
    let xpToNextLevel: Int      // XP needed to reach level+1
    let totalXPAtLevel: Int     // Cumulative XP to have reached this level
    let hpGainOnLevel: Int      // Base HP gained (before class modifier)
    let mpGainOnLevel: Int      // Base MP gained (before class modifier)
    let skillPoints: Int        // Skill points awarded at this level
    let tier: PlayerTier        // Narrative/difficulty tier
}

enum PlayerTier: String, Codable {
    case novice      // 1-4:   learning the ropes
    case adventurer  // 5-9:   competent, taking real risks
    case veteran     // 10-14: powerful, world notices you
    case champion    // 15-19: feared/respected, major threats
    case legend      // 20-24: shaping the world
    case mythic      // 25-30: godlike, endgame content
    
    var description: String {
        switch self {
        case .novice:     return "Novice"
        case .adventurer: return "Adventurer"
        case .veteran:    return "Veteran"
        case .champion:   return "Champion"
        case .legend:     return "Legend"
        case .mythic:     return "Mythic"
        }
    }
    
    var enemyFlavorHint: String {
        switch self {
        case .novice:     return "Enemies are scrappy but beatable. The world is still testing you."
        case .adventurer: return "Real threats now. Enemies fight smart and hit hard."
        case .veteran:    return "Dangerous foes with abilities and tactics. Carelessness kills."
        case .champion:   return "Elite enemies, mini-bosses common. Every fight could be your last."
        case .legend:     return "Legendary foes. Ancient beasts, warlords, horrors. No easy victories."
        case .mythic:     return "World-ending threats. Gods, titans, apocalyptic forces. The endgame."
        }
    }
}

// MARK: - Enemy Scaling Table

struct EnemyScaleData {
    let level: Int
    let scaleFactor: Double     // Multiplicative stat scaling
    let xpRewardFactor: Double  // How much of difficulty = XP (always < scaleFactor)
    let goldRewardFactor: Double
    
    // Precomputed stats for each enemy type at this level
    let minionHP: Int
    let minionAtk: Int
    let minionDef: Int
    
    let standardHP: Int
    let standardAtk: Int
    let standardDef: Int
    
    let eliteHP: Int
    let eliteAtk: Int
    let eliteDef: Int
    
    let bossHP: Int
    let bossAtk: Int
    let bossDef: Int
}

// MARK: - Quest Reward Guidelines

struct QuestRewardGuide {
    let level: Int
    let minorQuestXP: Int       // Fetch quests, simple tasks
    let sideQuestXP: Int        // Meaningful side content
    let majorQuestXP: Int       // Main story / dungeon completion
    let epicQuestXP: Int        // Once-per-arc capstone
    let minorGold: Int
    let sideGold: Int
    let majorGold: Int
    let epicGold: Int
}

// MARK: - The Database

class LevelDatabase {
    static let shared = LevelDatabase()
    
    let playerTable: [Int: PlayerLevelData]
    let enemyTable: [Int: EnemyScaleData]
    let questRewards: [Int: QuestRewardGuide]
    
    private init() {
        var players: [Int: PlayerLevelData] = [:]
        var enemies: [Int: EnemyScaleData] = [:]
        var quests: [Int: QuestRewardGuide] = [:]
        
        var cumulativeXP = 0
        
        for level in 1...kMaxLevel {
            // ── Player XP Curve ──
            // pow(level, 1.45) * 100 — exponential, feels fair early, punishing late
            let xpToNext = Int(100.0 * pow(Double(level), 1.45))
            
            // ── HP/MP Base Gains ──
            // These are MULTIPLIED by class hpPerLevel/mpPerLevel ratios
            // Diminish slightly at high levels so players don't become unkillable
            let baseHP = max(8, 18 - (level / 6))   // 18 at lv1 → 13 at lv30
            let baseMP = max(4, 8 - (level / 8))    // 8 at lv1  → 5 at lv30
            
            // ── Skill Points ──
            let sp = level % 5 == 0 ? 3 : 2  // Bonus at milestones
            
            // ── Tier ──
            let tier: PlayerTier
            switch level {
            case 1...4:   tier = .novice
            case 5...9:   tier = .adventurer
            case 10...14: tier = .veteran
            case 15...19: tier = .champion
            case 20...24: tier = .legend
            default:      tier = .mythic
            }
            
            players[level] = PlayerLevelData(
                level: level,
                xpToNextLevel: xpToNext,
                totalXPAtLevel: cumulativeXP,
                hpGainOnLevel: baseHP,
                mpGainOnLevel: baseMP,
                skillPoints: sp,
                tier: tier
            )
            
            cumulativeXP += xpToNext
            
            // ── Enemy Scaling ──
            // Scale factor grows multiplicatively — enemies outpace linear player HP growth
            let scale = 1.0 + (pow(Double(level), 1.2) * 0.12)
            let xpFactor = scale * 0.75  // Rewards trail difficulty
            let goldFactor = scale * 0.65
            
            // Base stats per type (before scaling)
            let minionBase  = (hp: 30 + level * 8,  atk: 5 + level * 2,  def: 2 + level)
            let stdBase     = (hp: 60 + level * 15, atk: 10 + level * 2, def: 5 + level)
            let eliteBase   = (hp: 120 + level * 25, atk: 18 + level * 2, def: 10 + level)
            let bossBase    = (hp: 250 + level * 50, atk: 25 + level * 2, def: 15 + level)
            
            enemies[level] = EnemyScaleData(
                level: level,
                scaleFactor: scale,
                xpRewardFactor: xpFactor,
                goldRewardFactor: goldFactor,
                minionHP:  Int(Double(minionBase.hp) * scale),
                minionAtk: Int(Double(minionBase.atk) * scale),
                minionDef: Int(Double(minionBase.def) * scale),
                standardHP:  Int(Double(stdBase.hp) * scale),
                standardAtk: Int(Double(stdBase.atk) * scale),
                standardDef: Int(Double(stdBase.def) * scale),
                eliteHP:  Int(Double(eliteBase.hp) * scale),
                eliteAtk: Int(Double(eliteBase.atk) * scale),
                eliteDef: Int(Double(eliteBase.def) * scale),
                bossHP:  Int(Double(bossBase.hp) * scale),
                bossAtk: Int(Double(bossBase.atk) * scale),
                bossDef: Int(Double(bossBase.def) * scale)
            )
            
            // ── Quest Rewards ──
            // Pegged to XP curve so quests remain meaningful at every level
            quests[level] = QuestRewardGuide(
                level: level,
                minorQuestXP: xpToNext / 6,
                sideQuestXP:  xpToNext / 3,
                majorQuestXP: xpToNext / 2,
                epicQuestXP:  Int(Double(xpToNext) * 0.8),
                minorGold: 10 + level * 5,
                sideGold:  20 + level * 12,
                majorGold: 50 + level * 20,
                epicGold:  100 + level * 35
            )
        }
        
        self.playerTable = players
        self.enemyTable = enemies
        self.questRewards = quests
    }
    
    // MARK: - Convenience Lookups
    
    func playerData(for level: Int) -> PlayerLevelData {
        playerTable[min(level, kMaxLevel)] ?? playerTable[1]!
    }
    
    func enemyData(for level: Int) -> EnemyScaleData {
        enemyTable[min(max(level, 1), kMaxLevel)] ?? enemyTable[1]!
    }
    
    func questGuide(for level: Int) -> QuestRewardGuide {
        questRewards[min(level, kMaxLevel)] ?? questRewards[1]!
    }
    
    func scaleFactor(for level: Int) -> Double {
        enemyData(for: level).scaleFactor
    }
    
    func tier(for level: Int) -> PlayerTier {
        playerData(for: level).tier
    }
    
    // MARK: - Enemy Stat Lookup
    
    func enemyStats(level: Int, type: EnemyType) -> (hp: Int, atk: Int, def: Int) {
        let data = enemyData(for: level)
        switch type {
        case .minion:   return (data.minionHP, data.minionAtk, data.minionDef)
        case .standard: return (data.standardHP, data.standardAtk, data.standardDef)
        case .elite:    return (data.eliteHP, data.eliteAtk, data.eliteDef)
        case .boss:     return (data.bossHP, data.bossAtk, data.bossDef)
        }
    }
    
    func enemyXPReward(level: Int, type: EnemyType) -> Int {
        let data = enemyData(for: level)
        let base: Int
        switch type {
        case .minion:   base = 15 + level * 10
        case .standard: base = 20 + level * 15
        case .elite:    base = 35 + level * 22
        case .boss:     base = 60 + level * 35
        }
        return Int(Double(base) * data.xpRewardFactor)
    }
    
    func enemyGoldReward(level: Int, type: EnemyType) -> Int {
        let data = enemyData(for: level)
        let base: Int
        switch type {
        case .minion:   base = 3 + level * 4
        case .standard: base = 5 + level * 8
        case .elite:    base = 12 + level * 14
        case .boss:     base = 25 + level * 25
        }
        return Int(Double(base) * data.goldRewardFactor)
    }
    
    // MARK: - Prompt Summary (for AI context)
    
    /// Generates a compact scaling summary for the AI prompt
    func promptSummary(playerLevel: Int) -> String {
        let pd = playerData(for: playerLevel)
        let qg = questGuide(for: playerLevel)
        let ed = enemyData(for: playerLevel)
        let nextEd = enemyData(for: min(playerLevel + 2, kMaxLevel))
        
        var s = ""
        s += "\nPlayer Level \(playerLevel) (\(pd.tier.description) tier). XP to next level: \(pd.xpToNextLevel)."
        s += "\n\(pd.tier.enemyFlavorHint)"
        
        s += "\n\nENEMY LEVEL RANGES:"
        s += "\n• Minions: Lv\(max(1, playerLevel - 1))-\(playerLevel)"
        s += "\n• Standard: Lv\(playerLevel)-\(playerLevel + 1)"
        s += "\n• Elite: Lv\(playerLevel + 1)-\(playerLevel + 2)"
        s += "\n• Boss: Lv\(playerLevel + 2)-\(min(playerLevel + 4, kMaxLevel))"
        
        s += "\n\nENEMY STAT REFERENCE (at player level):"
        s += "\n• Minion:   HP \(ed.minionHP), ATK \(ed.minionAtk), DEF \(ed.minionDef)"
        s += "\n• Standard: HP \(ed.standardHP), ATK \(ed.standardAtk), DEF \(ed.standardDef)"
        s += "\n• Elite:    HP \(ed.eliteHP), ATK \(ed.eliteAtk), DEF \(ed.eliteDef)"
        s += "\n• Boss:     HP \(ed.bossHP), ATK \(ed.bossAtk), DEF \(ed.bossDef)"
        
        s += "\n\nQUEST XP REWARDS (guidelines for this level):"
        s += "\n• Minor task: ~\(qg.minorQuestXP) XP, ~\(qg.minorGold) gold"
        s += "\n• Side quest: ~\(qg.sideQuestXP) XP, ~\(qg.sideGold) gold"
        s += "\n• Major quest: ~\(qg.majorQuestXP) XP, ~\(qg.majorGold) gold"
        s += "\n• Epic quest: ~\(qg.epicQuestXP) XP, ~\(qg.epicGold) gold"
        
        s += "\n\nSCALING NOTE: Enemies scale multiplicatively (\(String(format: "%.1f", ed.scaleFactor))x at Lv\(playerLevel), \(String(format: "%.1f", nextEd.scaleFactor))x at Lv\(min(playerLevel + 2, kMaxLevel))). XP rewards grow slower than difficulty — each level requires more effort than the last."
        
        return s
    }
}

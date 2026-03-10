//
//  PromptBuilder.swift
//  RPtext
//
//  XML sandwich prompt architecture with:
//  - Skill-as-personality (Disco Elysium style)
//  - Keyword-triggered lore injection
//  - NPC context cards
//  - Faction standing
//  - Narrative director pacing hints
//  - Consequence ledger injection
//  - Suggested actions output
//

import Foundation

class PromptBuilder {
    
    // MARK: - Main System Prompt (Exploration)
    
    static func buildSystemPrompt(
        gameState: GameState,
        difficulty: String,
        narrativeDetail: String,
        storyTone: String,
        hintLevel: String,
        contentRating: String
    ) -> String {
        let char = gameState.character
        let world = gameState.world
        var p = ""
        
        // ═══════════════════════════════════════════
        // TOP OF SANDWICH: Identity + World Rules
        // (LLMs attend most strongly to start and end)
        // ═══════════════════════════════════════════
        
        p += "<world_rules>"
        p += "\nYou are the game master for an interactive \(gameState.genre) RPG."
        p += "\nSetting: \(gameState.settingDescription)."
        if !gameState.additionalContext.isEmpty {
            p += "\nContext: \(gameState.additionalContext)"
        }
        p += "\nTone: \(storyTone). Detail: \(narrativeDetail). Hints: \(hintLevel). Rating: \(contentRating)."
        p += "\nDifficulty: \(difficulty)."
        
        // Writing voice
        p += "\n\nWRITING VOICE:"
        p += "\nYou are a master storyteller. Visceral, immediate, alive."
        p += "\n• SECOND PERSON, PRESENT TENSE. Always 'you'."
        p += "\n• SHOW, don't tell. 'Your knuckles whiten on the hilt' not 'You feel nervous'."
        p += "\n• SENSORY details — taste, sound, texture, smell."
        p += "\n• SHORT punchy sentences in action. Atmospheric in exploration."
        p += "\n• NEVER generic RPG narration ('Welcome to...', 'You stand at the edge of...')."
        p += "\n• NEVER label sections or add dividers/headers in your prose."
        p += "\n• Vary sentence length. Fragments hit hard."
        p += "\n• End on tension, a choice, or a hook."
        p += "\n• 2-3 short paragraphs MAX. Every word earns its place."
        p += "\n• Dialogue: real, clipped, personality-driven. Not exposition dumps."
        
        // Skill-as-personality system (Disco Elysium style)
        p += "\n\nSKILL PERSONALITY (weave these into narration based on stat levels):"
        p += skillPersonality(char)
        
        p += "\n</world_rules>"
        
        // ═══════════════════════════════════════════
        // MIDDLE OF SANDWICH: Game State + Context
        // ═══════════════════════════════════════════
        
        // Character state
        p += "\n\n<game_state>"
        p += buildCharacterBlock(char)
        
        // Location
        if let loc = gameState.currentLocation {
            p += "\nLocation: \(loc.name) (\(loc.type.rawValue))"
        }
        
        // Active quests
        let active = gameState.activeQuests
        if !active.isEmpty {
            p += "\nActive Quests: \(active.map { "\($0.title): \($0.description)" }.joined(separator: "; "))"
        }
        
        // Faction standings
        if !world.factions.isEmpty {
            p += "\n\nFACTION STANDINGS:"
            for faction in world.factions {
                p += "\n  \(faction.promptCard)"
            }
        }
        
        p += "\n</game_state>"
        
        // NPC context — inject cards for NPCs mentioned in recent messages or at current location
        let recentText = gameState.conversationHistory.suffix(6).map { $0.content }.joined(separator: " ")
        var relevantNPCs = world.relevantNPCs(for: recentText)
        if let loc = gameState.currentLocation {
            let localNPCs = world.npcsAt(location: loc.name)
            for npc in localNPCs where !relevantNPCs.contains(where: { $0.name == npc.name }) {
                relevantNPCs.append(npc)
            }
        }
        if !relevantNPCs.isEmpty {
            p += "\n\n<npc_context>"
            p += "\nNPCs relevant to this scene (maintain their personality and disposition):"
            for npc in relevantNPCs.prefix(5) {
                p += "\n\n\(npc.promptCard)"
            }
            p += "\n</npc_context>"
        }
        
        // Keyword-triggered lore
        let triggeredLore = world.triggeredLore(for: recentText)
        if !triggeredLore.isEmpty {
            p += "\n\n<active_lore>"
            for entry in triggeredLore.prefix(3) {
                p += "\n[\(entry.title)] \(entry.content)"
            }
            p += "\n</active_lore>"
        }
        
        // Consequence injection — fire any ready consequences
        let readyConsequences = world.readyConsequences(atTurn: world.narrativeState.currentTurn)
        if !readyConsequences.isEmpty {
            p += "\n\n<consequences_firing>"
            p += "\nThese delayed consequences are NOW triggering. Weave them into your narrative:"
            for c in readyConsequences {
                p += "\n• [\(c.category.rawValue)] \(c.promptInjection) (caused by: \(c.originChoice))"
            }
            p += "\n</consequences_firing>"
        }
        
        // Story summary (compressed old turns)
        if !gameState.storySummary.isEmpty {
            p += "\n\n<story_summary>"
            p += "\n\(gameState.storySummary)"
            p += "\n</story_summary>"
        }
        
        // Key decisions the player has made
        if !world.keyDecisions.isEmpty {
            p += "\n\n<key_decisions>"
            for decision in world.keyDecisions.suffix(8) {
                p += "\nTurn \(decision.turn): \(decision.description)"
            }
            p += "\n</key_decisions>"
        }
        
        // ═══════════════════════════════════════════
        // BOTTOM OF SANDWICH: Output Format + Reminders
        // (Second-highest attention zone)
        // ═══════════════════════════════════════════
        
        p += "\n\n<output_instructions>"
        
        // Narrative director pacing hints
        let pacing = world.narrativeState.pacingHints
        if !pacing.isEmpty {
            p += "\n\(pacing)"
        }
        
        // Enemy scaling
        p += "\n\n" + LevelDatabase.shared.promptSummary(playerLevel: char.level)
        p += "\nENEMIES MUST SCALE TO PLAYER LEVEL. Use stat reference above for combat_start values."
        
        // Difficulty
        switch difficulty {
        case "Easy": p += "\nDifficulty: Forgiving. Hint at solutions. Enemies are manageable."
        case "Hard": p += "\nDifficulty: Unforgiving consequences. Few hints. Enemies are aggressive."
        case "Brutal": p += "\nDifficulty: Merciless. Death is permanent. Every encounter is lethal."
        default: p += "\nDifficulty: Balanced challenge. Good play rewarded, mistakes punished."
        }
        
        // JSON schema
        p += buildExplorationJSONBlock()
        
        // Key reminders (high-attention zone)
        p += "\n\nCRITICAL REMINDERS:"
        p += "\n• Prose first, then JSON. Never labels/headers before JSON."
        p += "\n• ALWAYS include suggested_actions — 3-4 concrete options the player could take."
        p += "\n• ALWAYS include mood reflecting the current scene atmosphere."
        p += "\n• When introducing an NPC, include npc_update so the game tracks them."
        p += "\n• When the player makes a meaningful choice, include key_decision."
        p += "\n• When a choice should have delayed consequences, include schedule_consequence."
        p += "\n• Maintain NPC personalities consistently. Check npc_context above."
        p += "\n• The player's skill personality shapes what they notice and how they react."
        p += "\n</output_instructions>"
        
        return p
    }
    
    // MARK: - Skill-as-Personality (Disco Elysium style)
    
    /// Generates personality directives based on the character's stat spread
    private static func skillPersonality(_ char: CharacterSheet) -> String {
        var p = ""
        
        // Find the character's dominant and weak stats
        let stats: [(String, String, Int, String)] = [
            ("STR", "Strength", char.strength, "physical power, intimidation, brute solutions"),
            ("DEX", "Dexterity", char.dexterity, "agility, reflexes, noticing escape routes and handholds"),
            ("CON", "Constitution", char.constitution, "endurance, pain tolerance, sensing physical danger"),
            ("INT", "Intelligence", char.intelligence, "analysis, deduction, spotting logical flaws and patterns"),
            ("WIS", "Wisdom", char.wisdom, "intuition, reading people, sensing hidden motives"),
            ("CHA", "Charisma", char.charisma, "social manipulation, persuasion, reading the room")
        ]
        
        let sorted = stats.sorted { $0.2 > $1.2 }
        let highest = sorted.prefix(2)
        let lowest = sorted.suffix(2)
        
        for (_, name, val, desc) in highest {
            if val >= 14 {
                p += "\n• HIGH \(name) (\(val)): The character naturally notices \(desc). Weave \(name.lowercased())-flavored observations into narration — this is their dominant inner voice."
            } else if val >= 12 {
                p += "\n• GOOD \(name) (\(val)): Occasionally include \(desc) observations."
            }
        }
        
        for (_, name, val, desc) in lowest {
            if val <= 8 {
                p += "\n• LOW \(name) (\(val)): The character is BAD at \(desc). Reflect this — they miss things, fumble socially, or misjudge situations related to \(name.lowercased())."
            }
        }
        
        // Skill-specific personality
        if char.meleeCombat >= 15 { p += "\n• COMBAT INSTINCT: The character reads every room for threats and exits. Violence is always on the table." }
        if char.stealth >= 15 { p += "\n• SHADOW MIND: The character thinks in terms of cover, darkness, and going unseen. Narrate their awareness of hiding spots." }
        if char.perception >= 15 { p += "\n• EAGLE EYE: The character catches details others miss — a twitch, a misplaced object, a faint sound. Include these micro-observations." }
        if char.persuasion >= 15 { p += "\n• SILVER TONGUE: The character reads people like books. Include subtext observations about NPCs' true feelings." }
        if char.magicCasting >= 15 { p += "\n• ARCANE ATTUNEMENT: The character senses magical resonance everywhere. Describe ambient magic, ley lines, enchantments." }
        
        return p
    }
    
    // MARK: - Combat System Prompt
    
    static func buildCombatPrompt(
        gameState: GameState,
        difficulty: String,
        storyTone: String,
        contentRating: String
    ) -> String {
        guard let combat = gameState.activeCombat else { return "" }
        let char = gameState.character
        let enemy = combat.enemy
        
        var p = "<world_rules>"
        p += "\nYou are the combat narrator for a \(gameState.genre) RPG."
        p += "\nSetting: \(gameState.settingDescription). Tone: \(storyTone). Rating: \(contentRating)."
        p += "\n\nCOMBAT NARRATION RULES:"
        p += "\n1. Narrate the player's action — visceral, kinetic, immediate (1-2 paragraphs)"
        p += "\n2. Then the enemy's response/counterattack (1 short paragraph)"
        p += "\n3. End on tension — what demands a response RIGHT NOW"
        p += "\nSecond person, present tense. SHOW impact, never narrate numbers."
        p += "\nShort punchy sentences. Vary rhythm. Fragments hit hard."
        p += "\n2-3 paragraphs MAX. No section labels. No dividers."
        p += skillPersonality(char)
        p += "\n</world_rules>"
        
        // Combat state
        p += "\n\n<game_state>"
        p += "\nPLAYER: \(char.name), Lv\(char.level) \(char.className)"
        p += "\nHP: \(char.currentHP)/\(char.maxHP) | MP: \(char.currentMP)/\(char.maxMP)"
        p += "\nSTR:\(char.strength) DEX:\(char.dexterity) CON:\(char.constitution) INT:\(char.intelligence) WIS:\(char.wisdom) CHA:\(char.charisma)"
        p += "\nAttack: \(char.effectiveAttack) | Defense: \(char.effectiveDefense)"
        if let weapon = char.equippedWeapon { p += "\nWeapon: \(weapon.name) (+\(weapon.stats?.damage ?? 0) DMG)" }
        if let armor = char.equippedArmor { p += "\nArmor: \(armor.name) (+\(armor.stats?.defense ?? 0) DEF)" }
        if !char.statusEffects.isEmpty {
            p += "\nEffects: \(char.statusEffects.map { $0.description }.joined(separator: ", "))"
        }
        
        // Spells
        if !char.knownSpells.isEmpty {
            p += "\nSpells:"
            for spellName in char.knownSpells {
                if let spell = SpellDefinition.spell(named: spellName) {
                    let canCast = char.canCast(spellName)
                    let cdInfo = char.spellCooldowns[spellName].map { " [CD:\($0)]" } ?? ""
                    p += " \(spell.name)(\(spell.mpCost)MP\(cdInfo))\(canCast ? "" : "[UNAVAIL]");"
                }
            }
        }
        
        // Items
        let consumables = char.inventory.filter { $0.type == .consumable && $0.isUsable }
        if !consumables.isEmpty {
            p += "\nItems: \(consumables.map { $0.displayName }.joined(separator: ", "))"
        }
        
        // Enemy
        p += "\n\nENEMY: \(enemy.icon) \(enemy.name) (Lv\(enemy.level))"
        p += "\nHP: \(enemy.currentHP)/\(enemy.maxHP) | ATK: \(enemy.attack) | DEF: \(enemy.defense) | SPD: \(enemy.speed)"
        if !enemy.statusEffects.isEmpty {
            p += "\nEffects: \(enemy.statusEffects.map { $0.description }.joined(separator: ", "))"
        }
        p += "\nTurn: \(combat.turnNumber)"
        p += "\n</game_state>"
        
        // Recent log
        let recentLog = combat.combatLog.suffix(4)
        if !recentLog.isEmpty {
            p += "\n\nRecent:"
            for entry in recentLog { p += "\n  \(entry.text)" }
        }
        
        // Output instructions
        p += "\n\n<output_instructions>"
        
        // Action quality
        p += "\nACTION QUALITY determines effectiveness:"
        p += "\n• THOUGHTFUL: High damage, bonus effects, enemy might miss"
        p += "\n• BASIC: Normal exchange"
        p += "\n• VAGUE: Reduced damage, enemy hits harder"
        p += "\n• RECKLESS: Big risk/reward"
        p += "\n• NONSENSE: Auto-miss, free enemy hit"
        
        // Damage guidelines
        let tier = LevelDatabase.shared.tier(for: char.level)
        let levelDiff = enemy.level - char.level
        p += "\n\nPlayer Lv\(char.level) (\(tier.description)) vs Enemy Lv\(enemy.level)."
        p += levelDiff > 0 ? " Enemy STRONGER." : levelDiff < -1 ? " Enemy WEAKER." : " Even match."
        p += "\nPlayer damage: \(max(1, char.effectiveAttack / 3))–\(char.effectiveAttack * 2). Enemy damage: \(max(1, enemy.attack / 3))–\(enemy.attack + 5) minus DEF(\(char.effectiveDefense))."
        
        // Combat JSON
        p += "\n\nEnd with fenced JSON (hidden from player). Include ONLY changed fields:"
        p += "\n```json"
        p += "\n{\"player_damage_dealt\":0,\"player_damage_taken\":0,\"enemy_hp_remaining\":\(enemy.currentHP),"
        p += "\n\"player_hp_change\":0,\"player_mp_change\":0,\"spell_used\":null,\"item_used\":null,"
        p += "\n\"action_quality\":\"basic\",\"fled\":false,\"enemy_defeated\":false,\"player_defeated\":false,"
        p += "\n\"status_effects_add_player\":[],\"status_effects_add_enemy\":[],\"mood\":\"combat\","
        p += "\n\"suggested_actions\":[\"action1\",\"action2\",\"action3\"]}"
        p += "\n```"
        p += "\nenemy_hp_remaining must reflect actual HP after damage. 0 = set enemy_defeated:true."
        p += "\nALWAYS include suggested_actions with 3 concrete combat options."
        p += "\nProse flows directly into JSON. No labels."
        p += "\n</output_instructions>"
        
        return p
    }
    
    // MARK: - Character Block
    
    private static func buildCharacterBlock(_ char: CharacterSheet) -> String {
        var p = ""
        let charTier = LevelDatabase.shared.tier(for: char.level)
        p += "\nCHARACTER: \(char.name), Lv\(char.level) \(char.className) (\(charTier.description))"
        p += "\nHP:\(char.currentHP)/\(char.maxHP) MP:\(char.currentMP)/\(char.maxMP) XP:\(char.experience)/\(char.experienceToNextLevel)"
        p += "\nSTR:\(char.strength) DEX:\(char.dexterity) CON:\(char.constitution) INT:\(char.intelligence) WIS:\(char.wisdom) CHA:\(char.charisma)"
        p += "\nAttack:\(char.effectiveAttack) Defense:\(char.effectiveDefense)"
        if let weapon = char.equippedWeapon { p += "\nWeapon: \(weapon.name)" }
        if let armor = char.equippedArmor { p += "\nArmor: \(armor.name)" }
        if char.currency.gold > 0 { p += " Gold:\(char.currency.gold)" }
        if !char.knownSpells.isEmpty { p += "\nSpells: \(char.knownSpells.joined(separator: ", "))" }
        if !char.statusEffects.isEmpty { p += "\nEffects: \(char.statusEffects.map { $0.description }.joined(separator: ", "))" }
        if !char.inventory.isEmpty { p += "\nInventory: \(char.inventory.map { $0.displayName }.joined(separator: ", "))" }
        return p
    }
    
    // MARK: - Exploration JSON Schema (expanded)
    
    private static func buildExplorationJSONBlock() -> String {
        var p = ""
        p += "\n\nSTATE TRACKING — end EVERY response with fenced JSON (hidden from player)."
        p += "\nNo labels before it. Prose flows directly into the block. Include ONLY changed fields:"
        p += "\n```json"
        p += "\n{"
        p += "\n  \"hp_change\": 0, \"mp_change\": 0, \"xp_gained\": 0,"
        p += "\n  \"gold_change\": 0, \"gems_change\": 0,"
        p += "\n  \"items_added\": [{\"name\":\"\",\"type\":\"weapon|armor|consumable|quest|accessory\",\"description\":\"\",\"quantity\":1,\"damage\":0,\"defense\":0}],"
        p += "\n  \"items_removed\": [], \"items_used\": [],"
        p += "\n  \"location\": {\"name\":\"\",\"type\":\"town|dungeon|wilderness|building|area|special\"},"
        p += "\n  \"quest_add\": {\"title\":\"\",\"description\":\"\",\"objectives\":[],\"xp_reward\":50,\"gold_reward\":25},"
        p += "\n  \"quest_complete\": \"\", \"quest_fail\": \"\","
        p += "\n  \"journal_entry\": \"\","
        p += "\n  \"combat_start\": {\"enemy_name\":\"\",\"enemy_level\":1,\"enemy_hp\":50,\"enemy_attack\":10,\"enemy_defense\":5,\"enemy_speed\":8,\"enemy_type\":\"minion|standard|elite|boss\",\"enemy_icon\":\"👿\"},"
        p += "\n  \"status_effects_add\": [{\"type\":\"poison|burning|bleeding\",\"turns\":3,\"power\":5}],"
        p += "\n  \"message_type\": \"narration|combat|dialogue|discovery\","
        p += "\n  \"mood\": \"exploration|tension|combat|mystery|social|danger|triumph|sorrow|wonder\","
        p += "\n  \"suggested_actions\": [\"Examine the door\", \"Talk to the stranger\", \"Draw your weapon\", \"Search for another way\"],"
        p += "\n  \"npc_update\": {\"name\":\"\",\"title\":\"\",\"personality\":\"\",\"disposition\":0,\"trust\":0,\"knowledge\":[],\"location\":\"\",\"faction\":\"\",\"goal\":\"\",\"history_add\":\"\",\"is_alive\":true},"
        p += "\n  \"faction_update\": {\"name\":\"\",\"fame_change\":0,\"infamy_change\":0},"
        p += "\n  \"key_decision\": \"\","
        p += "\n  \"schedule_consequence\": {\"delay\":5,\"description\":\"\",\"prompt_injection\":\"\",\"origin_choice\":\"\",\"category\":\"rumor|retaliation|reward|discovery|betrayal|arrival|escalation\"},"
        p += "\n  \"lore_add\": {\"title\":\"\",\"keywords\":[],\"content\":\"\",\"priority\":5},"
        p += "\n  \"tension_add\": \"\","
        p += "\n  \"tension_resolve\": \"\""
        p += "\n}"
        p += "\n```"
        return p
    }
    
    // MARK: - Context Windowing
    
    static let maxRecentMessages = 20
    
    static func windowedHistory(gameState: GameState) -> [Message] {
        let history = gameState.conversationHistory
        if history.count <= maxRecentMessages { return history }
        return Array(history.suffix(maxRecentMessages))
    }
    
    static func shouldSummarize(gameState: GameState) -> Bool {
        return gameState.conversationHistory.count > maxRecentMessages + 5 &&
               gameState.conversationHistory.count - gameState.totalMessagesSummarized > 10
    }
    
    static func buildSummaryPrompt(messages: [Message]) -> String {
        var text = "Summarize these RPG story events in 4-6 sentences. Capture:\n"
        text += "• Key plot developments and decisions\n"
        text += "• NPC interactions and relationship changes\n"
        text += "• Conflicts, attitudes, and forming opinions\n"
        text += "• Consequences of player choices\n\n"
        for msg in messages {
            text += msg.role == "user" ? "> \(msg.content)\n" : "\(msg.content)\n"
        }
        return text
    }
}

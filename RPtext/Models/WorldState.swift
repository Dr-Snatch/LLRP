//
//  WorldState.swift
//  RPtext
//
//  The game's source of truth — everything the AI needs to maintain consistency.
//  NPCs, factions, lore entries, consequence ledger, mood, and narrative pacing.
//  This is the "world bible" that gets injected into every prompt.
//

import Foundation

// MARK: - NPC System

struct NPC: Identifiable, Codable {
    var id = UUID()
    var name: String
    var title: String                   // "Blacksmith", "Captain of the Guard"
    var personality: String             // 2-3 sentence personality sketch
    var disposition: Int                // -100 (hostile) to +100 (devoted), starts at 0
    var trust: Int                      // -50 to +50, how much they confide in you
    var knowledge: [String]             // Things this NPC knows (plot secrets, rumors)
    var lastSeen: String                // Location name where player last met them
    var relationshipHistory: [String]   // Key interactions: "Helped defend their shop", "Lied about the artifact"
    var isAlive: Bool
    var faction: String?                // Optional faction membership
    var currentGoal: String             // What they're trying to accomplish right now
    
    var dispositionLabel: String {
        switch disposition {
        case (-100)...(-60): return "Hostile"
        case (-59)...(-20): return "Unfriendly"
        case (-19)...(19):  return "Neutral"
        case (20)...(59):   return "Friendly"
        case (60)...(100):  return "Devoted"
        default:            return "Neutral"
        }
    }
    
    /// Compact representation for prompt injection
    var promptCard: String {
        var s = "\(name)"
        if !title.isEmpty { s += " (\(title))" }
        s += " — \(personality)"
        s += "\nDisposition: \(dispositionLabel) (\(disposition)). Trust: \(trust)."
        if let faction = faction { s += " Faction: \(faction)." }
        if !currentGoal.isEmpty { s += "\nGoal: \(currentGoal)" }
        if !relationshipHistory.isEmpty {
            s += "\nHistory with player: \(relationshipHistory.suffix(3).joined(separator: "; "))"
        }
        if !knowledge.isEmpty {
            s += "\nKnows: \(knowledge.suffix(3).joined(separator: "; "))"
        }
        return s
    }
}

// MARK: - Faction System (Fallout: New Vegas style — fame/infamy independent)

struct Faction: Identifiable, Codable {
    var id = UUID()
    var name: String
    var description: String
    var fame: Int                       // 0-100, positive reputation
    var infamy: Int                     // 0-100, negative reputation
    var leaderNPC: String?              // Name of faction leader (links to NPC)
    var alliedFactions: [String]        // Names of allied factions
    var rivalFactions: [String]         // Names of rival factions
    
    var standing: FactionStanding {
        let net = fame - infamy
        if infamy > 75 { return .vilified }
        if fame > 75 && infamy < 20 { return .idolized }
        if net > 40 { return .liked }
        if net < -40 { return .hated }
        if fame > 30 && infamy > 30 { return .mixed }
        if fame < 10 && infamy < 10 { return .unknown }
        return .neutral
    }
    
    var promptCard: String {
        "\(name): \(standing.label) (Fame:\(fame) Infamy:\(infamy)). \(description)"
    }
}

enum FactionStanding: String, Codable {
    case unknown, neutral, liked, hated, mixed, idolized, vilified
    
    var label: String {
        switch self {
        case .unknown:  return "Unknown"
        case .neutral:  return "Neutral"
        case .liked:    return "Liked"
        case .hated:    return "Hated"
        case .mixed:    return "Mixed"
        case .idolized: return "Idolized"
        case .vilified: return "Vilified"
        }
    }
    
    var icon: String {
        switch self {
        case .unknown:  return "❓"
        case .neutral:  return "😐"
        case .liked:    return "😊"
        case .hated:    return "😠"
        case .mixed:    return "🤔"
        case .idolized: return "⭐"
        case .vilified: return "💀"
        }
    }
}

// MARK: - Lore Entries (Keyword-Triggered World Info)

struct LoreEntry: Identifiable, Codable {
    var id = UUID()
    var title: String                   // "The Crimson Pact", "History of Ravenshire"
    var keywords: [String]              // Trigger words — if any appear in recent text, inject this
    var content: String                 // The lore text injected into the prompt
    var isActive: Bool                  // Can be deactivated after being revealed
    var priority: Int                   // Higher = injected first if token budget is tight (1-10)
    
    /// Check if any keywords appear in the given text
    func matches(text: String) -> Bool {
        let lower = text.lowercased()
        return keywords.contains { lower.contains($0.lowercased()) }
    }
}

// MARK: - Consequence Ledger (Witcher 3 style — delayed ripple effects)

struct ScheduledConsequence: Identifiable, Codable {
    var id = UUID()
    var triggerTurn: Int                // Turn number when this fires
    var description: String             // What happens: "Rumor about theft reaches the guard captain"
    var promptInjection: String         // Text injected into the prompt when it fires
    var originChoice: String            // What player did to cause this
    var fired: Bool                     // Has this already been applied
    var category: ConsequenceCategory
    
    var isReady: Bool { !fired }
}

enum ConsequenceCategory: String, Codable {
    case rumor          // Word spreads about something the player did
    case retaliation    // Someone strikes back
    case reward         // A good deed pays off later
    case discovery      // New information surfaces
    case betrayal       // An ally turns
    case arrival        // Someone or something shows up
    case escalation     // A situation worsens
}

// MARK: - Scene Mood (drives ambient audio + AI tone)

enum SceneMood: String, Codable {
    case exploration    // Calm, curious
    case tension        // Something's wrong
    case combat         // Active fighting
    case mystery        // Puzzling, eerie
    case social         // Tavern, market, conversation
    case danger         // Imminent threat, not yet fighting
    case triumph        // Victory, achievement
    case sorrow         // Loss, grief
    case wonder         // Discovery, awe
    
    var icon: String {
        switch self {
        case .exploration: return "🌄"
        case .tension:     return "😰"
        case .combat:      return "⚔️"
        case .mystery:     return "🔮"
        case .social:      return "🍺"
        case .danger:      return "⚠️"
        case .triumph:     return "🏆"
        case .sorrow:      return "😢"
        case .wonder:      return "✨"
        }
    }
}

// MARK: - Narrative Director State

struct NarrativeState: Codable {
    var currentTurn: Int
    var turnsSinceLastComplication: Int
    var turnsSinceLastCombat: Int
    var turnsSinceLastDiscovery: Int
    var turnsSinceLastNPCInteraction: Int
    var currentMood: SceneMood
    var currentArc: String              // "Investigating the disappearances", "Searching for the artifact"
    var majorChoicesMade: [String]      // Key decisions for consequence tracking
    var activeTensions: [String]        // Unresolved plot threads: "The guild knows you stole the gem"
    
    init() {
        self.currentTurn = 0
        self.turnsSinceLastComplication = 0
        self.turnsSinceLastCombat = 0
        self.turnsSinceLastDiscovery = 0
        self.turnsSinceLastNPCInteraction = 0
        self.currentMood = .exploration
        self.currentArc = ""
        self.majorChoicesMade = []
        self.activeTensions = []
    }
    
    /// Should the narrative director inject a complication?
    var needsComplication: Bool {
        turnsSinceLastComplication >= 8
    }
    
    /// Should the director push toward a new discovery?
    var needsDiscovery: Bool {
        turnsSinceLastDiscovery >= 12
    }
    
    /// Has it been too long since any NPC interaction?
    var needsSocialBeat: Bool {
        turnsSinceLastNPCInteraction >= 6
    }
    
    /// Pacing summary for the AI
    var pacingHints: String {
        var hints: [String] = []
        if needsComplication {
            hints.append("PACING: It's been \(turnsSinceLastComplication) turns without a complication. Inject tension — a betrayal, a threat, a twist, or bad news arriving.")
        }
        if needsDiscovery {
            hints.append("PACING: The player hasn't discovered anything new in \(turnsSinceLastDiscovery) turns. Plant a clue, reveal a secret, or let them find something unexpected.")
        }
        if needsSocialBeat {
            hints.append("PACING: No NPC interaction in \(turnsSinceLastNPCInteraction) turns. Introduce someone — a stranger, a returning face, or a voice from the shadows.")
        }
        if turnsSinceLastCombat >= 10 {
            hints.append("PACING: No combat in \(turnsSinceLastCombat) turns. If it fits the scene, raise the stakes with a physical threat.")
        }
        if !activeTensions.isEmpty {
            hints.append("ACTIVE TENSIONS (unresolved threads to weave in): \(activeTensions.joined(separator: "; "))")
        }
        return hints.joined(separator: "\n")
    }
    
    mutating func advanceTurn() {
        currentTurn += 1
        turnsSinceLastComplication += 1
        turnsSinceLastCombat += 1
        turnsSinceLastDiscovery += 1
        turnsSinceLastNPCInteraction += 1
    }
    
    mutating func recordComplication() { turnsSinceLastComplication = 0 }
    mutating func recordCombat() { turnsSinceLastCombat = 0 }
    mutating func recordDiscovery() { turnsSinceLastDiscovery = 0 }
    mutating func recordNPCInteraction() { turnsSinceLastNPCInteraction = 0 }
}

// MARK: - The Complete World State

struct WorldState: Codable {
    var npcs: [NPC]
    var factions: [Faction]
    var loreEntries: [LoreEntry]
    var consequenceLedger: [ScheduledConsequence]
    var narrativeState: NarrativeState
    var keyDecisions: [KeyDecision]     // Player's major choices with timestamps
    
    init() {
        self.npcs = []
        self.factions = []
        self.loreEntries = []
        self.consequenceLedger = []
        self.narrativeState = NarrativeState()
        self.keyDecisions = []
    }
    
    // MARK: - NPC Helpers
    
    func npc(named name: String) -> NPC? {
        npcs.first { $0.name.lowercased() == name.lowercased() }
    }
    
    mutating func addOrUpdateNPC(_ npc: NPC) {
        if let idx = npcs.firstIndex(where: { $0.name.lowercased() == npc.name.lowercased() }) {
            npcs[idx] = npc
        } else {
            npcs.append(npc)
        }
    }
    
    /// Find NPCs whose names appear in the given text (for keyword-triggered injection)
    func relevantNPCs(for text: String) -> [NPC] {
        let lower = text.lowercased()
        return npcs.filter { lower.contains($0.name.lowercased()) && $0.isAlive }
    }
    
    /// NPCs at the current location
    func npcsAt(location: String) -> [NPC] {
        npcs.filter { $0.lastSeen.lowercased() == location.lowercased() && $0.isAlive }
    }
    
    // MARK: - Faction Helpers
    
    func faction(named name: String) -> Faction? {
        factions.first { $0.name.lowercased() == name.lowercased() }
    }
    
    mutating func addOrUpdateFaction(_ faction: Faction) {
        if let idx = factions.firstIndex(where: { $0.name.lowercased() == faction.name.lowercased() }) {
            factions[idx] = faction
        } else {
            factions.append(faction)
        }
    }
    
    // MARK: - Lore Injection
    
    /// Find all lore entries triggered by the given text, sorted by priority
    func triggeredLore(for text: String) -> [LoreEntry] {
        loreEntries
            .filter { $0.isActive && $0.matches(text: text) }
            .sorted { $0.priority > $1.priority }
    }
    
    // MARK: - Consequence Ledger
    
    /// Get consequences ready to fire at the given turn
    func readyConsequences(atTurn turn: Int) -> [ScheduledConsequence] {
        consequenceLedger.filter { $0.triggerTurn <= turn && $0.isReady }
    }
    
    mutating func scheduleConsequence(
        inTurns delay: Int,
        description: String,
        promptInjection: String,
        originChoice: String,
        category: ConsequenceCategory
    ) {
        let consequence = ScheduledConsequence(
            triggerTurn: narrativeState.currentTurn + delay,
            description: description,
            promptInjection: promptInjection,
            originChoice: originChoice,
            fired: false,
            category: category
        )
        consequenceLedger.append(consequence)
    }
    
    mutating func fireConsequence(id: UUID) {
        if let idx = consequenceLedger.firstIndex(where: { $0.id == id }) {
            consequenceLedger[idx].fired = true
        }
    }
}

// MARK: - Key Decision Tracking

struct KeyDecision: Identifiable, Codable {
    var id = UUID()
    var turn: Int
    var description: String             // "Chose to betray the merchant guild"
    var timestamp: Date
    
    init(turn: Int, description: String) {
        self.id = UUID()
        self.turn = turn
        self.description = description
        self.timestamp = Date()
    }
}

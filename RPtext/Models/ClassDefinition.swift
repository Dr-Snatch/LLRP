//
//  ClassDefinition.swift
//  RPtext
//
//  Character class definitions — dynamically themed per genre
//  Each genre maps 8 archetypes to setting-appropriate names/icons/descriptions
//  Underlying stats, HP/MP, and skill bonuses remain identical per archetype
//

import Foundation

/// The mechanical archetype — stats never change, only the flavor
enum ClassArchetype: String, Codable, CaseIterable {
    case tank       // STR/CON melee bruiser
    case stealth    // DEX/CHA shadow operative
    case caster     // INT/WIS glass cannon
    case ranged     // DEX/WIS precision striker
    case holy       // STR/CHA divine hybrid
    case dark       // INT/CON death magic
    case face       // CHA/DEX social manipulator
    case healer     // WIS/CON support/sustain
}

struct ClassDefinition: Identifiable, Codable {
    var id: String { "\(archetype.rawValue)_\(name)" }
    let name: String
    let description: String
    let icon: String
    let archetype: ClassArchetype
    let statBonuses: [String: Int]
    let startingSpells: [String]
    let startingSkillBonuses: [String: Int]
    let hpPerLevel: Int
    let mpPerLevel: Int
    
    // MARK: - Genre-Themed Class Lists
    
    /// Returns the 8 classes themed for a given genre
    static func classes(for genre: String) -> [ClassDefinition] {
        switch genre.lowercased() {
        case "fantasy":
            return fantasyClasses
        case "sci-fi":
            return sciFiClasses
        case "horror":
            return horrorClasses
        case "mystery":
            return mysteryClasses
        case "western":
            return westernClasses
        case "cyberpunk":
            return cyberpunkClasses
        case "post-apocalyptic":
            return postApocClasses
        case "adventure":
            return adventureClasses
        default:
            return fantasyClasses
        }
    }
    
    // MARK: - Fantasy
    
    static let fantasyClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Warrior", description: "Masters of martial combat, relying on strength and endurance.",
            icon: "⚔️", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Rogue", description: "Cunning operatives who strike from shadows.",
            icon: "🗡️", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Mage", description: "Wielders of arcane power, fragile but devastating.",
            icon: "🧙", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Ranger", description: "Skilled survivalists at home in the wilds.",
            icon: "🏹", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Paladin", description: "Holy warriors blending martial prowess with divine magic.",
            icon: "🛡️", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Necromancer", description: "Masters of death magic who drain life force.",
            icon: "💀", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Bard", description: "Charismatic performers who weave magic through art.",
            icon: "🎭", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Cleric", description: "Divine healers and protectors.",
            icon: "✨", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Sci-Fi
    
    static let sciFiClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Shock Trooper", description: "Heavy-armored frontline soldier built to absorb and deal punishment.",
            icon: "🪖", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Infiltrator", description: "Stealth operative specializing in sabotage and silent kills.",
            icon: "🥷", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Psion", description: "Telekinetic savant who weaponizes raw mental energy.",
            icon: "🧠", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Sharpshooter", description: "Elite marksman with augmented targeting and situational awareness.",
            icon: "🎯", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Vanguard", description: "Powered-armor officer who leads from the front with shield tech.",
            icon: "🛡️", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Xenotech", description: "Biohacker who grafts alien parasites for devastating power.",
            icon: "🧬", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Diplomat", description: "Silver-tongued negotiator who controls situations without firing a shot.",
            icon: "🎙️", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Field Medic", description: "Combat medic with nano-healing tech and defensive protocols.",
            icon: "💉", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Horror
    
    static let horrorClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Survivor", description: "Tough, resourceful, and hard to kill. Stays standing when others don't.",
            icon: "🪓", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Prowler", description: "Moves through darkness like they belong there. Quiet. Deadly.",
            icon: "🌑", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Occultist", description: "Channels forbidden knowledge into terrible, reality-bending power.",
            icon: "📖", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Hunter", description: "Tracks and kills things that shouldn't exist. Armed and paranoid.",
            icon: "🔦", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Zealot", description: "Faith is their armor. Holy fire burns in their veins.",
            icon: "✝️", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Medium", description: "Speaks to the dead. Sometimes the dead answer back — violently.",
            icon: "👁️", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Charlatan", description: "Con artist who talks their way out of anything — even the supernatural.",
            icon: "🃏", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Paramedic", description: "Keeps people alive when everything else is trying to kill them.",
            icon: "🩺", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Mystery
    
    static let mysteryClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Enforcer", description: "The muscle. When questions don't work, fists do.",
            icon: "👊", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Cat Burglar", description: "Gets into places they shouldn't be. Gets out before anyone notices.",
            icon: "🐈‍⬛", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Analyst", description: "Sees patterns nobody else can. The smartest person in any room.",
            icon: "🔬", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Private Eye", description: "Watches. Waits. Notices the detail everyone else missed.",
            icon: "🔍", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Inspector", description: "Badge and gun. The law, walking into places it isn't welcome.",
            icon: "🪪", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Forger", description: "Creates identities, fakes evidence, makes people disappear on paper.",
            icon: "🖋️", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Grifter", description: "Every word is calculated. Every smile hides an angle.",
            icon: "🎩", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Fixer", description: "Knows everyone. Can get anything. The person you call when it's bad.",
            icon: "📞", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Western
    
    static let westernClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Brawler", description: "Bar fights, fist fights, knife fights — they win all of them.",
            icon: "🤜", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Outlaw", description: "Rides fast, shoots faster. Wanted in three territories.",
            icon: "🏴‍☠️", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Tinkerer", description: "Builds contraptions, rigs explosives, and always has a trick ready.",
            icon: "⚙️", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Gunslinger", description: "Fastest draw in the West. One shot, one kill.",
            icon: "🔫", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Marshal", description: "The law on the frontier. Tough, fair, and absolutely relentless.",
            icon: "⭐", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Snake Oil", description: "Sells poison as medicine. Sometimes it actually works.",
            icon: "🐍", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Gambler", description: "Plays people like cards. Never shows their hand.",
            icon: "🃏", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Frontier Doc", description: "Whiskey and a steady hand. That's frontier medicine.",
            icon: "💊", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Cyberpunk
    
    static let cyberpunkClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Street Samurai", description: "Chrome-plated killing machine. Blade arms and reinforced skeleton.",
            icon: "⚔️", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Netrunner", description: "Ghosts through firewalls. Kills you through your own implants.",
            icon: "💻", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Techno-Sorcerer", description: "Weaponized neural implants. Their mind is a loaded gun.",
            icon: "⚡", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Solo", description: "Corporate assassin. Clean kills, no witnesses, big paycheck.",
            icon: "🎯", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Enforcer", description: "Corporate security with mil-spec gear and authority to use it.",
            icon: "🛡️", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Biosculptor", description: "Splices black-market bioware. Their body is an experiment.",
            icon: "🧬", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Fixer", description: "Knows every dealer, every corpo, every back door. Information is currency.",
            icon: "📱", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Ripperdoc", description: "Street surgeon. Installs chrome, patches bullet holes, asks no questions.",
            icon: "💉", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Post-Apocalyptic
    
    static let postApocClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Warlord", description: "Rules through strength. Takes what they want and holds it.",
            icon: "💪", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Scavenger", description: "Finds things in the ruins nobody else can. Moves like a ghost.",
            icon: "🗑️", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Mutant", description: "Radiation did something to them. Something powerful. Something wrong.",
            icon: "☢️", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Sharpshooter", description: "Wastelander with a rifle and inhuman patience. Every bullet counts.",
            icon: "🎯", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Road Captain", description: "Convoy leader. Protects their people through hell and radiation.",
            icon: "🚛", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Plague Doctor", description: "Brews toxins from the wasteland. Poison is just medicine in reverse.",
            icon: "🦠", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Trader", description: "Barters, bargains, and always walks away with the better deal.",
            icon: "🤝", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Sawbones", description: "Pre-war medical knowledge is worth more than gold out here.",
            icon: "🩹", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Adventure
    
    static let adventureClasses: [ClassDefinition] = [
        ClassDefinition(
            name: "Vanguard", description: "First in, last out. Built to take hits and keep moving.",
            icon: "🗡️", archetype: .tank,
            statBonuses: ["strength": 4, "constitution": 3, "dexterity": 1],
            startingSpells: ["Battle Cry"],
            startingSkillBonuses: ["meleeCombat": 5, "perception": 2],
            hpPerLevel: 25, mpPerLevel: 5
        ),
        ClassDefinition(
            name: "Scout", description: "Quick, quiet, and always three steps ahead of danger.",
            icon: "🏃", archetype: .stealth,
            statBonuses: ["dexterity": 4, "charisma": 2, "intelligence": 2],
            startingSpells: ["Shadow Step", "Poison Blade"],
            startingSkillBonuses: ["stealth": 5, "lockpicking": 4, "deception": 3],
            hpPerLevel: 18, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Scholar", description: "Knowledge is power. Knows ancient languages, lost histories, hidden truths.",
            icon: "📚", archetype: .caster,
            statBonuses: ["intelligence": 5, "wisdom": 2, "charisma": 1],
            startingSpells: ["Fireball", "Ice Shard", "Arcane Shield", "Lightning Bolt"],
            startingSkillBonuses: ["magicCasting": 5, "perception": 3],
            hpPerLevel: 14, mpPerLevel: 15
        ),
        ClassDefinition(
            name: "Trailblazer", description: "Navigator, tracker, survivalist. Reads terrain like others read books.",
            icon: "🧭", archetype: .ranged,
            statBonuses: ["dexterity": 3, "wisdom": 3, "constitution": 2],
            startingSpells: ["Hunter's Mark", "Entangling Vines"],
            startingSkillBonuses: ["rangedCombat": 5, "perception": 4, "stealth": 2],
            hpPerLevel: 20, mpPerLevel: 8
        ),
        ClassDefinition(
            name: "Champion", description: "Sworn protector. Shield-bearer with an unbreakable sense of duty.",
            icon: "🛡️", archetype: .holy,
            statBonuses: ["strength": 3, "charisma": 3, "constitution": 2],
            startingSpells: ["Lay on Hands", "Smite", "Divine Shield"],
            startingSkillBonuses: ["meleeCombat": 4, "persuasion": 3],
            hpPerLevel: 22, mpPerLevel: 10
        ),
        ClassDefinition(
            name: "Antiquarian", description: "Collector of cursed relics. The power they wield has a price.",
            icon: "🏺", archetype: .dark,
            statBonuses: ["intelligence": 4, "constitution": 2, "wisdom": 2],
            startingSpells: ["Drain Life", "Bone Armor", "Raise Dead", "Soul Rend"],
            startingSkillBonuses: ["magicCasting": 5, "deception": 2],
            hpPerLevel: 16, mpPerLevel: 14
        ),
        ClassDefinition(
            name: "Raconteur", description: "Storyteller, charmer, liar. Words are their sharpest weapon.",
            icon: "🎭", archetype: .face,
            statBonuses: ["charisma": 5, "dexterity": 2, "intelligence": 1],
            startingSpells: ["Inspire", "Charm", "Dissonant Whispers"],
            startingSkillBonuses: ["persuasion": 5, "deception": 3, "perception": 2],
            hpPerLevel: 16, mpPerLevel: 12
        ),
        ClassDefinition(
            name: "Herbalist", description: "Brews cures from the wild. Nature provides, if you know where to look.",
            icon: "🌿", archetype: .healer,
            statBonuses: ["wisdom": 4, "constitution": 3, "charisma": 1],
            startingSpells: ["Heal", "Bless", "Holy Fire", "Sanctuary"],
            startingSkillBonuses: ["magicCasting": 4, "persuasion": 3],
            hpPerLevel: 20, mpPerLevel: 12
        ),
    ]
    
    // MARK: - Legacy (backward compatibility for saves)
    
    /// Fallback for old save files that reference the original class list
    static let allClasses: [ClassDefinition] = fantasyClasses
}

//
//  CharacterStatsView.swift
//  RPtext
//
//  Interactive sidebar: click items to use/equip, view spells, status effects
//

import SwiftUI

struct CharacterStatsView: View {
    @ObservedObject var viewModel: GameViewModel
    @Binding var showingWallet: Bool
    @State private var showSpells = false
    @State private var showSkills = false
    @State private var selectedItem: InventoryItem?
    @State private var showItemAction = false
    
    var character: CharacterSheet { viewModel.gameState.character }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack(spacing: 8) {
                    Text(character.classIcon).font(.title)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(character.name).font(.title3).fontWeight(.bold)
                        HStack(spacing: 4) {
                            Text("Lv\(character.level) \(character.className)").font(.caption).foregroundColor(.secondary)
                            Text("·").font(.caption).foregroundColor(.secondary)
                            Text(LevelDatabase.shared.tier(for: character.level).description)
                                .font(.caption2).fontWeight(.medium)
                                .foregroundColor(.orange)
                        }
                    }
                }
                
                // Location
                if let loc = viewModel.gameState.currentLocation {
                    HStack(spacing: 4) {
                        Text(loc.type.icon).font(.caption)
                        Text(loc.name).font(.caption).foregroundColor(.secondary)
                    }
                    .padding(6)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(4)
                }
                
                Divider()
                
                // Bars
                StatBar(label: "HP", current: character.currentHP, max: character.maxHP, color: .red)
                StatBar(label: "MP", current: character.currentMP, max: character.maxMP, color: .blue)
                StatBar(label: "XP", current: character.experience, max: character.experienceToNextLevel, color: .green)
                
                if character.skillPoints > 0 {
                    Text("🎯 \(character.skillPoints) skill points available!")
                        .font(.caption).foregroundColor(.orange)
                        .onTapGesture { showSkills = true }
                }
                
                // Status effects
                if !character.statusEffects.isEmpty {
                    Divider()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("EFFECTS").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                        ForEach(character.statusEffects) { effect in
                            HStack(spacing: 4) {
                                Text(effect.type.icon).font(.caption)
                                Text(effect.type.displayName).font(.caption)
                                Spacer()
                                Text("\(effect.turnsRemaining)t").font(.caption2).foregroundColor(.secondary)
                            }
                            .foregroundColor(effect.type.isBuff ? .green : .red)
                        }
                    }
                }
                
                Divider()
                
                // Attributes
                VStack(alignment: .leading, spacing: 4) {
                    Text("ATTRIBUTES").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                    AttributeRow(icon: "⚔️", name: "STR", value: character.strength)
                    AttributeRow(icon: "🏹", name: "DEX", value: character.dexterity)
                    AttributeRow(icon: "💪", name: "CON", value: character.constitution)
                    AttributeRow(icon: "✨", name: "INT", value: character.intelligence)
                    AttributeRow(icon: "🧠", name: "WIS", value: character.wisdom)
                    AttributeRow(icon: "💬", name: "CHA", value: character.charisma)
                }
                
                Divider()
                
                // Spells
                if !character.knownSpells.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Button(action: { showSpells.toggle() }) {
                            HStack {
                                Text("SPELLS (\(character.knownSpells.count))").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                                Spacer()
                                Image(systemName: showSpells ? "chevron.up" : "chevron.down").font(.caption2).foregroundColor(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        
                        if showSpells {
                            ForEach(character.knownSpells, id: \.self) { name in
                                if let spell = SpellDefinition.spell(named: name) {
                                    spellRow(spell)
                                }
                            }
                        }
                    }
                    Divider()
                }
                
                // Currency
                CurrencyWidget(currency: character.currency, showingWallet: $showingWallet)
                
                Divider()
                
                // Equipped items (clickable to unequip)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("EQUIPMENT").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                        Spacer()
                    }
                    
                    if let weapon = character.equippedWeapon {
                        equippedRow(item: weapon, slot: "Weapon") {
                            viewModel.gameState.character.unequipWeapon()
                        }
                    } else {
                        Text("Weapon: —").font(.caption).foregroundColor(.secondary)
                    }
                    
                    if let armor = character.equippedArmor {
                        equippedRow(item: armor, slot: "Armor") {
                            viewModel.gameState.character.unequipArmor()
                        }
                    } else {
                        Text("Armor: —").font(.caption).foregroundColor(.secondary)
                    }
                }
                
                Divider()
                
                // Inventory (interactive)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("INVENTORY").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                        Spacer()
                        Text("\(character.inventoryCount)/\(character.inventoryCapacity)").font(.caption2).foregroundColor(.secondary)
                    }
                    
                    if character.inventory.isEmpty {
                        Text("Empty").font(.caption).foregroundColor(.secondary).padding(.vertical, 4)
                    } else {
                        ForEach(character.inventory) { item in
                            inventoryRow(item)
                        }
                    }
                }
                
                // Known NPCs
                let aliveNPCs = viewModel.gameState.world.npcs.filter { $0.isAlive }
                if !aliveNPCs.isEmpty {
                    Divider()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("KNOWN NPCS").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                        ForEach(aliveNPCs.prefix(6)) { npc in
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(npc.disposition > 20 ? Color.green : npc.disposition < -20 ? Color.red : Color.gray)
                                    .frame(width: 6, height: 6)
                                Text(npc.name).font(.caption)
                                if !npc.title.isEmpty {
                                    Text("· \(npc.title)").font(.caption2).foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(npc.dispositionLabel).font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Faction standings
                if !viewModel.gameState.world.factions.isEmpty {
                    Divider()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("FACTIONS").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                        ForEach(viewModel.gameState.world.factions) { faction in
                            HStack(spacing: 4) {
                                Text(faction.standing.icon).font(.caption2)
                                Text(faction.name).font(.caption)
                                Spacer()
                                Text(faction.standing.label).font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Stats tracking
                Divider()
                VStack(alignment: .leading, spacing: 2) {
                    Text("STATS").font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        Text(viewModel.gameState.world.narrativeState.currentMood.icon).font(.caption)
                        Text(viewModel.gameState.world.narrativeState.currentMood.rawValue.capitalized)
                            .font(.caption2).foregroundColor(.secondary)
                    }
                    Text("Turn: \(viewModel.gameState.world.narrativeState.currentTurn)").font(.caption2).foregroundColor(.secondary)
                    Text("Damage dealt: \(character.totalDamageDealt)").font(.caption2).foregroundColor(.secondary)
                    Text("Enemies defeated: \(character.enemiesDefeated)").font(.caption2).foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .frame(width: 250)
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showSkills) {
            SkillAllocationView(viewModel: viewModel)
        }
    }
    
    func spellRow(_ spell: SpellDefinition) -> some View {
        let canCast = character.canCast(spell.name)
        let cooldown = character.spellCooldowns[spell.name] ?? 0
        
        return HStack(spacing: 6) {
            Text(spell.type.icon).font(.caption)
            VStack(alignment: .leading, spacing: 1) {
                Text(spell.name).font(.caption).lineLimit(1)
                Text(spell.description).font(.caption2).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text("\(spell.mpCost) MP").font(.caption2).foregroundColor(.blue)
                if cooldown > 0 {
                    Text("CD: \(cooldown)").font(.caption2).foregroundColor(.orange)
                }
            }
        }
        .padding(4)
        .opacity(canCast ? 1 : 0.5)
    }
    
    func equippedRow(item: InventoryItem, slot: String, onUnequip: @escaping () -> Void) -> some View {
        Button(action: onUnequip) {
            HStack(spacing: 6) {
                Text(item.type.icon).font(.caption)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.name).font(.caption).lineLimit(1)
                    if let stats = item.stats?.displayText, !stats.isEmpty {
                        Text(stats).font(.caption2).foregroundColor(.secondary)
                    }
                }
                Spacer()
            }
            .padding(6)
            .background(Color.accentColor.opacity(0.1))
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
        .help("Click to unequip")
    }
    
    func inventoryRow(_ item: InventoryItem) -> some View {
        let actionLabel = itemActionLabel(item)
        let isInteractive = actionLabel != nil
        
        return Button(action: {
            if isInteractive { handleItemTap(item) }
        }) {
            HStack(spacing: 6) {
                Text(item.type.icon).font(.caption)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.displayName).font(.caption).lineLimit(1)
                    if !item.isUsable && item.type == .consumable {
                        Text("Passive").font(.caption2).foregroundColor(.secondary)
                    }
                }
                Spacer()
                if let label = actionLabel {
                    Text(label).font(.caption2).foregroundColor(.accentColor)
                }
            }
            .padding(4)
            .background(Color.secondary.opacity(0.05))
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
        .disabled(!isInteractive)
    }
    
    func itemActionLabel(_ item: InventoryItem) -> String? {
        switch item.type {
        case .consumable: return item.isUsable ? "Use" : nil
        case .weapon, .armor, .accessory: return "Equip"
        case .quest: return nil
        }
    }
    
    func handleItemTap(_ item: InventoryItem) {
        switch item.type {
        case .consumable:
            guard item.isUsable else { return }
            if let msg = viewModel.gameState.character.consumeItem(named: item.name) {
                viewModel.addSystemMessage(msg)
            }
        case .weapon:
            viewModel.gameState.character.equipWeapon(item)
            viewModel.addSystemMessage("⚔️ Equipped \(item.name)")
        case .armor:
            viewModel.gameState.character.equipArmor(item)
            viewModel.addSystemMessage("🛡️ Equipped \(item.name)")
        case .accessory:
            viewModel.gameState.character.equipAccessory(item)
            viewModel.addSystemMessage("💍 Equipped \(item.name)")
        case .quest:
            break
        }
    }
}

// MARK: - Skill Allocation Sheet

struct SkillAllocationView: View {
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) var dismiss
    
    var character: CharacterSheet { viewModel.gameState.character }
    
    let skills = ["meleeCombat", "rangedCombat", "magicCasting", "persuasion", "deception", "stealth", "perception", "lockpicking"]
    let skillNames = ["Melee Combat", "Ranged Combat", "Magic Casting", "Persuasion", "Deception", "Stealth", "Perception", "Lockpicking"]
    let skillIcons = ["⚔️", "🏹", "🔮", "💬", "🎭", "🥷", "👁️", "🔓"]
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("🎯 Allocate Skill Points").font(.title2).fontWeight(.bold)
                Spacer()
                Text("\(character.skillPoints) remaining").foregroundColor(.orange).fontWeight(.medium)
            }
            .padding()
            Divider()
            
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Array(skills.enumerated()), id: \.offset) { i, skill in
                        HStack {
                            Text(skillIcons[i]).frame(width: 24)
                            Text(skillNames[i]).frame(width: 120, alignment: .leading)
                            Spacer()
                            Text("\(character.getSkillValue(skill))").font(.system(.body, design: .monospaced)).fontWeight(.bold)
                            Button(action: {
                                _ = viewModel.gameState.character.allocateSkillPoint(to: skill)
                            }) {
                                Image(systemName: "plus.circle.fill").foregroundColor(.accentColor)
                            }
                            .buttonStyle(.plain)
                            .disabled(character.skillPoints <= 0)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding()
            }
            
            Divider()
            HStack {
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .frame(width: 400, height: 450)
    }
}

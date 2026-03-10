//
//  CombatView.swift
//  RPtext
//
//  Text-driven combat overlay — players type actions, AI resolves outcomes
//

import SwiftUI

struct CombatView: View {
    @ObservedObject var viewModel: GameViewModel
    @State private var showQuickRef = false
    
    var combat: CombatState { viewModel.gameState.activeCombat! }
    var character: CharacterSheet { viewModel.gameState.character }
    
    var body: some View {
        VStack(spacing: 0) {
            // Enemy section
            enemyHeader
            
            Divider()
            
            // Combat log
            combatLog
            
            Divider()
            
            // Player status bar
            playerSection
            
            Divider()
            
            // Quick reference (expandable)
            if showQuickRef {
                quickReferencePanel
                Divider()
            }
            
            // Action area
            if !combat.isComplete {
                combatInputArea
            } else {
                combatResult
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.3), lineWidth: 1))
    }
    
    // MARK: - Enemy Header
    
    var enemyHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text(combat.enemy.icon).font(.title)
                VStack(alignment: .leading) {
                    Text(combat.enemy.name).font(.headline)
                    Text("Level \(combat.enemy.level)").font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                Text("Turn \(combat.turnNumber)")
                    .font(.system(.caption, design: .monospaced))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(4)
            }
            
            // Enemy HP bar
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("HP").font(.caption2).foregroundColor(.secondary)
                    Spacer()
                    Text("\(combat.enemy.currentHP)/\(combat.enemy.maxHP)")
                        .font(.system(.caption, design: .monospaced))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.secondary.opacity(0.2))
                        Rectangle()
                            .fill(combat.enemy.hpPercentage > 0.3 ? Color.red : Color.red.opacity(0.7))
                            .frame(width: geo.size.width * combat.enemy.hpPercentage)
                            .animation(.easeInOut(duration: 0.3), value: combat.enemy.currentHP)
                    }
                }
                .frame(height: 10)
                .cornerRadius(5)
            }
            
            // Enemy status effects
            if !combat.enemy.statusEffects.isEmpty {
                HStack(spacing: 4) {
                    ForEach(combat.enemy.statusEffects) { effect in
                        Text(effect.description)
                            .font(.caption2)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(Color.red.opacity(0.2))
                            .cornerRadius(4)
                    }
                }
            }
        }
        .padding()
        .background(Color.red.opacity(0.05))
    }
    
    // MARK: - Combat Log
    
    var combatLog: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(combat.combatLog) { entry in
                        HStack(alignment: .top, spacing: 6) {
                            Circle()
                                .fill(entry.isPlayerAction ? Color.blue : (entry.isSystemMessage ? Color.yellow : Color.red))
                                .frame(width: 6, height: 6)
                                .padding(.top, 5)
                            Text(entry.text)
                                .font(.caption)
                                .foregroundColor(entry.isSystemMessage ? .secondary : .primary)
                        }
                        .id(entry.id)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .frame(maxHeight: 200)
            .onChange(of: combat.combatLog.count) { _, _ in
                if let last = combat.combatLog.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }
    
    // MARK: - Player Section
    
    var playerSection: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(character.classIcon) \(character.name)")
                    .font(.subheadline).fontWeight(.medium)
                
                // HP bar
                HStack(spacing: 4) {
                    Text("HP").font(.caption2)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(Color.secondary.opacity(0.2))
                            Rectangle().fill(character.hpPercentage > 0.3 ? Color.green : Color.red)
                                .frame(width: geo.size.width * character.hpPercentage)
                        }
                    }
                    .frame(height: 6).cornerRadius(3)
                    Text("\(character.currentHP)/\(character.maxHP)")
                        .font(.caption2).frame(width: 60, alignment: .trailing)
                }
                
                // MP bar
                HStack(spacing: 4) {
                    Text("MP").font(.caption2)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(Color.secondary.opacity(0.2))
                            Rectangle().fill(Color.blue)
                                .frame(width: geo.size.width * character.mpPercentage)
                        }
                    }
                    .frame(height: 6).cornerRadius(3)
                    Text("\(character.currentMP)/\(character.maxMP)")
                        .font(.caption2).frame(width: 60, alignment: .trailing)
                }
            }
            
            Spacer()
            
            // Status effects
            if !character.statusEffects.isEmpty {
                VStack(spacing: 2) {
                    ForEach(character.statusEffects) { effect in
                        Text(effect.description).font(.caption2)
                    }
                }
            }
        }
        .padding()
    }
    
    // MARK: - Combat Input Area
    
    var combatInputArea: some View {
        VStack(spacing: 8) {
            // Hint bar
            HStack(spacing: 12) {
                Button(action: { withAnimation { showQuickRef.toggle() } }) {
                    HStack(spacing: 4) {
                        Image(systemName: showQuickRef ? "chevron.up" : "chevron.down")
                        Text("Quick Reference")
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                
                Spacer()
                
                if combat.waitingForPlayer {
                    Text("Your turn — describe your action")
                        .font(.caption2)
                        .foregroundColor(.orange)
                } else {
                    HStack(spacing: 4) {
                        ProgressView().scaleEffect(0.6)
                        Text("Resolving...")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 4)
            
            // Tip for new players
            if combat.turnNumber <= 2 && combat.combatLog.count <= 3 {
                HStack(spacing: 6) {
                    Image(systemName: "lightbulb.fill").foregroundColor(.yellow)
                    Text("Tip: Describe HOW you fight, not just \"attack\". Better descriptions = better results!")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.yellow.opacity(0.08))
                .cornerRadius(6)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
    
    // MARK: - Quick Reference Panel
    
    var quickReferencePanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                // Available spells
                if !character.knownSpells.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("⚡ SPELLS").font(.caption2).fontWeight(.bold).foregroundColor(.purple)
                        ForEach(character.knownSpells, id: \.self) { spellName in
                            if let spell = SpellDefinition.spell(named: spellName) {
                                let canCast = character.canCast(spellName)
                                let cooldown = character.spellCooldowns[spellName] ?? 0
                                HStack(spacing: 6) {
                                    Text(spell.type.icon).font(.caption2)
                                    Text(spell.name).font(.caption2).fontWeight(.medium)
                                    Text("(\(spell.mpCost) MP)").font(.caption2).foregroundColor(.blue)
                                    if cooldown > 0 {
                                        Text("CD: \(cooldown)").font(.caption2).foregroundColor(.orange)
                                    }
                                    Spacer()
                                    Text(spell.description).font(.caption2).foregroundColor(.secondary)
                                }
                                .opacity(canCast ? 1.0 : 0.4)
                            }
                        }
                    }
                }
                
                // Usable items
                let consumables = character.inventory.filter { $0.type == .consumable && $0.isUsable }
                if !consumables.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("🎒 ITEMS").font(.caption2).fontWeight(.bold).foregroundColor(.green)
                        ForEach(consumables) { item in
                            HStack(spacing: 6) {
                                Text(item.type.icon).font(.caption2)
                                Text(item.displayName).font(.caption2).fontWeight(.medium)
                                Spacer()
                                Text(item.description).font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Action ideas
                VStack(alignment: .leading, spacing: 4) {
                    Text("💡 ACTION IDEAS").font(.caption2).fontWeight(.bold).foregroundColor(.orange)
                    Text("\"I feint left then strike at its exposed flank\"")
                        .font(.caption2).foregroundColor(.secondary).italic()
                    Text("\"I dodge behind the pillar and cast Fireball from cover\"")
                        .font(.caption2).foregroundColor(.secondary).italic()
                    Text("\"I throw dirt in its eyes then slash upward\"")
                        .font(.caption2).foregroundColor(.secondary).italic()
                    Text("\"I drink my health potion while backing away\"")
                        .font(.caption2).foregroundColor(.secondary).italic()
                }
            }
            .padding()
        }
        .frame(maxHeight: 160)
        .background(Color.secondary.opacity(0.05))
    }
    
    // MARK: - Combat Result
    
    var combatResult: some View {
        VStack(spacing: 12) {
            if combat.playerWon {
                Text("⚔️ Victory!").font(.title2).fontWeight(.bold).foregroundColor(.green)
                HStack(spacing: 16) {
                    Text("+\(combat.enemy.xpReward) XP").foregroundColor(.purple)
                    Text("+\(combat.enemy.goldReward) Gold").foregroundColor(.yellow)
                }
                .font(.headline)
            } else if combat.fled {
                Text("🏃 Escaped!").font(.title2).fontWeight(.bold).foregroundColor(.orange)
            } else {
                Text("💀 Defeated").font(.title2).fontWeight(.bold).foregroundColor(.red)
            }
            
            Button("Continue") {
                viewModel.endCombat()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(combat.playerWon ? Color.green.opacity(0.05) : Color.red.opacity(0.05))
    }
}

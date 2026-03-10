//
//  WorldInfoView.swift
//  RPtext
//
//  Panels for NPCs, Factions, Active Tensions, and Lore
//  Accessible from toolbar — lets the player see the living world state
//

import SwiftUI

// MARK: - World Info Hub (tabbed sheet)

struct WorldInfoView: View {
    let gameState: GameState
    @State private var selectedTab = 0
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("World").font(.title2).fontWeight(.bold)
                Spacer()
                
                // Mood indicator
                HStack(spacing: 4) {
                    Text(gameState.world.narrativeState.currentMood.icon)
                    Text(gameState.world.narrativeState.currentMood.rawValue.capitalized)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(6)
            }
            .padding()
            
            // Tabs
            Picker("Section", selection: $selectedTab) {
                Text("People (\(gameState.world.npcs.filter(\.isAlive).count))").tag(0)
                Text("Factions (\(gameState.world.factions.count))").tag(1)
                Text("Tensions (\(gameState.world.narrativeState.activeTensions.count))").tag(2)
                Text("Lore (\(gameState.world.loreEntries.filter(\.isActive).count))").tag(3)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            
            Divider().padding(.top, 8)
            
            // Content
            switch selectedTab {
            case 0: npcList
            case 1: factionList
            case 2: tensionList
            case 3: loreList
            default: npcList
            }
            
            Divider()
            HStack {
                Text("Turn \(gameState.world.narrativeState.currentTurn)")
                    .font(.caption).foregroundColor(.secondary)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: 550, height: 500)
    }
    
    // MARK: - NPC List
    
    var npcList: some View {
        ScrollView {
            if gameState.world.npcs.isEmpty {
                emptyState(icon: "person.crop.circle.badge.questionmark", text: "No one met yet. Explore the world to meet people.")
            } else {
                VStack(spacing: 1) {
                    ForEach(gameState.world.npcs.filter(\.isAlive)) { npc in
                        NPCRow(npc: npc)
                    }
                    let dead = gameState.world.npcs.filter { !$0.isAlive }
                    if !dead.isEmpty {
                        Text("Deceased").font(.caption2).foregroundColor(.secondary).padding(.top, 12)
                        ForEach(dead) { npc in
                            NPCRow(npc: npc).opacity(0.5)
                        }
                    }
                }
                .padding()
            }
        }
    }
    
    // MARK: - Faction List
    
    var factionList: some View {
        ScrollView {
            if gameState.world.factions.isEmpty {
                emptyState(icon: "flag.2.crossed", text: "No factions discovered yet. Your actions will reveal the powers at play.")
            } else {
                VStack(spacing: 12) {
                    ForEach(gameState.world.factions) { faction in
                        FactionRow(faction: faction)
                    }
                }
                .padding()
            }
        }
    }
    
    // MARK: - Active Tensions
    
    var tensionList: some View {
        ScrollView {
            let tensions = gameState.world.narrativeState.activeTensions
            let pendingConsequences = gameState.world.consequenceLedger.filter { !$0.fired }
            
            if tensions.isEmpty && pendingConsequences.isEmpty {
                emptyState(icon: "wind", text: "All is calm. For now.")
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    if !tensions.isEmpty {
                        Text("UNRESOLVED THREADS").font(.caption2).fontWeight(.bold).foregroundColor(.secondary)
                        ForEach(Array(tensions.enumerated()), id: \.offset) { _, tension in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                                Text(tension).font(.callout)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.06))
                            .cornerRadius(8)
                        }
                    }
                    
                    if !pendingConsequences.isEmpty {
                        Text("WHISPERS & RUMORS").font(.caption2).fontWeight(.bold).foregroundColor(.secondary)
                            .padding(.top, 8)
                        ForEach(pendingConsequences) { consequence in
                            HStack(alignment: .top, spacing: 8) {
                                Text(consequenceIcon(consequence.category))
                                    .font(.caption)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(consequence.description).font(.callout)
                                    Text("From: \(consequence.originChoice)")
                                        .font(.caption2).foregroundColor(.secondary)
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.purple.opacity(0.06))
                            .cornerRadius(8)
                        }
                    }
                }
                .padding()
            }
        }
    }
    
    // MARK: - Lore Entries
    
    var loreList: some View {
        ScrollView {
            let activeLore = gameState.world.loreEntries.filter(\.isActive)
            if activeLore.isEmpty {
                emptyState(icon: "book.closed", text: "No lore discovered yet. Knowledge awaits the curious.")
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(activeLore) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.title).font(.headline)
                            Text(entry.content).font(.callout).foregroundColor(.secondary)
                            HStack(spacing: 4) {
                                ForEach(entry.keywords, id: \.self) { keyword in
                                    Text(keyword)
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.cyan.opacity(0.15))
                                        .cornerRadius(4)
                                }
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.06))
                        .cornerRadius(8)
                    }
                }
                .padding()
            }
        }
    }
    
    // MARK: - Helpers
    
    func emptyState(icon: String, text: String) -> some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 36))
                .foregroundColor(.secondary.opacity(0.5))
            Text(text)
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
    
    func consequenceIcon(_ category: ConsequenceCategory) -> String {
        switch category {
        case .rumor:       return "🗣️"
        case .retaliation: return "⚡"
        case .reward:      return "🎁"
        case .discovery:   return "🔍"
        case .betrayal:    return "🗡️"
        case .arrival:     return "🚶"
        case .escalation:  return "📈"
        }
    }
}

// MARK: - NPC Row

struct NPCRow: View {
    let npc: NPC
    @State private var expanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: { withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() } }) {
                HStack(spacing: 10) {
                    // Disposition indicator
                    Circle()
                        .fill(dispositionColor)
                        .frame(width: 10, height: 10)
                    
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 6) {
                            Text(npc.name).font(.subheadline).fontWeight(.medium)
                            if !npc.title.isEmpty {
                                Text(npc.title)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        HStack(spacing: 8) {
                            Text(npc.dispositionLabel)
                                .font(.caption2)
                                .foregroundColor(dispositionColor)
                            if let faction = npc.faction {
                                Text(faction)
                                    .font(.caption2)
                                    .foregroundColor(.purple)
                            }
                            Text(npc.lastSeen)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .buttonStyle(.plain)
            .padding(.vertical, 8)
            .padding(.horizontal, 10)
            
            if expanded {
                VStack(alignment: .leading, spacing: 6) {
                    if !npc.personality.isEmpty {
                        Text(npc.personality)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    if !npc.currentGoal.isEmpty {
                        HStack(spacing: 4) {
                            Text("Goal:").font(.caption2).fontWeight(.medium)
                            Text(npc.currentGoal).font(.caption2).foregroundColor(.secondary)
                        }
                    }
                    
                    // Disposition/Trust bars
                    HStack(spacing: 16) {
                        MiniBar(label: "Disposition", value: npc.disposition, range: -100...100, color: dispositionColor)
                        MiniBar(label: "Trust", value: npc.trust, range: -50...50, color: .blue)
                    }
                    
                    if !npc.relationshipHistory.isEmpty {
                        Text("History:").font(.caption2).fontWeight(.medium).padding(.top, 2)
                        ForEach(npc.relationshipHistory.suffix(3), id: \.self) { event in
                            Text("• \(event)").font(.caption2).foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color.secondary.opacity(0.04))
        .cornerRadius(8)
    }
    
    var dispositionColor: Color {
        switch npc.disposition {
        case (-100)...(-20): return .red
        case (-19)...(19):   return .gray
        case (20)...(59):    return .green
        case (60)...(100):   return .yellow
        default:             return .gray
        }
    }
}

// MARK: - Faction Row

struct FactionRow: View {
    let faction: Faction
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(faction.standing.icon).font(.title3)
                VStack(alignment: .leading, spacing: 1) {
                    Text(faction.name).font(.subheadline).fontWeight(.medium)
                    Text(faction.standing.label)
                        .font(.caption2)
                        .foregroundColor(standingColor)
                }
                Spacer()
            }
            
            if !faction.description.isEmpty {
                Text(faction.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 16) {
                MiniBar(label: "Fame", value: faction.fame, range: 0...100, color: .green)
                MiniBar(label: "Infamy", value: faction.infamy, range: 0...100, color: .red)
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.06))
        .cornerRadius(8)
    }
    
    var standingColor: Color {
        switch faction.standing {
        case .idolized: return .yellow
        case .liked:    return .green
        case .neutral:  return .gray
        case .mixed:    return .orange
        case .hated:    return .red
        case .vilified: return .red
        case .unknown:  return .secondary
        }
    }
}

// MARK: - Mini Bar (compact stat bar for NPC/Faction)

struct MiniBar: View {
    let label: String
    let value: Int
    let range: ClosedRange<Int>
    let color: Color
    
    private var normalizedValue: Double {
        let span = Double(range.upperBound - range.lowerBound)
        return max(0, min(1, Double(value - range.lowerBound) / span))
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).font(.caption2).foregroundColor(.secondary)
                Spacer()
                Text("\(value)").font(.system(.caption2, design: .monospaced))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.secondary.opacity(0.15))
                    Rectangle().fill(color.opacity(0.6))
                        .frame(width: geo.size.width * normalizedValue)
                }
            }
            .frame(height: 4)
            .cornerRadius(2)
        }
    }
}

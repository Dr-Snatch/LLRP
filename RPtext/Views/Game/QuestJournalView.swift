//
//  QuestJournalView.swift
//  RPtext
//
//  Quest journal with active/completed quests and journal entries
//

import SwiftUI

struct QuestJournalView: View {
    let gameState: GameState
    @Environment(\.dismiss) var dismiss
    @State private var selectedTab = 0
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("📋 Quest Journal").font(.title2).fontWeight(.bold)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding()
            
            Picker("Tab", selection: $selectedTab) {
                Text("Active (\(gameState.activeQuests.count))").tag(0)
                Text("Completed (\(gameState.completedQuests.count))").tag(1)
                Text("Journal (\(gameState.journal.count))").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            
            Divider().padding(.top, 8)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch selectedTab {
                    case 0:
                        if gameState.activeQuests.isEmpty {
                            emptyState("No active quests", icon: "📋")
                        } else {
                            ForEach(gameState.activeQuests) { quest in
                                questCard(quest)
                            }
                        }
                    case 1:
                        if gameState.completedQuests.isEmpty {
                            emptyState("No completed quests yet", icon: "✅")
                        } else {
                            ForEach(gameState.completedQuests) { quest in
                                questCard(quest)
                            }
                        }
                    case 2:
                        if gameState.journal.isEmpty {
                            emptyState("Your journal is empty", icon: "📝")
                        } else {
                            ForEach(gameState.journal.reversed()) { entry in
                                journalRow(entry)
                            }
                        }
                    default: EmptyView()
                    }
                }
                .padding()
            }
        }
        .frame(width: 550, height: 500)
    }
    
    func questCard(_ quest: Quest) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(quest.status.icon)
                Text(quest.title).font(.headline)
                Spacer()
                if quest.xpReward > 0 {
                    Text("+\(quest.xpReward) XP").font(.caption).foregroundColor(.purple)
                }
                if quest.goldReward > 0 {
                    Text("+\(quest.goldReward) 💰").font(.caption).foregroundColor(.yellow)
                }
            }
            Text(quest.description).font(.subheadline).foregroundColor(.secondary)
            if !quest.objectives.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(quest.objectives, id: \.self) { obj in
                        HStack(spacing: 4) {
                            Image(systemName: quest.status == .completed ? "checkmark.circle.fill" : "circle")
                                .font(.caption2)
                                .foregroundColor(quest.status == .completed ? .green : .secondary)
                            Text(obj).font(.caption)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(8)
    }
    
    func journalRow(_ entry: JournalEntry) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(entry.entryType.icon)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.text).font(.caption)
                Text(entry.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2).foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
    
    func emptyState(_ text: String, icon: String) -> some View {
        VStack(spacing: 8) {
            Text(icon).font(.system(size: 40)).padding(.top, 40)
            Text(text).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

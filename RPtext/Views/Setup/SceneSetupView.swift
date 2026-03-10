//
//  SceneSetupView.swift
//  RPtext
//
//  Unified setup: genre/setting → name/class → stats → start
//

import SwiftUI

struct SceneSetupView: View {
    @ObservedObject var viewModel: GameViewModel
    @State private var currentStep = 0 // 0=world, 1=character, 2=stats, 3=confirm
    
    // World
    @State private var genre = "Fantasy"
    @State private var setting = ""
    @State private var additionalContext = ""
    
    // Character
    @State private var charName = ""
    @State private var selectedClass: ClassDefinition?
    
    // Stats
    @State private var bonusPoints = 6
    @State private var statAllocations: [String: Int] = [
        "strength": 0, "dexterity": 0, "constitution": 0,
        "intelligence": 0, "wisdom": 0, "charisma": 0
    ]
    
    
    let genres = ["Fantasy", "Sci-Fi", "Horror", "Mystery", "Adventure", "Western", "Cyberpunk", "Post-Apocalyptic"]
    
    /// Classes themed for the currently selected genre
    var availableClasses: [ClassDefinition] {
        ClassDefinition.classes(for: genre)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Progress
            HStack(spacing: 4) {
                ForEach(0..<4) { i in
                    Capsule()
                        .fill(i <= currentStep ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(height: 4)
                }
            }
            .padding(.horizontal, 40)
            .padding(.top, 20)
            
            switch currentStep {
            case 0: worldStep
            case 1: characterStep
            case 2: statStep
            case 3: confirmStep
            default: worldStep
            }
        }
        .frame(minWidth: 750, minHeight: 620)
    }
    
    // MARK: - Step 1: World Setup
    
    var worldStep: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 50))
                .foregroundColor(.accentColor)
            
            Text("RPtext").font(.largeTitle).fontWeight(.bold)
            Text("AI-powered text adventure").foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 16) {
                // Genre as visual grid
                VStack(alignment: .leading, spacing: 8) {
                    Text("Genre").font(.headline)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 8) {
                        ForEach(genres, id: \.self) { g in
                            Button(action: { genre = g; selectedClass = nil }) {
                                HStack(spacing: 6) {
                                    Text(genreIcon(g))
                                    Text(g).font(.subheadline)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(genre == g ? Color.accentColor.opacity(0.2) : Color.secondary.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(genre == g ? Color.accentColor : Color.clear, lineWidth: 1.5)
                                )
                                .cornerRadius(6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                // Setting
                VStack(alignment: .leading, spacing: 4) {
                    Text("Setting").font(.headline)
                    TextField("Optional — e.g. A cursed kingdom, A derelict space station", text: $setting)
                        .textFieldStyle(.roundedBorder)
                    Text("Leave blank for a random \(genre.lowercased()) world").font(.caption2).foregroundColor(.secondary)
                }
                
                // Extra context (collapsed)
                DisclosureGroup("Additional context") {
                    TextEditor(text: $additionalContext)
                        .frame(height: 60)
                        .border(Color.secondary.opacity(0.2))
                        .font(.caption)
                }
                .font(.caption).foregroundColor(.secondary)
            }
            .frame(width: 520)
            
            // Saved games
            savedGamesSection
            
            Spacer()
            
            HStack(spacing: 16) {
                Button("Quick Start") { quickStart() }
                Button("Next") { currentStep = 1 }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 40)
    }
    
    // MARK: - Step 2: Name + Class
    
    var characterStep: some View {
        VStack(spacing: 16) {
            Text("Create Your Character").font(.title).fontWeight(.bold).padding(.top, 20)
            HStack(spacing: 4) {
                Text(genreIcon(genre))
                Text(genre).foregroundColor(.secondary)
                Text("classes").foregroundColor(.secondary)
            }
            .font(.caption)
            
            // Name
            HStack {
                Text("Name").font(.headline).frame(width: 50, alignment: .leading)
                TextField("Enter character name", text: $charName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 250)
            }
            
            // Class grid — themed to genre, keyed to force rebuild on genre change
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(availableClasses) { cls in
                        classCard(cls)
                    }
                }
                .padding(.horizontal)
            }
            .id(genre) // Forces full grid rebuild when genre changes
            
            HStack {
                Button("Back") { currentStep = 0 }.buttonStyle(.bordered)
                Spacer()
                Button("Next") { currentStep = 2 }
                    .buttonStyle(.borderedProminent)
                    .disabled(charName.trimmingCharacters(in: .whitespaces).isEmpty || selectedClass == nil)
            }
            .padding(20)
        }
    }
    
    func classCard(_ cls: ClassDefinition) -> some View {
        let isSelected = selectedClass?.name == cls.name
        return Button(action: { selectedClass = cls }) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(cls.icon).font(.title2)
                    Text(cls.name).font(.headline)
                    Spacer()
                    Text("HP+\(cls.hpPerLevel)/lv").font(.caption2).foregroundColor(.red)
                }
                Text(cls.description).font(.caption).foregroundColor(.secondary).lineLimit(2)
                
                HStack(spacing: 6) {
                    ForEach(cls.statBonuses.sorted(by: { $0.value > $1.value }), id: \.key) { stat, bonus in
                        Text("+\(bonus) \(stat.prefix(3).uppercased())")
                            .font(.caption2).fontWeight(.medium)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.15))
                            .cornerRadius(4)
                    }
                }
                
                if !cls.startingSpells.isEmpty {
                    Text(cls.startingSpells.joined(separator: " · "))
                        .font(.caption2).foregroundColor(.purple).lineLimit(1)
                }
            }
            .padding(10)
            .background(isSelected ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.08))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Step 3: Stats
    
    var statStep: some View {
        VStack(spacing: 16) {
            Text("Allocate Bonus Points").font(.title).fontWeight(.bold).padding(.top, 20)
            
            HStack(spacing: 4) {
                Text("\(bonusPoints)")
                    .font(.system(.title2, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(bonusPoints == 0 ? .green : .orange)
                Text("points remaining").foregroundColor(.secondary)
            }
            
            VStack(spacing: 10) {
                statRow("Strength", key: "strength", icon: "⚔️", base: 10 + (selectedClass?.statBonuses["strength"] ?? 0))
                statRow("Dexterity", key: "dexterity", icon: "🏹", base: 10 + (selectedClass?.statBonuses["dexterity"] ?? 0))
                statRow("Constitution", key: "constitution", icon: "💪", base: 10 + (selectedClass?.statBonuses["constitution"] ?? 0))
                statRow("Intelligence", key: "intelligence", icon: "✨", base: 10 + (selectedClass?.statBonuses["intelligence"] ?? 0))
                statRow("Wisdom", key: "wisdom", icon: "🧠", base: 10 + (selectedClass?.statBonuses["wisdom"] ?? 0))
                statRow("Charisma", key: "charisma", icon: "💬", base: 10 + (selectedClass?.statBonuses["charisma"] ?? 0))
            }
            .frame(width: 420)
            
            Button("Reset") {
                statAllocations = statAllocations.mapValues { _ in 0 }
                bonusPoints = 6
            }
            .font(.caption).buttonStyle(.borderless)
            
            Spacer()
            
            HStack {
                Button("Back") { currentStep = 1 }.buttonStyle(.bordered)
                Spacer()
                Button("Review") { currentStep = 3 }
                    .buttonStyle(.borderedProminent)
                    .disabled(bonusPoints > 0)
            }
            .padding(20)
        }
    }
    
    func statRow(_ label: String, key: String, icon: String, base: Int) -> some View {
        let allocated = statAllocations[key] ?? 0
        let total = base + allocated
        
        return HStack(spacing: 8) {
            Text(icon).frame(width: 24)
            Text(label).frame(width: 100, alignment: .leading)
            
            Button(action: {
                if allocated > 0 { statAllocations[key] = allocated - 1; bonusPoints += 1 }
            }) {
                Image(systemName: "minus.circle").foregroundColor(allocated > 0 ? .primary : .secondary)
            }
            .buttonStyle(.plain).disabled(allocated <= 0)
            
            Text("\(total)")
                .font(.system(.title3, design: .monospaced)).fontWeight(.bold)
                .frame(width: 36, alignment: .center)
            
            Button(action: {
                if bonusPoints > 0 { statAllocations[key] = allocated + 1; bonusPoints -= 1 }
            }) {
                Image(systemName: "plus.circle").foregroundColor(bonusPoints > 0 ? .accentColor : .secondary)
            }
            .buttonStyle(.plain).disabled(bonusPoints <= 0)
            
            Text(allocated > 0 ? "+\(allocated)" : "")
                .font(.caption).foregroundColor(.green).frame(width: 28)
        }
    }
    
    // MARK: - Step 4: Confirm
    
    var confirmStep: some View {
        VStack(spacing: 16) {
            Spacer()
            
            if let cls = selectedClass {
                Text(cls.icon).font(.system(size: 50))
                Text(charName).font(.largeTitle).fontWeight(.bold)
                Text("Level 1 \(cls.name)").font(.title3).foregroundColor(.secondary)
                
                // World info
                HStack(spacing: 4) {
                    Text(genreIcon(genre))
                    Text(genre).foregroundColor(.secondary)
                    if !setting.isEmpty {
                        Text("—").foregroundColor(.secondary)
                        Text(setting).foregroundColor(.secondary).lineLimit(1)
                    }
                }
                .font(.caption)
                
                Divider().frame(width: 300)
                
                // Stats
                HStack(spacing: 30) {
                    VStack(alignment: .leading, spacing: 4) {
                        confirmStatLine("STR", value: finalStat("strength", cls: cls))
                        confirmStatLine("DEX", value: finalStat("dexterity", cls: cls))
                        confirmStatLine("CON", value: finalStat("constitution", cls: cls))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        confirmStatLine("INT", value: finalStat("intelligence", cls: cls))
                        confirmStatLine("WIS", value: finalStat("wisdom", cls: cls))
                        confirmStatLine("CHA", value: finalStat("charisma", cls: cls))
                    }
                }
                
                let con = finalStat("constitution", cls: cls)
                let int = finalStat("intelligence", cls: cls)
                let wis = finalStat("wisdom", cls: cls)
                let hp = 80 + (con - 10) * 5
                let mp = 30 + (int - 10) * 3 + (wis - 10) * 2
                
                HStack(spacing: 20) {
                    HStack(spacing: 4) {
                        Text("❤️").font(.caption)
                        Text("\(hp) HP").font(.caption).foregroundColor(.red)
                    }
                    HStack(spacing: 4) {
                        Text("💧").font(.caption)
                        Text("\(mp) MP").font(.caption).foregroundColor(.blue)
                    }
                }
                
                if !cls.startingSpells.isEmpty {
                    Text(cls.startingSpells.joined(separator: " · "))
                        .font(.caption).foregroundColor(.purple)
                }
            }
            
            Spacer()
            
            HStack {
                Button("Back") { currentStep = 2 }.buttonStyle(.bordered)
                Spacer()
                Button("Begin Adventure") { createAndStart() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
            .padding(30)
        }
    }
    
    func confirmStatLine(_ label: String, value: Int) -> some View {
        HStack(spacing: 4) {
            Text(label).font(.system(.caption, design: .monospaced)).frame(width: 30, alignment: .leading)
            Text("\(value)").font(.system(.body, design: .monospaced)).fontWeight(.bold)
        }
    }
    
    func finalStat(_ key: String, cls: ClassDefinition) -> Int {
        10 + (cls.statBonuses[key] ?? 0) + (statAllocations[key] ?? 0)
    }
    
    // MARK: - Saved Games
    
    var savedGamesSection: some View {
        let slots = SaveManager.shared.allSlotInfo()
        return Group {
            if !slots.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Continue").font(.caption).foregroundColor(.secondary)
                    HStack(spacing: 8) {
                        ForEach(slots.sorted(by: { $0.key < $1.key }), id: \.key) { slot, info in
                            Button(action: { viewModel.loadFromSlot(slot) }) {
                                VStack(spacing: 2) {
                                    Text(info.characterName).font(.caption).fontWeight(.medium)
                                    Text("Lv\(info.level) \(info.className)").font(.caption2).foregroundColor(.secondary)
                                }
                                .padding(8)
                                .background(Color.accentColor.opacity(0.1))
                                .cornerRadius(6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Helpers
    
    func genreIcon(_ g: String) -> String {
        switch g {
        case "Fantasy": return "🗡️"
        case "Sci-Fi": return "🚀"
        case "Horror": return "👻"
        case "Mystery": return "🔍"
        case "Adventure": return "🏔️"
        case "Western": return "🤠"
        case "Cyberpunk": return "🌃"
        case "Post-Apocalyptic": return "☢️"
        default: return "🎮"
        }
    }
    
    func quickStart() {
        let cls = availableClasses.randomElement()!
        let character = CharacterSheet(name: "Adventurer", classDef: cls)
        viewModel.startWithCharacter(
            character: character,
            genre: genre,
            setting: setting.isEmpty ? "A mysterious \(genre.lowercased()) world" : setting,
            characterDesc: "A brave \(cls.name.lowercased())",
            additionalContext: additionalContext
        )
    }
    
    func createAndStart() {
        guard let cls = selectedClass else { return }
        var character = CharacterSheet(name: charName, classDef: cls)
        
        for (stat, bonus) in statAllocations where bonus > 0 {
            switch stat {
            case "strength": character.strength += bonus
            case "dexterity": character.dexterity += bonus
            case "constitution": character.constitution += bonus
            case "intelligence": character.intelligence += bonus
            case "wisdom": character.wisdom += bonus
            case "charisma": character.charisma += bonus
            default: break
            }
        }
        
        character.maxHP = 80 + (character.constitution - 10) * 5
        character.currentHP = character.maxHP
        character.maxMP = 30 + (character.intelligence - 10) * 3 + (character.wisdom - 10) * 2
        character.currentMP = character.maxMP
        
        viewModel.startWithCharacter(
            character: character,
            genre: genre,
            setting: setting.isEmpty ? "A mysterious \(genre.lowercased()) world" : setting,
            characterDesc: "A \(cls.name.lowercased()) named \(charName)",
            additionalContext: additionalContext
        )
    }
    
}

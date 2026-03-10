//
//  SaveLoadView.swift
//  RPtext
//
//  Save/Load using file-based SaveManager
//

import SwiftUI

struct SaveLoadView: View {
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) var dismiss
    let totalSlots = 5
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Save / Load").font(.title2).fontWeight(.bold)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding()
            Divider()
            ScrollView {
                VStack(spacing: 12) {
                    // Quick save slot (0)
                    slotRow(slot: 0, label: "Quick Save", icon: "bolt.fill", isQuick: true)
                    
                    Divider()
                    Text("Manual Saves").font(.headline).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                    
                    ForEach(1...totalSlots, id: \.self) { slot in
                        slotRow(slot: slot, label: "Slot \(slot)", icon: "square.fill", isQuick: false)
                    }
                }
                .padding()
            }
        }
        .frame(width: 600, height: 500)
    }
    
    func slotRow(slot: Int, label: String, icon: String, isQuick: Bool) -> some View {
        let info = SaveManager.shared.getSlotInfo(slot: slot)
        
        return HStack(spacing: 16) {
            VStack {
                Image(systemName: icon).font(.title).foregroundColor(isQuick ? .orange : .accentColor)
                Text(label).font(.caption).foregroundColor(.secondary)
            }
            .frame(width: 70)
            
            VStack(alignment: .leading, spacing: 4) {
                if let info = info {
                    Text("\(info.characterName) — Lv\(info.level) \(info.className)").font(.headline)
                    Text("\(info.genre)\(info.locationName.map { " • \($0)" } ?? "")").font(.caption).foregroundColor(.secondary)
                    Text("Saved \(info.timeAgo)").font(.caption2).foregroundColor(.secondary)
                } else {
                    Text("Empty").font(.headline).foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                if viewModel.gameStarted {
                    Button("Save") {
                        viewModel.saveToSlot(slot)
                        viewModel.showNotification("💾 Saved to \(label)")
                    }
                    .buttonStyle(.bordered)
                }
                if info != nil {
                    Button("Load") {
                        viewModel.loadFromSlot(slot)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    
                    Button(action: { SaveManager.shared.deleteSlot(slot: slot) }) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless).foregroundColor(.red)
                }
            }
        }
        .padding()
        .background(info != nil ? Color.accentColor.opacity(0.08) : Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}

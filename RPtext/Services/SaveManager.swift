//
//  SaveManager.swift
//  RPtext
//
//  File-based save system using Application Support directory
//

import Foundation

class SaveManager {
    static let shared = SaveManager()
    
    private let saveDirectory: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    
    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        saveDirectory = appSupport.appendingPathComponent("RPtext/Saves", isDirectory: true)
        
        try? FileManager.default.createDirectory(at: saveDirectory, withIntermediateDirectories: true)
        
        encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        
        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }
    
    // MARK: - Save/Load
    
    func save(gameState: GameState, slot: Int) -> Bool {
        let metadata = SaveMetadata(
            slot: slot,
            characterName: gameState.character.name,
            className: gameState.character.className,
            level: gameState.character.level,
            genre: gameState.genre,
            timestamp: Date(),
            locationName: gameState.currentLocation?.name
        )
        
        let saveData = SaveData(metadata: metadata, gameState: gameState)
        
        do {
            let data = try encoder.encode(saveData)
            let url = saveDirectory.appendingPathComponent("save_slot_\(slot).json")
            try data.write(to: url)
            return true
        } catch {
            print("❌ Save failed: \(error)")
            return false
        }
    }
    
    func load(slot: Int) -> GameState? {
        let url = saveDirectory.appendingPathComponent("save_slot_\(slot).json")
        
        do {
            let data = try Data(contentsOf: url)
            let saveData = try decoder.decode(SaveData.self, from: data)
            return saveData.gameState
        } catch {
            print("❌ Load failed: \(error)")
            return nil
        }
    }
    
    func getSlotInfo(slot: Int) -> SaveMetadata? {
        let url = saveDirectory.appendingPathComponent("save_slot_\(slot).json")
        
        do {
            let data = try Data(contentsOf: url)
            let saveData = try decoder.decode(SaveData.self, from: data)
            return saveData.metadata
        } catch {
            return nil
        }
    }
    
    func deleteSlot(slot: Int) {
        let url = saveDirectory.appendingPathComponent("save_slot_\(slot).json")
        try? FileManager.default.removeItem(at: url)
    }
    
    func allSlotInfo() -> [Int: SaveMetadata] {
        var slots: [Int: SaveMetadata] = [:]
        for slot in 0...5 {
            if let info = getSlotInfo(slot: slot) {
                slots[slot] = info
            }
        }
        return slots
    }
}

struct SaveData: Codable {
    let metadata: SaveMetadata
    let gameState: GameState
}

struct SaveMetadata: Codable {
    let slot: Int
    let characterName: String
    let className: String
    let level: Int
    let genre: String
    let timestamp: Date
    let locationName: String?
    
    var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
}

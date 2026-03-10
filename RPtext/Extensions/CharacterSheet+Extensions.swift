//
//  CharacterSheet+Extensions.swift
//  RPtext
//
//  Inventory management extensions with improved consumable handling
//

import Foundation

extension CharacterSheet {
    mutating func addItem(_ item: InventoryItem) {
        if item.type == .consumable,
           let existingIndex = inventory.firstIndex(where: { $0.name == item.name }) {
            inventory[existingIndex].quantity += item.quantity
        } else if inventory.count < inventoryCapacity {
            inventory.append(item)
        }
        // Silently fail if inventory is full (non-consumable)
    }
    
    mutating func useItem(named itemName: String) -> InventoryItem? {
        guard let index = inventory.firstIndex(where: { $0.name == itemName }) else { return nil }
        let item = inventory[index]
        inventory[index].quantity -= 1
        if inventory[index].quantity <= 0 {
            inventory.remove(at: index)
        }
        return item
    }
    
    mutating func removeItem(named itemName: String) {
        inventory.removeAll { $0.name == itemName }
    }
    
    mutating func equipWeapon(_ item: InventoryItem) {
        if let oldWeapon = equippedWeapon {
            inventory.append(oldWeapon)
        }
        equippedWeapon = item
        inventory.removeAll { $0.id == item.id }
    }
    
    mutating func equipArmor(_ item: InventoryItem) {
        if let oldArmor = equippedArmor {
            inventory.append(oldArmor)
        }
        equippedArmor = item
        inventory.removeAll { $0.id == item.id }
    }
    
    mutating func equipAccessory(_ item: InventoryItem) {
        if let old = equippedAccessory {
            inventory.append(old)
        }
        equippedAccessory = item
        inventory.removeAll { $0.id == item.id }
    }
    
    mutating func unequipWeapon() {
        if let weapon = equippedWeapon {
            inventory.append(weapon)
            equippedWeapon = nil
        }
    }
    
    mutating func unequipArmor() {
        if let armor = equippedArmor {
            inventory.append(armor)
            equippedArmor = nil
        }
    }
    
    /// Use a consumable and apply its effects based on name pattern matching
    mutating func consumeItem(named itemName: String) -> String? {
        guard let item = useItem(named: itemName) else { return nil }
        
        let name = item.name.lowercased()
        
        // Health restoration
        let healthKeywords = ["health", "heal", "med-kit", "medkit", "bandage", "food", "canned",
                              "whiskey", "stim", "salve", "balm", "restoration"]
        let isHealth = healthKeywords.contains(where: { name.contains($0) }) ||
                       (name.contains("potion") && !name.contains("mana") && !name.contains("magic"))
        
        if isHealth {
            let amount: Int
            if name.contains("greater") || name.contains("large") || name.contains("mega") { amount = 60 }
            else if name.contains("med-kit") || name.contains("medkit") || name.contains("stim") { amount = 50 }
            else if name.contains("bandage") || name.contains("food") || name.contains("canned") { amount = 20 }
            else if name.contains("minor") || name.contains("small") { amount = 15 }
            else { amount = 30 }
            currentHP = min(maxHP, currentHP + amount)
            return "💚 Used \(item.name): restored \(amount) HP (\(currentHP)/\(maxHP))"
        }
        
        // Mana restoration
        let manaKeywords = ["mana", "magic", "focus", "ether", "energy", "arcane", "spirit"]
        let isMana = manaKeywords.contains(where: { name.contains($0) })
        
        if isMana {
            let amount: Int
            if name.contains("greater") || name.contains("large") { amount = 40 }
            else if name.contains("minor") || name.contains("small") { amount = 15 }
            else { amount = 25 }
            currentMP = min(maxMP, currentMP + amount)
            return "💙 Used \(item.name): restored \(amount) MP (\(currentMP)/\(maxMP))"
        }
        
        // Full restoration
        if name.contains("elixir") || name.contains("full restore") || name.contains("panacea") {
            let hpRestore = maxHP / 2
            let mpRestore = maxMP / 2
            currentHP = min(maxHP, currentHP + hpRestore)
            currentMP = min(maxMP, currentMP + mpRestore)
            statusEffects.removeAll()
            return "✨ Used \(item.name): restored \(hpRestore) HP and \(mpRestore) MP, cleared all effects!"
        }
        
        // Antidote / cure
        if name.contains("antidote") || name.contains("cure") || name.contains("remedy") {
            let removed = statusEffects.filter { !$0.type.isBuff }
            statusEffects.removeAll { !$0.type.isBuff }
            if removed.isEmpty {
                return "Used \(item.name): no negative effects to cure."
            }
            return "🩹 Used \(item.name): cured \(removed.map { $0.type.displayName }.joined(separator: ", "))!"
        }
        
        // Buff items
        if name.contains("strength") || name.contains("power") {
            addStatusEffect(StatusEffect(type: .strengthBuff, turnsRemaining: 5, power: 3))
            return "💪 Used \(item.name): Strength boosted for 5 turns!"
        }
        
        // Water / generic consumable with some benefit
        if name.contains("water") || name.contains("purified") {
            let amount = 15
            currentMP = min(maxMP, currentMP + amount)
            return "💧 Used \(item.name): restored \(amount) MP"
        }
        
        return "Used \(item.name)"
    }
}

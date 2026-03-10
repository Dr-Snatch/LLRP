//
//  SoundManager.swift
//  RPtext
//
//  System sound effects using macOS built-in sounds
//

import AppKit

enum GameSound {
    case hit
    case critical
    case enemyHit
    case damage
    case heal
    case spell
    case defend
    case death
    case victory
    case levelUp
    case gold
    case itemPickup
    case questNew
    case questComplete
    case combatStart
    case flee
    case useItem
    case error
    
    var soundName: String {
        switch self {
        case .hit:           return "Tink"
        case .critical:      return "Hero"
        case .enemyHit:      return "Basso"
        case .damage:        return "Sosumi"
        case .heal:          return "Glass"
        case .spell:         return "Blow"
        case .defend:        return "Pop"
        case .death:         return "Submarine"
        case .victory:       return "Hero"
        case .levelUp:       return "Purr"
        case .gold:          return "Pop"
        case .itemPickup:    return "Morse"
        case .questNew:      return "Ping"
        case .questComplete: return "Funk"
        case .combatStart:   return "Tink"
        case .flee:          return "Frog"
        case .useItem:       return "Bottle"
        case .error:         return "Basso"
        }
    }
}

class SoundManager {
    static var enabled: Bool = {
        let saved = UserDefaults.standard.object(forKey: "soundEnabled")
        return (saved as? Bool) ?? true
    }()
    
    static func play(_ sound: GameSound) {
        guard enabled else { return }
        NSSound(named: sound.soundName)?.play()
    }
}

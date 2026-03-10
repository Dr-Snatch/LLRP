//
//  MessageView.swift
//  RPtext
//
//  Message display with typography optimized for long reading sessions.
//  New York serif for narrative, SF Pro for UI, color-coded by type.
//

import SwiftUI

struct MessageView: View {
    let message: Message
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if message.role == "user" {
                // Player input — monospaced, dimmed
                Text("> \(message.content)")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(Color(hex: "#8B8FA3"))
                    .padding(.vertical, 2)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if !message.messageType.icon.isEmpty {
                        Text(message.messageType.icon)
                            .font(.system(size: 13))
                            .padding(.top, 3)
                    }
                    Text(message.content)
                        .font(.system(size: 17, design: .serif))
                        .foregroundColor(colorForType(message.messageType))
                        .lineSpacing(5)
                        .kerning(0.2)
                }
                .padding(message.messageType == .system ? 0 : 4)
                .padding(.leading, message.messageType.icon.isEmpty ? 0 : 0)
                .background(backgroundForType(message.messageType))
                .cornerRadius(6)
            }
        }
        .textSelection(.enabled)
        .padding(.vertical, 3)
    }
    
    func colorForType(_ type: MessageType) -> Color {
        switch type {
        case .narration:  return Color(hex: "#E0E0E0")
        case .combat:     return Color(hex: "#EF5350")
        case .dialogue:   return Color(hex: "#90CAF9")
        case .system:     return Color(hex: "#8B8FA3")
        case .discovery:  return Color(hex: "#4ADE80")
        case .death:      return Color(hex: "#EF5350")
        case .levelUp:    return Color(hex: "#C9A84C")
        case .skillCheck: return Color(hex: "#A78BFA")
        }
    }
    
    func backgroundForType(_ type: MessageType) -> Color {
        switch type {
        case .combat:     return Color(hex: "#EF5350").opacity(0.06)
        case .discovery:  return Color(hex: "#4ADE80").opacity(0.06)
        case .levelUp:    return Color(hex: "#C9A84C").opacity(0.08)
        case .death:      return Color(hex: "#EF5350").opacity(0.1)
        case .skillCheck: return Color(hex: "#A78BFA").opacity(0.06)
        default:          return .clear
        }
    }
}

// MARK: - Hex Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

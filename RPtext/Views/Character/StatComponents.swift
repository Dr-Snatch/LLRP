//
//  StatComponents.swift
//  RPtext
//
//  Created by Arthur on 01/01/2026.
//  Reusable stat display components
//

import SwiftUI

struct StatBar: View {
    let label: String
    let current: Int
    let max: Int
    let color: Color
    
    var percentage: Double {
        guard max > 0 else { return 0 }
        return Double(current) / Double(max)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.caption).fontWeight(.medium)
                Spacer()
                Text("\(current)/\(max)").font(.system(.caption, design: .monospaced))
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.secondary.opacity(0.2))
                    Rectangle().fill(color).frame(width: geometry.size.width * percentage)
                }
            }
            .frame(height: 8)
            .cornerRadius(4)
        }
    }
}

struct AttributeRow: View {
    let icon: String
    let name: String
    let value: Int
    
    var body: some View {
        HStack {
            Text(icon).font(.caption)
            Text(name).font(.caption).frame(width: 30, alignment: .leading)
            Spacer()
            Text("\(value)").font(.system(.caption, design: .monospaced)).fontWeight(.medium)
        }
    }
}

struct EquippedItemRow: View {
    let item: InventoryItem
    
    var body: some View {
        HStack(spacing: 6) {
            Text(item.type.icon).font(.caption)
            Text(item.name).font(.caption).lineLimit(1)
            Spacer()
            if let stats = item.stats?.displayText, !stats.isEmpty {
                Text(stats).font(.caption2).foregroundColor(.secondary)
            }
        }
        .padding(6)
        .background(Color.accentColor.opacity(0.1))
        .cornerRadius(4)
    }
}

struct InventoryItemRow: View {
    let item: InventoryItem
    
    var body: some View {
        HStack(spacing: 6) {
            Text(item.type.icon).font(.caption)
            Text(item.displayName).font(.caption).lineLimit(1)
        }
        .padding(4)
    }
}

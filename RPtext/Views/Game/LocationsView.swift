//
//  LocationsView.swift
//  RPtext
//
//  Discovered locations map/list
//

import SwiftUI

struct LocationsView: View {
    let gameState: GameState
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("🗺️ Discovered Locations").font(.title2).fontWeight(.bold)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding()
            
            Divider()
            
            if gameState.discoveredLocations.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Text("📍").font(.system(size: 50))
                    Text("No locations discovered yet").foregroundColor(.secondary)
                    Text("Explore the world to discover new places.").font(.caption).foregroundColor(.secondary)
                    Spacer()
                }
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(gameState.discoveredLocations) { loc in
                            HStack(spacing: 12) {
                                Text(loc.type.icon).font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(loc.name).font(.headline)
                                        if loc.isCurrent {
                                            Text("CURRENT")
                                                .font(.caption2)
                                                .fontWeight(.bold)
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.accentColor)
                                                .cornerRadius(4)
                                        }
                                    }
                                    Text(loc.type.rawValue.capitalized)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text("Discovered \(loc.discoveredAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(loc.isCurrent ? Color.accentColor.opacity(0.1) : Color.secondary.opacity(0.06))
                            .cornerRadius(8)
                        }
                    }
                    .padding()
                }
            }
        }
        .frame(width: 500, height: 450)
    }
}

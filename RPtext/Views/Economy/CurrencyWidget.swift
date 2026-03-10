//
//  CurrencyWidget.swift
//  RPtext
//
//  Created by Arthur on 01/01/2026.
//  Compact currency display widget
//

import SwiftUI

struct CurrencyWidget: View {
    let currency: Currency
    @Binding var showingWallet: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            Text("WALLET")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.secondary)
            
            VStack(spacing: 4) {
                HStack(spacing: 12) {
                    CurrencyRow(icon: "💰", amount: currency.gold)
                    CurrencyRow(icon: "💎", amount: currency.gems)
                }
                
                HStack(spacing: 12) {
                    CurrencyRow(icon: "🪙", amount: currency.silver)
                    CurrencyRow(icon: "🎫", amount: currency.tradeTokens)
                }
            }
            
            Button("View Details") {
                showingWallet = true
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .foregroundColor(.accentColor)
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }
}

struct CurrencyRow: View {
    let icon: String
    let amount: Int
    
    var body: some View {
        HStack(spacing: 4) {
            Text(icon)
                .font(.caption)
            Text("\(amount)")
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(amount > 0 ? .primary : .secondary)
        }
        .frame(width: 65, alignment: .leading)
    }
}

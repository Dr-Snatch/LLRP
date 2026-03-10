//
//  WalletView.swift
//  RPtext
//
//  Created by Arthur on 01/01/2026.
//  Full wallet view with transaction history
//

import SwiftUI

struct WalletView: View {
    let character: CharacterSheet
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("💰 Wallet").font(.title2).fontWeight(.bold)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding()
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("CURRENCY").font(.headline).foregroundColor(.secondary)
                        CurrencyBalance(icon: "💰", name: "Gold", amount: character.currency.gold, description: "Universal currency")
                        CurrencyBalance(icon: "💎", name: "Gems", amount: character.currency.gems, description: "Rare, for special merchants")
                        CurrencyBalance(icon: "🪙", name: "Silver", amount: character.currency.silver, description: "Regional currency")
                        CurrencyBalance(icon: "🎫", name: "Trade Tokens", amount: character.currency.tradeTokens, description: "Special events")
                    }
                    Divider()
                    VStack(alignment: .leading, spacing: 16) {
                        Text("RECENT TRANSACTIONS").font(.headline).foregroundColor(.secondary)
                        if character.transactions.isEmpty {
                            Text("No transactions yet").foregroundColor(.secondary).font(.caption).padding(.vertical, 8)
                        } else {
                            ForEach(character.transactions.prefix(20)) { transaction in
                                TransactionRow(transaction: transaction)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .frame(width: 500, height: 600)
    }
}

struct CurrencyBalance: View {
    let icon: String
    let name: String
    let amount: Int
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(icon).font(.title)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(name).font(.subheadline).fontWeight(.medium)
                    Spacer()
                    Text("\(amount)").font(.system(.title3, design: .monospaced)).fontWeight(.bold)
                }
                Text(description).font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(8)
    }
}

struct TransactionRow: View {
    let transaction: Transaction
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(transaction.currencyType.icon).font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(transaction.type.icon).foregroundColor(transaction.type.color == "green" ? .green : .red)
                    Text("\(transaction.amount)").font(.system(.body, design: .monospaced)).fontWeight(.semibold)
                    Text(transaction.currencyType.displayName).font(.caption).foregroundColor(.secondary)
                }
                Text(transaction.description).font(.caption).foregroundColor(.primary)
                Text(transaction.timeAgo).font(.caption2).foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 8)
    }
}

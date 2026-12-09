//
//  BagVisualCard.swift
//  Malla
//

import SwiftUI

/// Visual card presenting a ``Luggage`` illustration, name, and formatted liter capacity.
struct BagVisualCard: View {
    let luggage: Luggage
    var isSelected = false

    var body: some View {
        VStack(spacing: 8) {
            Image(luggage.liters.imageName)
                .resizable()
                .scaledToFit()
                .frame(height: 90)
                .padding(.top, 8)
            Text(luggage.name)
                .font(.serif(16))
                .foregroundStyle(MallaTheme.primary)
                .lineLimit(1)
            Text(luggage.liters.formattedLabel)
                .font(.jakarta(11))
                .foregroundStyle(MallaTheme.textSecondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: MallaTheme.cardRadius)
                .fill(MallaTheme.card)
                .shadow(color: .black.opacity(0.05), radius: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: MallaTheme.cardRadius)
                .stroke(isSelected ? MallaTheme.secondary : Color.clear, lineWidth: 1.5)
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

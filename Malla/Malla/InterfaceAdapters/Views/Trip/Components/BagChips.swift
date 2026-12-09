//
//  BagChips.swift
//  Malla
//

import SwiftUI

/// Horizontally scrollable luggage chip selector with an optional leading add button.
struct BagChips: View {
    let bags: [Luggage]
    @Binding var selected: UUID?
    var onAdd: (() -> Void)? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let onAdd {
                    Button(action: onAdd) {
                        Image(systemName: "plus")
                            .font(.system(size: 18))
                            .foregroundStyle(MallaTheme.secondaryText)
                            .frame(width: MallaTheme.fieldHeight, height: MallaTheme.fieldHeight)
                            .background(Circle().fill(MallaTheme.tertiary))
                    }
                    .buttonStyle(.plain)
                }
                ForEach(bags) { bag in
                    let isOn = bag.id == selected
                    Button { selected = bag.id } label: {
                        HStack(spacing: 10) {
                            Image(bag.liters.imageName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 28, height: 28)
                            Text(bag.name)
                                .font(.jakarta(13, weight: .semibold))
                        }
                        .foregroundStyle(isOn ? Color.white : MallaTheme.primary)
                        .padding(.horizontal, 18)
                        .frame(height: MallaTheme.fieldHeight)
                        .background(Capsule().fill(isOn ? MallaTheme.primary : MallaTheme.tertiary))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

//
//  BagChips.swift
//  Malla
//

import SwiftUI

/// Horizontally scrollable luggage selector with independent editing controls.
struct BagChips: View {
    let bags: [Luggage]
    @Binding var selected: UUID?
    var onAdd: (() -> Void)? = nil
    var onRemove: ((Luggage) -> Void)? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .bottom, spacing: 8) {
                if let onAdd {
                    Button(action: onAdd) {
                        Image(systemName: "plus")
                            .font(.system(size: 18))
                            .foregroundStyle(MallaTheme.secondaryText)
                            .frame(width: MallaTheme.fieldHeight, height: MallaTheme.fieldHeight)
                            .background(Circle().fill(MallaTheme.tertiary))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Adicionar bagagem")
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
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                    // Keep the entire tap target inside the horizontal scroll view.
                    .padding(.top, onRemove == nil ? 0 : 22)
                    .padding(.trailing, onRemove == nil ? 0 : 8)
                    .overlay(alignment: .topTrailing) {
                        if let onRemove {
                            Button { onRemove(bag) } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundStyle(MallaTheme.remove)
                                    .background(Circle().fill(.white))
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remover \(bag.name) da viagem")
                        }
                    }
                }
            }
        }
    }
}

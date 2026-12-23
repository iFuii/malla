//
//  QuantityGlassButtonLabel.swift
//  Malla
//

import SwiftUI

/// Quantity and chevrons share an opaque, high-contrast surface.
/// Glass is confined to the rim so the underlying card cannot wash out the label.
struct QuantityGlassButtonLabel: View {

    /// Current item quantity displayed inside the capsule (for example, `2x`).
    let quantity: Int

    /// Indicates whether the control is rendered on the essentials card (`true`) or the main list (`false`).
    let onDarkSurface: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text("\(quantity)x")
                .font(.jakarta(13, weight: .semibold))
                .monospacedDigit()

            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 9, weight: .semibold))
        }
        .foregroundStyle(MallaTheme.DarkGreen)
        .padding(.horizontal, 12)
        .frame(minWidth: 54, minHeight: 34)
        .contentShape(Capsule())
        .background {
            Color.clear
                .glassSurface(in: Capsule(), tint: MallaTheme.sage)
                .overlay {
                    Capsule().fill(MallaTheme.sage).padding(1)
                }
        }
        .overlay {
            if !onDarkSurface {
                Capsule().strokeBorder(MallaTheme.secondary, lineWidth: 1)
            }
        }
        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
    }
}

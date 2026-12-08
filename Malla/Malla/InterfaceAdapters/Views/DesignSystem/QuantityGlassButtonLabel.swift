//
//  QuantityGlassButtonLabel.swift
//  Malla
//

import SwiftUI

/// Liquid Glass capsule button label used by the item quantity selector in checklist edit mode.
///
/// Adapts foreground color, glass tint, and specular border across Light Mode, Dark Mode, and
/// dark-surface cards (`EssentialsCard`) so contrast remains legible on every background.
struct QuantityGlassButtonLabel: View {

    /// Current item quantity displayed inside the capsule (for example, `2x`).
    let quantity: Int

    /// Indicates whether the control is rendered on the essentials card (`true`) or the main list (`false`).
    let onDarkSurface: Bool

    @Environment(\.colorScheme) private var colorScheme

    /// High-contrast foreground color adapted to the active color scheme and container surface.
    private var foregroundColor: Color {
        if onDarkSurface {
            return colorScheme == .dark
                ? Color(red: 0.0, green: 0.17, blue: 0.20)
                : .white
        }
        return colorScheme == .dark ? .white : MallaTheme.primary
    }

    /// Subtle tint passed into the Liquid Glass effect so the capsule separates cleanly from its backdrop.
    private var glassTint: Color {
        if onDarkSurface {
            return colorScheme == .dark
                ? Color.white.opacity(0.30)
                : Color.white.opacity(0.18)
        }
        return colorScheme == .dark
            ? Color.white.opacity(0.16)
            : MallaTheme.tertiary.opacity(0.55)
    }

    /// Hairline border enhancing legibility of the glass edge in both Light Mode and Dark Mode.
    private var borderColor: Color {
        if onDarkSurface {
            return colorScheme == .dark
                ? Color.black.opacity(0.14)
                : Color.white.opacity(0.32)
        }
        return colorScheme == .dark
            ? Color.white.opacity(0.24)
            : MallaTheme.primary.opacity(0.14)
    }

    var body: some View {
        HStack(spacing: 4) {
            Text("\(quantity)x")
                .font(.jakarta(13, weight: .semibold))
                .monospacedDigit()

            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 9, weight: .semibold))
                .opacity(0.85)
        }
        .foregroundStyle(foregroundColor)
        .padding(.horizontal, 12)
        .frame(minWidth: 54, minHeight: 34)
        .contentShape(Capsule())
        .glassSurface(in: Capsule(), tint: glassTint)
        .overlay(
            Capsule()
                .strokeBorder(borderColor, lineWidth: 0.75)
        )
        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
    }
}

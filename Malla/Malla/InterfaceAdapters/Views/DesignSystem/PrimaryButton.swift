//
//  PrimaryButton.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//
//
//  Botão principal do Design System.
//

import SwiftUI

/// Pill-shaped call-to-action button supporting primary filled and secondary glass styles.
struct PrimaryButton: View {

    /// Visual style variant of a ``PrimaryButton``.
    enum Style {
        case primary
        case secondary
    }

    let title: String
    var style: Style = .primary
    var isWide = false
    var isEnabled = true
    let action: () -> Void

    /// Creates a primary or secondary design-system button.
    ///
    /// - Parameters:
    ///   - title: Button label text.
    ///   - style: Visual style (`.primary` or `.secondary`).
    ///   - isWide: When `true`, expands horizontally to fill available width.
    ///   - isEnabled: Controls interactivity and disabled opacity.
    ///   - action: Closure invoked when the button is tapped.
    init(
        _ title: String,
        style: Style = .primary,
        isWide: Bool = false,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.style = style
        self.isWide = isWide
        self.isEnabled = isEnabled
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.jakarta(16, weight: .semibold))
                .foregroundStyle(style == .primary ? Color.white : MallaTheme.secondary)
                .padding(.horizontal, 40)
                .frame(maxWidth: isWide ? .infinity : nil)
                .frame(height: MallaTheme.buttonHeight)
                .contentShape(Capsule())
                .glassSurface(
                    in: Capsule(),
                    tint: style == .primary ? MallaTheme.secondary : nil
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }
}

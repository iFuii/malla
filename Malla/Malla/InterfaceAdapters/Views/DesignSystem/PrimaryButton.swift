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
    var disabledColor: Color = .black
    var onDisabledTap: (() -> Void)?

    let action: () -> Void

    /// Creates a primary or secondary design-system button.
    ///
    /// - Parameters:
    ///   - title: Button label text.
    ///   - style: Visual style (`.primary` or `.secondary`).
    ///   - isWide: When `true`, expands horizontally to fill available width.
    ///   - isEnabled: Controls interactivity and disabled appearance.
    ///   - disabledColor: Glass tint color applied when ``isEnabled`` is `false`.
    ///   - onDisabledTap: Optional closure invoked when the button is tapped while ``isEnabled``
    ///     is `false` (for example, to trigger inline validation focus and haptic feedback).
    ///   - action: Closure invoked when the button is tapped while enabled.
    init(
        _ title: String,
        style: Style = .primary,
        isWide: Bool = false,
        isEnabled: Bool = true,
        disabledColor: Color = .black,
        onDisabledTap: (() -> Void)? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.style = style
        self.isWide = isWide
        self.isEnabled = isEnabled
        self.disabledColor = disabledColor
        self.onDisabledTap = onDisabledTap
        self.action = action
    }

    var body: some View {
        Button {
            if isEnabled {
                action()
            } else {
                onDisabledTap?()
            }
        } label: {
            Text(title)
                .font(.jakarta(16, weight: .semibold))
                .foregroundStyle(
                    isEnabled
                        ? (style == .primary ? Color.white : Color.primary)
                        : Color.white
                )
                .padding(.horizontal, 40)
                .frame(maxWidth: isWide ? .infinity : nil)
                .frame(height: MallaTheme.buttonHeight)
                .contentShape(Capsule())
                .glassSurface(
                    in: Capsule(),
                    tint: isEnabled
                        ? (style == .primary ? MallaTheme.secondary : nil)
                        : disabledColor
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled && onDisabledTap == nil)
    }
}

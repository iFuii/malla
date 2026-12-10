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
    var disabledColor: Color = .gray
    /// Custom glass tint (e.g. a color from the assets). `nil` keeps the style's default tint.
    var tint: Color?
    /// Custom title color. `nil` keeps the style's default title color.
    var titleColor: Color?

    let action: () -> Void

    /// Creates a primary or secondary design-system button.
    ///
    /// - Parameters:
    ///   - title: Button label text.
    ///   - style: Visual style (`.primary` or `.secondary`).
    ///   - isWide: When `true`, expands horizontally to fill available width.
    ///   - isEnabled: Controls interactivity and disabled appearance.
    ///   - disabledColor: Glass tint color applied when ``isEnabled`` is `false`.
    ///   - tint: Optional glass tint overriding the default of the chosen ``style``
    ///     (primary: `greenAny`, secondary: none). Ignored while the button is disabled.
    ///   - titleColor: Optional title color overriding the default of the chosen ``style``.
    ///     Ignored while the button is disabled (the title stays white).
    ///   - action: Closure invoked when the button is tapped.
    init(
        _ title: String,
        style: Style = .primary,
        isWide: Bool = false,
        isEnabled: Bool = true,
        disabledColor: Color = .black,
        tint: Color? = nil,
        titleColor: Color? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.style = style
        self.isWide = isWide
        self.isEnabled = isEnabled
        self.disabledColor = disabledColor
        self.tint = tint
        self.titleColor = titleColor
        self.action = action
    }

    /// Default title color of each style, used when no ``titleColor`` is provided.
    private var defaultTitleColor: Color {
        style == .primary ? Color.white : Color.primary
    }

    /// Default glass tint of each style, used when no ``tint`` is provided.
    private var defaultTint: Color? {
        style == .primary ? MallaTheme.greenAny : nil
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.jakarta(16, weight: .semibold))
                .foregroundStyle(
                    isEnabled
                        ? (titleColor ?? defaultTitleColor)
                        : Color.white
                )
                .padding(.horizontal, 40)
                .frame(maxWidth: isWide ? .infinity : nil)
                .frame(height: MallaTheme.buttonHeight)
                .contentShape(Capsule())
                .glassSurface(
                    in: Capsule(),
                    tint: isEnabled
                        ? (tint ?? defaultTint)
                        : disabledColor
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}
#Preview("PrimaryButton") {
    VStack(spacing: 16) {
        PrimaryButton("Continuar") {}

        PrimaryButton("Voltar", style: .secondary) {}

        // Cores customizadas vindas dos assets (via MallaTheme)
        PrimaryButton("Primary com cor", tint: MallaTheme.DarkGreen) {}

        PrimaryButton(
            "Secondary com cor",
            style: .secondary,
            tint: MallaTheme.tertiary,
            titleColor: MallaTheme.titleNormal
        ) {}

        PrimaryButton(
            "Indisponível",
            isEnabled: false,
            disabledColor: .black
        ) {}

        PrimaryButton(
            "Indisponível",
            isEnabled: false,
            disabledColor: .red
        ) {}

    }
    .padding(24)
    .background(MallaTheme.background)
}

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

struct PrimaryButton: View {

    enum Style {
        case primary
        case secondary
    }

    let title: String
    var style: Style = .primary
    var isWide = false
    var isEnabled = true
    var disabledColor: Color = .black

    let action: () -> Void

    init(
        _ title: String,
        style: Style = .primary,
        isWide: Bool = false,
        isEnabled: Bool = true,
        disabledColor: Color = .black,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.style = style
        self.isWide = isWide
        self.isEnabled = isEnabled
        self.disabledColor = disabledColor
        self.action = action
    }

    var body: some View {
        Button(action: action) {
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
        .disabled(!isEnabled)
    }
}

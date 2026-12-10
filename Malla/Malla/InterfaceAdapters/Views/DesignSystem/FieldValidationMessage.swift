//
//  FieldValidationMessage.swift
//  Malla
//
//

import SwiftUI

/// Inline validation error feedback displayed directly beneath an input field.
///
/// Uses native Dynamic Type semantic typography (`.footnote`), adaptive high-contrast error
/// styling from ``MallaTheme/error`` for Light Mode and Dark Mode, and combined VoiceOver
/// semantics so assistive technologies clearly communicate why the field is invalid.
struct FieldValidationMessage: View {

    /// Localized validation error message provided by the view model.
    let message: String

    /// Creates an inline validation error message view.
    ///
    /// - Parameter message: Ready-to-display error description from the view model.
    init(_ message: String) {
        self.message = message
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.footnote)
                .accessibilityHidden(true)

            Text(message)
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(MallaTheme.error)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Erro: \(message)")
    }
}

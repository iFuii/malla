//
//  LuggageFullWarningBanner.swift
//  Malla
//

import SwiftUI

/// Visual warning banner displayed when the selected luggage reaches or exceeds maximum capacity.
///
/// Renders ready-made warning state from ``LuggageFullWarning`` with adaptive Light Mode and
/// Dark Mode contrast.
struct LuggageFullWarningBanner: View {

    /// Warning content provided by the view model.
    let warning: LuggageFullWarning

    @Environment(\.colorScheme) private var colorScheme

    private var accentColor: Color {
        colorScheme == .dark
            ? Color(red: 1.0, green: 0.45, blue: 0.45)
            : MallaTheme.danger
    }

    private var backgroundColor: Color {
        colorScheme == .dark
            ? Color.red.opacity(0.20)
            : MallaTheme.danger.opacity(0.10)
    }

    private var borderColor: Color {
        colorScheme == .dark
            ? Color.red.opacity(0.45)
            : MallaTheme.danger.opacity(0.32)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(accentColor)
                .padding(.top, 2)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(warning.title)
                    .font(.jakarta(13, weight: .semibold))
                    .foregroundStyle(accentColor)

                Text(warning.message)
                    .font(.jakarta(11))
                    .foregroundStyle(accentColor.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: MallaTheme.fieldRadius)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: MallaTheme.fieldRadius)
                .strokeBorder(borderColor, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}

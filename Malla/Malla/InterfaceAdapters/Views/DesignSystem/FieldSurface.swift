//
//  FieldSurface.swift
//  Malla
//

import SwiftUI

/// View modifier applying the standard rounded input field surface from ``MallaTheme``.
///
/// Optionally renders a high-contrast semantic error border when ``isError`` is `true`.
struct FieldSurface: ViewModifier {

    /// Whether the field is currently displaying a validation error state.
    var isError: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .frame(minHeight: MallaTheme.fieldHeight)
            .background(
                RoundedRectangle(cornerRadius: MallaTheme.fieldRadius)
                    .fill(MallaTheme.tertiary)
            )
            .overlay(
                RoundedRectangle(cornerRadius: MallaTheme.fieldRadius)
                    .strokeBorder(isError ? MallaTheme.error : Color.clear, lineWidth: 1.5)
            )
    }
}

extension View {
    /// Applies a standardized inline navigation title matching the app's bar styling.
    ///
    /// - Parameter title: Localized title string for the navigation bar.
    func appNavigationTitle(_ title: String) -> some View {
        navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}

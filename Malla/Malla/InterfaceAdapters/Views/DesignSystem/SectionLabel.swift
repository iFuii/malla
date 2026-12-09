//
//  SectionLabel.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//  Título de seção.
//

import SwiftUI

/// Standard serif section heading label used across form and list screens.
struct SectionLabel: View {

    /// Text displayed by the section heading.
    let text: String

    /// Creates a section heading with the given text.
    ///
    /// - Parameter text: Heading string to display.
    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.serif(20))
            .foregroundStyle(MallaTheme.secondary)
    }
}

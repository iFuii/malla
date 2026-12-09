//
//  BottomBar.swift
//  Malla
//

import SwiftUI

/// Bottom-docked container bar used to hold primary and secondary screen actions.
struct BottomBar<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: MallaTheme.itemSpacing) { content }
            .padding(.horizontal, MallaTheme.margin)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(MallaTheme.background.opacity(0.95))
    }
}

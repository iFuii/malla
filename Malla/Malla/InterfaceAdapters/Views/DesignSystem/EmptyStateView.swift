//  Created by Felipe Colares Cardoso on 03/12/26.
//
//
//  EmptyStateView.swift
//  Malla
//
//  Estado vazio padrão das listas.
//

import SwiftUI

/// Centered empty-state placeholder displaying an SF Symbol icon, title, and message.
struct EmptyStateView: View {

    /// SF Symbol name rendered above the title.
    let systemName: String
    /// Primary heading describing the empty state.
    let title: String
    /// Supporting guidance message shown below the title.
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemName)
                .font(.system(size: 36))

            Text(title)
                .font(.serif(20))

            Text(message)
                .font(.jakarta(13))
        }
        .foregroundStyle(MallaTheme.textSecondary)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

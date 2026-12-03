//  Created by Felipe Colares Cardoso on 03/12/26.
//
//
//  EmptyStateView.swift
//  Malla
//
//  Estado vazio padrão das listas.
//

import SwiftUI

struct EmptyStateView: View {

    let systemName: String
    let title: String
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

//
//  ScreenReader.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//  Cabeçalho de tela com título e ações à direita.
//

import SwiftUI

/// Top screen header displaying a display-serif title alongside trailing action views.
struct ScreenHeader<Trailing: View>: View {

    /// Screen title rendered at the leading edge.
    let title: String
    /// Trailing action controls aligned opposite the title.
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.serif(35))
                .foregroundStyle(MallaTheme.TitleGreen)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Spacer()

            trailing
        }
        .padding(.top, 8)
    }
}

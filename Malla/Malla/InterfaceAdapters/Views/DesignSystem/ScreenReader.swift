//
//  ScreenReader.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//  Cabeçalho de tela com título e ações à direita.
//

import SwiftUI

struct ScreenHeader<Trailing: View>: View {

    let title: String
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

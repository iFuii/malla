//  Created by Felipe Colares Cardoso on 03/12/26.
//
//  CircleIconButton.swift
//  Malla
//
//  Ícone circular com efeito de vidro, usado em cabeçalhos.
//

import SwiftUI

struct CircleIconButton: View {

    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(MallaTheme.primary)
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .glassSurface(in: Circle())
    }
}

//  Created by Felipe Colares Cardoso on 03/12/26.
//
//  CircleIconButton.swift
//  Malla
//
//  Ícone circular com efeito de vidro, usado em cabeçalhos.
//

import SwiftUI

/// Circular glass-styled SF Symbol icon button used in screen headers and modal toolbars.
struct CircleIconButton: View {

    /// SF Symbol name displayed inside the circular button.
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(Color(.cardColorInvert))
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .glassSurface(in: Circle())
    }
}

//
//  GlassSurface.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26. 
//
//  Efeito "vidro" usado por botões e controles.
//

import SwiftUI

extension View {

    /// Liquid Glass no iOS 26 ou superior; superfície sólida com sombra nas versões anteriores.
    @ViewBuilder
    func glassSurface<S: Shape>(in shape: S, tint: Color? = nil) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(.regular.tint(tint).interactive(), in: shape)
        } else {
            background(shape.fill(tint ?? MallaTheme.card))
                .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
        }
    }
}

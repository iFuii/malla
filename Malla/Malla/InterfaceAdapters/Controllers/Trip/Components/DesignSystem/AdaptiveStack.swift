//
//  AdaptiveStack.swift
//  Malla
//
//  [NOVO] Responsividade com `ViewThatFits`.
//
//  `AdaptiveStack` tenta o conteúdo em LINHA (HStack); se ele não couber na largura disponível
//  (iPhone pequeno, paisagem, iPad em Split View, Dynamic Type grande), cai para COLUNA (VStack).
//  Evita `GeometryReader` e números mágicos: quem decide é o próprio conteúdo.
//

import SwiftUI

struct AdaptiveStack<Content: View>: View {

    var spacing: CGFloat = 8
    /// Alinhamento vertical quando está em linha.
    var rowAlignment: VerticalAlignment = .center
    /// Alinhamento horizontal quando cai para coluna.
    var columnAlignment: HorizontalAlignment = .leading
    @ViewBuilder var content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: rowAlignment, spacing: spacing) { content }
            VStack(alignment: columnAlignment, spacing: spacing) { content }
        }
    }
}

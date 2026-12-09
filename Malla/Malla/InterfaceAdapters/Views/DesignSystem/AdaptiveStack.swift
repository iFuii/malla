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

/// Layout container that arranges children horizontally when space permits and falls back to a
/// vertical stack otherwise via `ViewThatFits`.
struct AdaptiveStack<Content: View>: View {

    var spacing: CGFloat = 8
    /// Vertical alignment used when rendered as an `HStack`.
    var rowAlignment: VerticalAlignment = .center
    /// Horizontal alignment used when rendered as a `VStack`.
    var columnAlignment: HorizontalAlignment = .leading
    @ViewBuilder var content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: rowAlignment, spacing: spacing) { content }
            VStack(alignment: columnAlignment, spacing: spacing) { content }
        }
    }
}

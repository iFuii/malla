//
//  ScreenLoadState.swift
//  Malla
//
//  [NOVO] Estado de carregamento compartilhado pelos ViewModels de telas que abrem um registro
//  por id (editar viagem, checklist, editar bagagem). Substitui os "RouteViews" que faziam o
//  carregamento dentro da View: agora a View só observa o estado, quem carrega é o ViewModel.
//

import Foundation

enum ScreenLoadState: Equatable, Sendable {
    case loading
    case ready
    case notFound
}

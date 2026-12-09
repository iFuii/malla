//
//  ScreenLoadState.swift
//  Malla
//
//  [NOVO] Estado de carregamento compartilhado pelos ViewModels de telas que abrem um registro
//  por id (editar viagem, checklist, editar bagagem). Substitui os "RouteViews" que faziam o
//  carregamento dentro da View: agora a View só observa o estado, quem carrega é o ViewModel.
//

import Foundation

/// Shared loading lifecycle state for screens that fetch a record by identifier.
enum ScreenLoadState: Equatable, Sendable {
    /// Initial fetch is in progress.
    case loading
    /// Target data is loaded and ready for presentation.
    case ready
    /// Requested record could not be found.
    case notFound
}

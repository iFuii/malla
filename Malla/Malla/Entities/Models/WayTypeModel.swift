//
//  WayTypeModel.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 27/11/26.
//
import Foundation

/// [ALTERADO] `nonisolated` + `Sendable`: usado por `Trip` (Entity) em contexto não isolado.
nonisolated enum WayTypeModel: String, CaseIterable, Sendable {
    case goWay = "Ida"
    case returnWay = "Volta"
    // [NOVO] Viagem de ida e volta (valor do toggle "Ida e volta" de Planejar Viagem), exibido
    // no selo do card de "Minhas Viagens".
    case roundTrip = "Ida e volta"
}

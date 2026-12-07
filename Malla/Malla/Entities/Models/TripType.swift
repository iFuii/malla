//
//  TripType.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 27/11/26.
//

import Foundation

/// [ALTERADO] `CaseIterable` + `Identifiable` + `Sendable` para os filtros/seletores de motivo
/// (`ForEach(TripType.allCases)`) sem listar os casos à mão em cada tela.
nonisolated enum TripType: String, Codable, Hashable, CaseIterable, Identifiable, Sendable {
    case freeTime = "Lazer"
    case work = "Trabalho"

    var id: String { rawValue }
}

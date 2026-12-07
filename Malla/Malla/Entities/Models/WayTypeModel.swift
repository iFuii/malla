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
}

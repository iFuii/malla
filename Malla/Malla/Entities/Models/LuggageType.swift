//
//  LuggageType.swift
//  Malla
//
//  [NOVO] Tipo da bagagem (campo "Tipo" do formulário Nova Bagagem).
//  Fica separado de `LitersModel` (tamanho) porque são conceitos diferentes: uma mochila e uma
//  mala de rodinhas podem ter o mesmo volume.
//

import Foundation

nonisolated enum LuggageType: String, Codable, CaseIterable, Identifiable, Sendable {
    case rodinhas = "Mala de Rodinhas"
    case mochila = "Mochila"
    case maoDeBordo = "Mala de Mão"
    case bolsa = "Bolsa de Viagem"

    var id: String { rawValue }
}

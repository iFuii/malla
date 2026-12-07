//
//  UFOEnum.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation

/// [ALTERADO] Base do Monge (mesmos casos e rawValues, nada removido). Mudanças:
/// - `CaseIterable` + `Identifiable` + `Sendable`: alimentam o Picker de estado (UF) do
///   formulário de viagem sem lista manual.
/// - `abbreviation`: sigla exibida no seletor ("SP", "MG"...).
/// - `photoAssetName`: nome do imageset da foto do estado, tratando o caso em que o nome do
///   asset difere do `assetName` calculado (Goiás está como "goiais" no catálogo de imagens).
nonisolated enum UFModel: String, Codable, CaseIterable, Identifiable, Sendable {
    case ac = "Acre"
    case al = "Alagoas"
    case ap = "Amapá"
    case am = "Amazonas"
    case ba = "Bahia"
    case ce = "Ceará"
    case df = "Distrito Federal"
    case es = "Espírito Santo"
    case go = "Goiás"
    case ma = "Maranhão"
    case mt = "Mato Grosso"
    case ms = "Mato Grosso do Sul"
    case mg = "Minas Gerais"
    case pa = "Pará"
    case pb = "Paraíba"
    case pr = "Paraná"
    case pe = "Pernambuco"
    case pi = "Piauí"
    case rj = "Rio de Janeiro"
    case rn = "Rio Grande do Norte"
    case rs = "Rio Grande do Sul"
    case ro = "Rondônia"
    case rr = "Roraima"
    case sc = "Santa Catarina"
    case sp = "São Paulo"
    case se = "Sergipe"
    case to = "Tocantins"

    var id: String { rawValue }

    /// Sigla oficial da UF, derivada do nome do case (`.sp` → "SP").
    var abbreviation: String { String(describing: self).uppercased() }

    /// Nome "padrão" do imageset (sem acento, minúsculo, com hífen).
    var assetName: String {
        rawValue
            .folding(options: .diacriticInsensitive, locale: .current)
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
    }

    /// Nome do imageset da foto do estado em `Assets.xcassets/Images/Photos`.
    /// CORREÇÃO: o catálogo tem `goiais.imageset` (typo) enquanto `assetName` gera "goias".
    /// Se um dia o imageset for renomeado para "goias", basta remover este `switch`.
    var photoAssetName: String {
        switch self {
        case .go: return "goiais"
        default: return assetName
        }
    }
}

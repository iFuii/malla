//
//  TripError.swift
//  Malla
//
//  Created by Julio Sampaio on 03/12/26.
//

import Foundation

/// [ALTERADO] Base do Júlio (3 casos mantidos). Mudanças:
/// - `LocalizedError`: a mensagem em português sobe pronta para o ViewModel exibir.
/// - `invalidData`: dado salvo ilegível (ex.: checklist corrompido).
enum TripError: Error, Sendable, Equatable, LocalizedError {
    case emptyName
    case notFound
    case dateNotAllowed
    case invalidData

    var errorDescription: String? {
        switch self {
        case .emptyName: return "Informe o destino da viagem."
        case .notFound: return "A viagem não foi encontrada."
        case .dateNotAllowed: return "A data de início não pode estar no passado."
        case .invalidData: return "Não foi possível ler os dados da viagem."
        }
    }
}

//
//  TripLuggageUseCaseError.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Domain errors thrown by trip luggage use cases and mappers.
enum TripLuggageUseCaseError: LocalizedError {
    case emptyName
    case invalidLiters
    case emptyTrip
    case emptyItems
    case notFound
    case emptyIds
    
    /// Localized Portuguese error message presented to the user.
    var errorDescription: String? {
        switch self {
        case .emptyName: "O nome da mala não pode ficar vazio."
        case .invalidLiters: "A litragem total deve ser maior que zero."
        case .emptyTrip: "viagem não encontrada"
        case .emptyItems: "selecione ao menos um item"
        case .notFound: "mala não encontrada"
        case .emptyIds: "espero reseber um id"
        }
    }
}

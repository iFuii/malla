//
//  ItemsError.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 01/12/26.
//

import Foundation

/// Domain errors thrown during trip item validation and persistence operations.
enum ItemsUseCaseError: LocalizedError {
    case emptyName
    case invalidQuantity
    case emptyLuggage
    case emptyTrip
    case notFound
    case emptyIds

    /// Localized Portuguese error message presented to the user.
    var errorDescription: String? {
        switch self {
        case .emptyName: "O nome do item não pode ficar vazio."
        case .invalidQuantity: "A quantidade deve ser maior que zero."
        case .emptyLuggage: "Bagagem não encontrada."
        case .emptyTrip: "Viagem não encontrada."
        case .notFound: "Item ou bagagem não encontrado."
        case .emptyIds: "Selecione ao menos um item."
        }
    }
}

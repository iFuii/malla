//
//  UpdateTripItemQuantityUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 08/12/26.
//

import Foundation

/// Changes the quantity of an item.
///
/// The quantity rule was missing from the domain: ``TripItemsRepository`` already offered
/// `updateQuantity`, but only as a repository detail. Moving the guard here keeps the validation
/// out of the checklist view model and out of the repository.
struct UpdateTripItemQuantityUseCase: UpdateTripItemQuantityInputBoundary {

    private let repository: any TripItemsRepository

    init(repository: any TripItemsRepository) {
        self.repository = repository
    }

    func execute(id: UUID, quantity: Int) async throws {
        guard quantity > 0 else {
            throw ItemsUseCaseError.invalidQuantity
        }

        try await repository.updateQuantity(id: id, quantity: quantity)
    }
}

//
//  CreateItemUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation

/// Creates an item in a luggage.
///
/// [CHANGED] It now depends on ``TripItemsRepository`` (the same protocol the SwiftData
/// implementation conforms to) and reads the luggage from the request instead of a stored
/// property. It is stateless, so a single instance can serve every luggage.
///
/// [CHANGED] The `emptyLuggage` and `emptyTrip` guards are gone: the request carries a mandatory
/// `luggageID` and the repository derives the trip from it, throwing ``ItemsUseCaseError/notFound``
/// when the luggage does not exist.
struct CreateItemUseCase: CreateItemInputBoundary {

    private let repository: any TripItemsRepository

    init(repository: any TripItemsRepository) {
        self.repository = repository
    }

    func execute(_ request: CreateItemRequest) async throws -> CreateItemResponse {
        let trimmedName = request.name.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            throw ItemsUseCaseError.emptyName
        }
        guard request.quantity > 0 else {
            throw ItemsUseCaseError.invalidQuantity
        }

        let item = Items(
            id: request.id,
            name: trimmedName,
            quantity: request.quantity,
            size: request.size,
            isEssencial: request.isEssencial,
            isChecked: false,
            isReturn: request.isReturn,
            isCustom: request.isCustom,
            catalogID: request.catalogID,
            luggageID: request.luggageID,
            tripID: request.tripID
        )

        try await repository.create(item, luggage: request.luggageID)

        return CreateItemResponse(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            size: item.size,
            isEssencial: item.isEssencial
        )
    }
}

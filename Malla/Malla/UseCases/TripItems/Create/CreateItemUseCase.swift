//
//  CreateItemUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 30/11/26.
//

import Foundation

struct CreateItemUseCase: CreateItemInputBoundary {
    
    let repository: ItemsRepository
    let idLuggage: UUID

    func execute(_ request: CreateItemRequest) async throws -> CreateItemResponse {
        let trimmedName = request.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw ItemsUseCaseError.emptyName
        }
        guard request.quantity > 0 else {
            throw ItemsUseCaseError.invalidQuantity
        }
        guard request.luggage != nil else {
            throw ItemsUseCaseError.emptyLuggage
        }
        guard request.trip != nil else {
            throw ItemsUseCaseError.emptyTrip
        }
  
        let item = Items(
            id: request.id,
            name: trimmedName,
            quantity: request.quantity,
            size: request.size,
            isEssencial: request.isEssencial,
            trip: request.trip,
            luggage: request.luggage
        )

        try await repository.create(item, luggage: idLuggage)


        return CreateItemResponse(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            size: item.size,
            isEssencial: item.isEssencial
        )
    }
}



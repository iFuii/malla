//
//  DeleteTripItemUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

struct DeleteTripItemUseCase: DeleteTripItemInputBoundary{
    private let repository: any TripItemsRepository
    
    init(repository: any TripItemsRepository) {
        self.repository = repository
    }
    
    func deleteTripItem(itemIds: [UUID], luggage: UUID) async throws {
        guard !itemIds.isEmpty else {
            throw ItemsUseCaseError.emptyIds
        }
        try await repository.delete(item: itemIds, luggage: luggage)
    }
    
}





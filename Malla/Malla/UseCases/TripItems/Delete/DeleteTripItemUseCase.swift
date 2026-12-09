//
//  DeleteTripItemUseCase.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 07/12/26.
//

import Foundation

/// Deletes packing items from ``TripItemsRepository`` after verifying non-empty identifiers.
struct DeleteTripItemUseCase: DeleteTripItemInputBoundary{
    private let repository: any TripItemsRepository
    
    /// Creates the delete trip item use case.
    ///
    /// - Parameter repository: Trip items persistence boundary.
    init(repository: any TripItemsRepository) {
        self.repository = repository
    }
    
    /// Deletes `itemIds` from the specified `luggage`, scoped to `tripID` when provided.
    ///
    /// - Parameters:
    ///   - itemIds: Identifiers of items to delete.
    ///   - luggage: Identifier of the owning luggage.
    ///   - tripID: Optional identifier of the owning trip.
    /// - Throws: ``ItemsUseCaseError/emptyIds`` when `itemIds` is empty.
    func deleteTripItem(itemIds: [UUID], luggage: UUID, tripID: UUID? = nil) async throws {
        guard !itemIds.isEmpty else {
            throw ItemsUseCaseError.emptyIds
        }
        try await repository.delete(item: itemIds, luggage: luggage, tripID: tripID)
    }
    
}




